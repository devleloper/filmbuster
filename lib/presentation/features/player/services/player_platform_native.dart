import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/playback_session.dart';

const _pipChannel = MethodChannel('dev.devlet.filmbuster/pip');
const _airPlayChannel = MethodChannel('dev.filmbuster/airplay');
const _windowFullscreenChannel = EventChannel(
  'dev.devlet.filmbuster/window_fullscreen',
);

/// Detects the server playback profile for native builds.
PlaybackProfile detectPlaybackProfile() => PlaybackProfile.nativeMpv;

/// Picture-in-Picture is offered on Android; iOS and macOS keep it hidden.
bool isPictureInPictureSupported() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Native AirPlay picker is offered on Apple platforms (backed by AVRoutePickerView).
bool isAirPlaySupported() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Opens the native iOS AirPlay route picker sheet.
Future<bool> openAirPlayPicker() async {
  if (!isAirPlaySupported()) return false;
  try {
    final ok = await _airPlayChannel.invokeMethod<bool>('showPicker');
    return ok ?? false;
  } catch (_) {
    return false;
  }
}

/// No-op on native platforms (web `<video>` DOM configuration only).
Future<bool> enterWebFullscreen() async => false;

/// No-op on native platforms (web `<video>` DOM configuration only).
Future<bool> exitWebFullscreen() async => false;

/// No-op on native platforms (web `<video>` DOM configuration only).
void configureWebVideoForApple(
  List<({String url, String label, String lang})> subtitles,
) {}

/// Reports whether the window is fullscreen, now and whenever it changes, by
/// its green button and its menu too. Phones and tablets have no such window.
Stream<bool> get fullscreenChanges =>
    defaultTargetPlatform == TargetPlatform.macOS
    ? _windowFullscreenChannel.receiveBroadcastStream().cast<bool>()
    : const Stream.empty();

/// Mobile web orientation stream (native phones use WidgetsBindingObserver).
Stream<bool> get deviceLandscapeChanges => const Stream.empty();

/// No-op on native platforms.
Future<bool> enterAutoWebFullscreen() async => false;

/// Whether fullscreen gives the video more room than a [window] of this size
/// has: a phone held upright turns on its side, while on one that lies on its
/// side already and on a tablet the app has the whole screen as it is.
bool fullscreenEnlarges(Size window) => switch (defaultTargetPlatform) {
  TargetPlatform.android || TargetPlatform.iOS =>
    window.width < window.height &&
        window.width < ResponsiveBreakpoint.medium.minWidth,
  _ => true,
};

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
