import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:video_compress/video_compress.dart';

/// A user-facing upload failure. [toString] is the message, so
/// `apiErrorMessage(e)` shows it as-is.
class MediaUploadException implements Exception {
  final String message;
  const MediaUploadException(this.message);

  @override
  String toString() => message;
}

class CompressedImage {
  final Uint8List bytes;
  final String contentType;
  const CompressedImage(this.bytes, this.contentType);
}

/// A video ready to upload: either the on-device compressed copy or, when
/// compression wasn't possible or didn't help, the original pick.
class PreparedVideo {
  final XFile file;
  final String contentType;

  /// JPEG poster frame, uploaded next to the video as `<same-key>.jpg` so
  /// feed cards can show it without loading the video. Null on web.
  final Uint8List? thumbnail;

  final bool _usesPluginCache;

  const PreparedVideo._(this.file, this.contentType, this.thumbnail, this._usesPluginCache);

  /// Deletes the compressed temp file. Call once the upload has finished
  /// (or failed) - compressed reels are tens of MB each.
  Future<void> dispose() async {
    if (!_usesPluginCache) return;
    try {
      await VideoCompress.deleteAllCache();
    } catch (_) {
      // Best-effort cleanup only.
    }
  }
}

/// Shrinks media on the user's phone before it's uploaded, so storage holds
/// delivery-sized files rather than camera originals:
///
/// * Photos: shorter side capped at 1080px (Instagram's feed width), WebP
///   at quality 80. A 3-5MB camera photo typically lands at 100-250KB. Also
///   strips EXIF, which on a locality app matters: camera photos carry the
///   exact GPS coordinates they were taken at.
/// * Videos: re-encoded to H.264 at max 720x1280 (~2Mbps), so a 30s 1080p/4K
///   clip of 60-200MB becomes roughly 6-9MB.
///
/// Compression is best-effort: if it fails or isn't available (the web
/// build), the original is uploaded instead and the backend's per-type size
/// caps decide whether that's acceptable.
class MediaCompressor {
  static const _imageShortSide = 1080;
  static const _imageQuality = 80;
  static const _thumbShortSide = 720;
  static const _thumbQuality = 70;

  /// video_compress and flutter_image_compress's native paths only exist on
  /// mobile; the web build uploads originals.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<CompressedImage> compressImage(Uint8List original) async {
    final originalType = sniffContentType(original);

    // Re-encoding would flatten an animated GIF to its first frame.
    if (originalType == 'image/gif') return CompressedImage(original, originalType!);

    if (isSupported) {
      try {
        final out = await FlutterImageCompress.compressWithList(
          original,
          // Despite the names, these cap the *shorter* side: the image is
          // scaled down (never up) until one side reaches this size.
          minWidth: _imageShortSide,
          minHeight: _imageShortSide,
          quality: _imageQuality,
          // WebP rather than JPEG: ~25-30% smaller at the same quality, and
          // it keeps transparency (business logos, sticker PNGs) where JPEG
          // would turn it black.
          format: CompressFormat.webp,
          keepExif: false,
        );
        if (out.isNotEmpty) return CompressedImage(out, 'image/webp');
      } catch (e) {
        debugPrint('Image compression failed, uploading original: $e');
      }
    }

    if (originalType == null || originalType == 'image/heic') {
      throw const MediaUploadException(
        "This photo's format isn't supported. Please pick a JPG or PNG.",
      );
    }
    return CompressedImage(original, originalType);
  }

  static Future<PreparedVideo> prepareVideo(
    XFile original, {
    void Function(double fraction)? onProgress,
  }) async {
    if (!isSupported) {
      return PreparedVideo._(original, await _videoContentType(original), null, false);
    }

    var file = original;
    var compressed = false;
    Subscription? progressSub;
    try {
      progressSub = VideoCompress.compressProgress$.subscribe(
        (percent) => onProgress?.call((percent / 100).clamp(0.0, 1.0)),
      );
      final info = await VideoCompress.compressVideo(
        original.path,
        quality: VideoQuality.Res1280x720Quality,
        includeAudio: true,
      );
      final outPath = info?.path;
      if (outPath != null) {
        final out = XFile(outPath);
        final outLength = await out.length();
        // An already-small clip can come out *bigger* after re-encoding -
        // keep whichever is smaller.
        if (outLength > 0 && outLength < await original.length()) {
          file = out;
          compressed = true;
        }
      }
    } catch (e) {
      debugPrint('Video compression failed, uploading original: $e');
    } finally {
      progressSub?.unsubscribe();
    }

    final contentType = compressed ? 'video/mp4' : await _videoContentType(original);
    return PreparedVideo._(file, contentType, await _videoThumbnail(file.path), true);
  }

  static Future<Uint8List?> _videoThumbnail(String path) async {
    try {
      final frame = await VideoCompress.getByteThumbnail(path, quality: 90);
      if (frame == null || frame.isEmpty) return null;
      // The raw frame is full video resolution (up to 4K); a feed card
      // never needs more than 720px.
      return await FlutterImageCompress.compressWithList(
        frame,
        minWidth: _thumbShortSide,
        minHeight: _thumbShortSide,
        quality: _thumbQuality,
        format: CompressFormat.jpeg,
      );
    } catch (e) {
      debugPrint('Video thumbnail failed: $e');
      return null;
    }
  }

  static Future<String> _videoContentType(XFile file) async {
    final head = await file.openRead(0, 16).fold<List<int>>([], (a, b) => a..addAll(b));
    final sniffed = sniffContentType(head);
    if (sniffed != null && sniffed.startsWith('video/')) return sniffed;
    final name = file.name.toLowerCase();
    if (name.endsWith('.mov')) return 'video/quicktime';
    if (name.endsWith('.webm')) return 'video/webm';
    return 'video/mp4';
  }
}

/// Identifies a file's real format from its first bytes. Filenames and
/// picker-reported MIME types are unreliable here: Android often reports
/// none, web blob paths have no extension, and our recorder always names
/// its output ".m4a" whatever the platform actually encoded.
String? sniffContentType(List<int> b) {
  bool at(int offset, List<int> sig) {
    if (b.length < offset + sig.length) return false;
    for (var i = 0; i < sig.length; i++) {
      if (b[offset + i] != sig[i]) return false;
    }
    return true;
  }

  if (at(0, const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (at(0, 'GIF8'.codeUnits)) return 'image/gif';
  if (at(0, 'RIFF'.codeUnits) && at(8, 'WEBP'.codeUnits)) return 'image/webp';
  if (at(0, 'RIFF'.codeUnits) && at(8, 'WAVE'.codeUnits)) return 'audio/wav';
  if (at(4, 'ftyp'.codeUnits)) {
    if (at(8, 'qt  '.codeUnits)) return 'video/quicktime';
    if (at(8, 'M4A '.codeUnits) || at(8, 'M4B '.codeUnits)) return 'audio/mp4';
    for (final brand in const ['heic', 'heix', 'hevc', 'mif1', 'msf1']) {
      if (at(8, brand.codeUnits)) return 'image/heic';
    }
    return 'video/mp4';
  }
  if (at(0, const [0x1A, 0x45, 0xDF, 0xA3])) return 'video/webm';
  if (at(0, 'OggS'.codeUnits)) return 'audio/ogg';
  if (at(0, 'ID3'.codeUnits)) return 'audio/mpeg';
  if (b.length >= 2 && b[0] == 0xFF && (b[1] & 0xF6) == 0xF0) return 'audio/aac';
  if (b.length >= 2 && b[0] == 0xFF && (b[1] & 0xE0) == 0xE0) return 'audio/mpeg';
  return null;
}
