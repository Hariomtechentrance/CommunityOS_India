import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart' as ap;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';
import '../../core/widgets/pause_video_in_background.dart';
import '../../core/api_client.dart';
import '../../core/media_upload_service.dart';
import '../../core/voice_note_config.dart';
import '../../core/widgets/upload_progress_label.dart';
import '../../models/story.dart';
import 'story_repository.dart';
import 'story_sticker_editor.dart';

import 'package:frontend/l10n/l10n.dart';

/// "Share to story" flow - pick a photo or video, optionally add emoji/text
/// stickers (photo only - baked into the pixels) and/or a recorded voice
/// note (also photo only - video already has its own audio track), preview,
/// post.
class CreateStoryScreen extends ConsumerStatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  ConsumerState<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

// A story is meant to be a quick update, not a short film - also keeps
// upload size (and R2 storage cost) bounded.
const _maxStoryVideoDuration = Duration(seconds: 60);

class _CreateStoryScreenState extends ConsumerState<CreateStoryScreen>
    with PauseVideoInBackground<CreateStoryScreen> {
  @override
  VideoPlayerController? get backgroundPausableVideo => _videoController;

  XFile? _image;
  XFile? _video;
  VideoPlayerController? _videoController;
  bool _loading = false;
  String? _error;

  UploadStage? _uploadStage;
  double _uploadFraction = 0;

  void _onUploadProgress(UploadStage stage, double fraction) {
    if (!mounted) return;
    setState(() {
      _uploadStage = stage;
      _uploadFraction = fraction;
    });
  }

  // Stickers (photo stories only) - baked into the image's pixels once set.
  Uint8List? _stickeredBytes;

  // Voice note (photo stories only).
  final _recorder = AudioRecorder();
  final _audioPlayer = ap.AudioPlayer();
  bool _recording = false;
  String? _audioPath;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null) return;
    setState(() {
      _image = picked;
      _video = null;
      _videoController?.dispose();
      _videoController = null;
      _stickeredBytes = null;
    });
  }

  Future<void> _pickVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    _videoController?.dispose();
    final controller = VideoPlayerController.networkUrl(Uri.parse(picked.path));
    await controller.initialize();

    if (controller.value.duration > _maxStoryVideoDuration) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _error = l10n.storyVideosAreLimitedToSeconds(_maxStoryVideoDuration.inSeconds);
        _videoController = null;
      });
      return;
    }

    await controller.setLooping(true);
    await controller.play();
    if (!mounted) return;
    setState(() {
      _video = picked;
      _image = null;
      _videoController = controller;
      _audioPath = null;
      _stickeredBytes = null;
      _error = null;
    });
  }

  Future<void> _openStickerEditor() async {
    if (_image == null) return;
    final bytes = await Navigator.of(
      context,
    ).push<Uint8List?>(MaterialPageRoute(builder: (_) => StoryStickerEditor(image: _image!)));
    if (bytes != null) setState(() => _stickeredBytes = bytes);
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      final path = await _recorder.stop();
      setState(() {
        _recording = false;
        _audioPath = path;
      });
      return;
    }
    if (!await _recorder.hasPermission()) {
      setState(() => _error = l10n.microphonePermissionIsNeededToRecord);
      return;
    }
    await _recorder.start(voiceNoteRecordConfig, path: 'voice-note.m4a');
    setState(() {
      _recording = true;
      _audioPath = null;
    });
  }

  void _removeAudio() {
    setState(() => _audioPath = null);
  }

  Future<void> _share() async {
    if (_image == null && _video == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final upload = ref.read(mediaUploadServiceProvider);
      String mediaUrl;
      StoryMediaType mediaType;
      if (_image != null) {
        mediaUrl = _stickeredBytes != null
            ? await upload.uploadImageBytes(
                _stickeredBytes!,
                'story-stickers.png',
                purpose: MediaPurpose.story,
              )
            : await upload.upload(_image!, purpose: MediaPurpose.story);
        mediaType = StoryMediaType.image;
      } else {
        mediaUrl = await upload.uploadVideo(
          _video!,
          onProgress: _onUploadProgress,
          purpose: MediaPurpose.story,
        );
        mediaType = StoryMediaType.video;
      }
      String? audioUrl;
      if (_image != null && _audioPath != null) {
        final bytes = await XFile(_audioPath!).readAsBytes();
        audioUrl = await upload.uploadAudio(bytes, 'voice-note.m4a', purpose: MediaPurpose.story);
      }
      await ref
          .read(storyRepositoryProvider)
          .create(mediaUrl: mediaUrl, mediaType: mediaType, audioUrl: audioUrl);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _uploadStage = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _recorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasMedia = _image != null || _video != null;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(context.l10n.newStory),
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _image != null
                  ? (_stickeredBytes != null
                        ? Image.memory(_stickeredBytes!, fit: BoxFit.contain)
                        : (kIsWeb
                              ? Image.network(_image!.path, fit: BoxFit.contain)
                              : Image.file(File(_image!.path), fit: BoxFit.contain)))
                  : _videoController != null && _videoController!.value.isInitialized
                  ? AspectRatio(
                      aspectRatio: _videoController!.value.aspectRatio,
                      child: VideoPlayer(_videoController!),
                    )
                  : const Icon(Icons.add_photo_alternate, color: Colors.white54, size: 80),
            ),
          ),
          if (_video != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                context.l10n.stickersAndVoiceNotesArenT,
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ),
          if (_image != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: _openStickerEditor,
                    icon: const Icon(Icons.emoji_emotions_outlined),
                    label: Text(context.l10n.stickers),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: _toggleRecording,
                    icon: Icon(_recording ? Icons.stop_circle : Icons.mic),
                    label: Text(
                      _recording ? context.l10n.stopRecording : context.l10n.addVoiceNote,
                    ),
                  ),
                  if (_audioPath != null) ...[
                    const SizedBox(width: 12),
                    IconButton(
                      icon: const Icon(Icons.play_arrow, color: Colors.white),
                      onPressed: () => _audioPlayer.play(ap.UrlSource(_audioPath!)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.white),
                      onPressed: _removeAudio,
                    ),
                  ],
                ],
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      // Three buttons share the row: keep the padding small and let
                      // a long label shrink instead of being cut off.
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: _pickImage,
                      icon: const Icon(Icons.photo),
                      label: FittedBox(fit: BoxFit.scaleDown, child: Text(context.l10n.photo)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      // Three buttons share the row: keep the padding small and let
                      // a long label shrink instead of being cut off.
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: _pickVideo,
                      icon: const Icon(Icons.videocam),
                      label: FittedBox(fit: BoxFit.scaleDown, child: Text(context.l10n.video)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: hasMedia && !_loading ? _share : null,
                      child: _loading
                          ? UploadProgressLabel(
                              stage: _uploadStage,
                              fraction: _uploadFraction,
                              compact: true,
                            )
                          : Text(context.l10n.actionShare),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
