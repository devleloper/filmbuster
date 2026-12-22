import 'dart:async';
import 'dart:js_interop';
import 'dart:ui' show Size;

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

@JS('document.fullscreenEnabled')
external JSBoolean? get _fullscreenEnabled;

@JS('document.fullscreenElement')
external JSAny? get _fullscreenElement;

@JS('document.addEventListener')
external void _addDocumentListener(JSString type, JSFunction listener);

@JS('document.removeEventListener')
external void _removeDocumentListener(JSString type, JSFunction listener);

/// Whether fullscreen gives the video more room than the page has. Safari on
/// an iPhone has no fullscreen for a page.
bool fullscreenEnlarges(Size window) => _fullscreenEnabled?.toDart ?? false;

/// Reports when the page enters or leaves fullscreen, whoever asked for it,
/// and when the browser refuses to enter it.
Stream<bool> get fullscreenChanges {
  late final StreamController<bool> changes;
  final types = ['fullscreenchange'.toJS, 'fullscreenerror'.toJS];
  final listener = ((JSAny? _) => changes.add(_fullscreenElement != null)).toJS;
  changes = StreamController(
    onListen: () {
      for (final type in types) {
        _addDocumentListener(type, listener);
      }
    },
    onCancel: () {
      for (final type in types) {
        _removeDocumentListener(type, listener);
      }
      unawaited(changes.close());
    },
  );
  return changes.stream;
}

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
