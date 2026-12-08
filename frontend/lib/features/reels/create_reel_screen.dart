import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../../core/widgets/pause_video_in_background.dart';
import '../../core/api_client.dart';
import '../../core/media_upload_service.dart';
import '../../core/session/session_controller.dart';
import '../../core/widgets/upload_progress_label.dart';
import '../../models/area_post.dart';
import '../area/area_repository.dart';
import 'reels_repository.dart';

import 'package:frontend/l10n/l10n.dart';

class CreateReelScreen extends ConsumerStatefulWidget {
  const CreateReelScreen({super.key});

  @override
  ConsumerState<CreateReelScreen> createState() => _CreateReelScreenState();
}

// Matches Instagram Reels' cap - keeps upload size (and R2 storage) bounded
// without a hard block on "normal" clips.
const _maxReelDuration = Duration(seconds: 90);

class _CreateReelScreenState extends ConsumerState<CreateReelScreen>
    with PauseVideoInBackground<CreateReelScreen> {
  @override
  VideoPlayerController? get backgroundPausableVideo => _videoController;

  final _captionController = TextEditingController();
  XFile? _video;
  VideoPlayerController? _videoController;
  bool _loading = false;
  String? _error;
  AreaPost? _linkedPost;

  UploadStage? _uploadStage;
  double _uploadFraction = 0;

  void _onUploadProgress(UploadStage stage, double fraction) {
    if (!mounted) return;
    setState(() {
      _uploadStage = stage;
      _uploadFraction = fraction;
    });
  }

  Future<void> _pickShopPost() async {
    final area = ref.read(sessionControllerProvider).value?.user?.area;
    if (area == null) return;
    try {
      final shopPosts = await ref
          .read(areaRepositoryProvider)
          .list(area, kind: AreaPostKind.shop, mine: true);
      if (!mounted) return;
      if (shopPosts.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.youDonTHaveAnyShop)));
        return;
      }
      final selected = await showModalBottomSheet<AreaPost>(
        context: context,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: shopPosts
                .map(
                  (p) => ListTile(title: Text(p.title), onTap: () => Navigator.of(context).pop(p)),
                )
                .toList(),
          ),
        ),
      );
      if (selected != null) setState(() => _linkedPost = selected);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  Future<void> _pickVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    _videoController?.dispose();
    final controller = VideoPlayerController.networkUrl(Uri.parse(picked.path));
    await controller.initialize();

    // ImagePicker's maxDuration only limits camera recording, not gallery
    // picks - this is the only enforcement point for an already-recorded
    // clip someone selects from their gallery.
    if (controller.value.duration > _maxReelDuration) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _error = l10n.reelsAreLimitedToSecondsPick(_maxReelDuration.inSeconds);
        _video = null;
        _videoController = null;
      });
      return;
    }

    controller.setLooping(true);
    controller.play();
    if (!mounted) return;
    setState(() {
      _video = picked;
      _videoController = controller;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_video == null) {
      setState(() => _error = l10n.pickAVideoFirst);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final videoUrl = await ref
          .read(mediaUploadServiceProvider)
          .uploadVideo(_video!, onProgress: _onUploadProgress);
      await ref
          .read(reelsRepositoryProvider)
          .create(
            videoUrl: videoUrl,
            caption: _captionController.text.trim(),
            linkedAreaPostId: _linkedPost?.id,
          );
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
    _captionController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.newReel)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: _videoController != null && _videoController!.value.isInitialized
                  ? AspectRatio(
                      aspectRatio: _videoController!.value.aspectRatio,
                      child: VideoPlayer(_videoController!),
                    )
                  : InkWell(
                      onTap: _pickVideo,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black12,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.video_call_outlined, size: 48),
                              SizedBox(height: 8),
                              Text(context.l10n.tapToPickAVideo),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _captionController,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: context.l10n.captionOptional,
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickShopPost,
              icon: const Icon(Icons.storefront),
              label: Text(
                _linkedPost != null
                    ? context.l10n.shopping(_linkedPost!.title)
                    : context.l10n.linkAShopPostOptional,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? UploadProgressLabel(stage: _uploadStage, fraction: _uploadFraction)
                    : Text(context.l10n.postReel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
