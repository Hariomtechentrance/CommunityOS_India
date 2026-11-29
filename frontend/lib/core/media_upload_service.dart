import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'api_client.dart';
import 'media_compressor.dart';

enum UploadStage { compressing, uploading }

/// Short-lived media goes under its own storage prefix so an R2 lifecycle
/// rule can auto-delete it (stories expire after 24h). Omit for anything
/// permanent - posts, reels, avatars, listings.
enum MediaPurpose { story }

typedef UploadProgressCallback = void Function(UploadStage stage, double fraction);

class _UploadTarget {
  final String uploadUrl;
  final String publicUrl;
  final Map<String, String> headers;
  final _UploadTarget? thumbnail;

  _UploadTarget.fromJson(Map<String, dynamic> json)
      : uploadUrl = json['uploadUrl'] as String,
        publicUrl = json['publicUrl'] as String,
        headers = Map<String, String>.from(json['headers'] as Map),
        thumbnail = json['thumbnail'] == null
            ? null
            : _UploadTarget.fromJson(json['thumbnail'] as Map<String, dynamic>);
}

/// Compresses media on-device, then uploads it straight to Cloudflare R2
/// with a short-lived presigned URL from our backend (POST /media/upload-url).
/// Our server never handles file bytes; it only signs each upload.
///
/// Each URL is locked to one storage key, one Content-Type and one exact
/// byte size, so nothing extracted from the app or its traffic can be
/// reused to upload anything else.
class MediaUploadService {
  final ApiClient _apiClient;

  // Deliberately a bare Dio: presigned URLs must not carry our API's auth
  // header or interceptors, and big uploads need no overall timeout.
  final Dio _storageDio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 20)));

  MediaUploadService(this._apiClient);

  Future<String> upload(XFile file, {MediaPurpose? purpose}) async {
    return uploadImageBytes(await file.readAsBytes(), file.name, purpose: purpose);
  }

  /// For images composited client-side (e.g. stickers baked onto a photo)
  /// rather than picked directly from the device, so there's no [XFile].
  Future<String> uploadImageBytes(
    List<int> bytes,
    String filename, {
    MediaPurpose? purpose,
  }) async {
    final image = await MediaCompressor.compressImage(
      bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    );
    final target = await _requestTarget(
      kind: 'image',
      contentType: image.contentType,
      size: image.bytes.length,
      purpose: purpose,
    );
    await _put(target, Stream.value(image.bytes), image.bytes.length);
    return target.publicUrl;
  }

  /// Uploads several images, three at a time - compression decodes each
  /// full-resolution photo into memory (~50MB for 12MP), so running all ten
  /// of a big post at once can run a low-end phone out of memory.
  /// Results keep the input order.
  Future<List<String>> uploadAll(List<XFile> files) async {
    final results = List<String?>.filled(files.length, null);
    var next = 0;
    Future<void> worker() async {
      while (next < files.length) {
        final i = next++;
        results[i] = await upload(files[i]);
      }
    }

    await Future.wait(List.generate(min(3, files.length), (_) => worker()));
    return results.cast<String>();
  }

  Future<String> uploadVideo(
    XFile file, {
    UploadProgressCallback? onProgress,
    MediaPurpose? purpose,
  }) async {
    onProgress = _dedupePercent(onProgress);
    onProgress?.call(UploadStage.compressing, 0);
    final video = await MediaCompressor.prepareVideo(
      file,
      onProgress: (f) => onProgress?.call(UploadStage.compressing, f),
    );
    try {
      final size = await video.file.length();
      final thumb = video.thumbnail;
      final target = await _requestTarget(
        kind: 'video',
        contentType: video.contentType,
        size: size,
        thumbnailSize: thumb?.length,
        purpose: purpose,
      );

      onProgress?.call(UploadStage.uploading, 0);
      await Future.wait([
        _put(
          target,
          video.file.openRead(),
          size,
          onProgress: (f) => onProgress?.call(UploadStage.uploading, f),
        ),
        if (thumb != null && target.thumbnail != null)
          // A missing poster frame just falls back to a placeholder in the
          // feed - not worth failing the whole post over.
          _put(target.thumbnail!, Stream.value(thumb), thumb.length).catchError(
            (Object e) => debugPrint('Thumbnail upload failed: $e'),
          ),
      ]);
      return target.publicUrl;
    } finally {
      await video.dispose();
    }
  }

  /// Upload progress fires per network chunk (hundreds of times for a
  /// reel); only pass through whole-percent changes so callers can
  /// setState on every call.
  static UploadProgressCallback? _dedupePercent(UploadProgressCallback? cb) {
    if (cb == null) return null;
    UploadStage? lastStage;
    var lastPercent = -1;
    return (stage, fraction) {
      final percent = (fraction * 100).floor();
      if (stage == lastStage && percent == lastPercent) return;
      lastStage = stage;
      lastPercent = percent;
      cb(stage, fraction);
    };
  }

  Future<String> uploadAudio(
    List<int> bytes,
    String filename, {
    MediaPurpose? purpose,
  }) async {
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    var contentType = sniffContentType(data) ?? 'audio/mp4';
    // An .m4a and an audio-only .webm share their container's signature
    // with video; we know this one is audio.
    if (contentType == 'video/mp4') contentType = 'audio/mp4';
    if (contentType == 'video/webm') contentType = 'audio/webm';
    final target = await _requestTarget(
      kind: 'audio',
      contentType: contentType,
      size: data.length,
      purpose: purpose,
    );
    await _put(target, Stream.value(data), data.length);
    return target.publicUrl;
  }

  Future<_UploadTarget> _requestTarget({
    required String kind,
    required String contentType,
    required int size,
    int? thumbnailSize,
    MediaPurpose? purpose,
  }) async {
    final res = await _apiClient.dio.post('/media/upload-url', data: {
      'kind': kind,
      'contentType': contentType,
      'size': size,
      'thumbnailSize': ?thumbnailSize,
      'purpose': ?purpose?.name,
    });
    return _UploadTarget.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> _put(
    _UploadTarget target,
    Stream<List<int>> body,
    int length, {
    void Function(double fraction)? onProgress,
  }) async {
    try {
      await _storageDio.put<void>(
        target.uploadUrl,
        data: body,
        options: Options(
          // Content-Type and Content-Length are both part of the URL's
          // signature - they must match what the backend signed exactly.
          headers: {...target.headers, Headers.contentLengthHeader: length},
          responseType: ResponseType.plain,
        ),
        onSendProgress: onProgress == null
            ? null
            : (sent, _) => onProgress((sent / length).clamp(0.0, 1.0)),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      debugPrint('Storage upload failed: $status ${e.response?.data}');
      throw MediaUploadException(
        status == null
            ? 'Upload failed. Check your connection and try again.'
            : 'Upload failed (error $status). Please try again.',
      );
    }
  }
}

final mediaUploadServiceProvider = Provider<MediaUploadService>(
  (ref) => MediaUploadService(ref.read(apiClientProvider)),
);
