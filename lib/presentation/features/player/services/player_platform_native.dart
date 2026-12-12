import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/playback_session.dart';

const _pipChannel = MethodChannel('dev.devlet.filmbuster/pip');

/// Detects the server playback profile for native builds.
PlaybackProfile detectPlaybackProfile() => PlaybackProfile.nativeMpv;

/// Picture-in-Picture is offered on Android; iOS and macOS keep it hidden.
bool isPictureInPictureSupported() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Enters Picture-in-Picture on Android via the platform channel.
Future<bool> togglePictureInPicture() async {
  if (!isPictureInPictureSupported()) return false;
  try {
    final entered = await _pipChannel.invokeMethod<bool>(
      'enterPictureInPicture',
    );
    return entered ?? false;
  } catch (_) {
    return false;
  }
}
