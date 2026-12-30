import 'dart:js_interop';

import '../../domain/models/playback_session.dart';

@JS('navigator.userAgent')
external JSString get _userAgent;

/// Detects the browser engine profile for web playback negotiation.
PlaybackProfile detectPlaybackProfile() {
  final ua = _userAgent.toDart.toLowerCase();
  if (ua.contains('firefox')) return PlaybackProfile.webFirefox;
  if (ua.contains('safari') &&
      !ua.contains('chrome') &&
      !ua.contains('chromium') &&
      !ua.contains('android')) {
    return PlaybackProfile.webSafari;
  }
  return PlaybackProfile.webChromium;
}
