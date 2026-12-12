import 'dart:js_interop';

import '../../../../domain/models/playback_session.dart';

@JS('navigator.userAgent')
external JSString get _userAgent;

@JS('document.pictureInPictureEnabled')
external JSBoolean? get _pictureInPictureEnabled;

@JS('document.pictureInPictureElement')
external JSAny? get _pictureInPictureElement;

@JS('document.exitPictureInPicture')
external JSPromise<JSAny?> _exitPictureInPicture();

@JS('document.querySelector')
external _JsVideoElement? _querySelector(JSString selector);

extension type _JsVideoElement._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> requestPictureInPicture();
}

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

/// Feature-detects browser Picture-in-Picture support.
bool isPictureInPictureSupported() => _pictureInPictureEnabled?.toDart ?? false;

/// Toggles browser Picture-in-Picture on the active video element.
Future<bool> togglePictureInPicture() async {
  if (!isPictureInPictureSupported()) return false;
  try {
    if (_pictureInPictureElement != null) {
      await _exitPictureInPicture().toDart;
      return false;
    }
    final video = _querySelector('video'.toJS);
    if (video == null) return false;
    await video.requestPictureInPicture().toDart;
    return true;
  } catch (_) {
    return false;
  }
}
