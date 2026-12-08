import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// For screens that loop a video preview (new reel, new story): pauses it
/// while the app is minimised or behind another app, and resumes it when the
/// user comes back - so no video or sound keeps running unseen.
mixin PauseVideoInBackground<T extends StatefulWidget> on State<T> {
  /// The video to pause, or null when there's none yet.
  VideoPlayerController? get backgroundPausableVideo;

  late final _observer = _LifecycleObserver(_onLifecycleChange);
  bool _pausedForBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_observer);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_observer);
    super.dispose();
  }

  void _onLifecycleChange(AppLifecycleState state) {
    final video = backgroundPausableVideo;
    if (video == null || !video.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      if (_pausedForBackground) video.play();
      _pausedForBackground = false;
    } else if (video.value.isPlaying) {
      _pausedForBackground = true;
      video.pause();
    }
  }
}

class _LifecycleObserver with WidgetsBindingObserver {
  final void Function(AppLifecycleState) onChange;

  _LifecycleObserver(this.onChange);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => onChange(state);
}
