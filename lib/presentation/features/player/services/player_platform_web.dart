import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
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
external JSObject? _querySelector(JSString selector);

@JS('document.createElement')
external JSObject _createElement(JSString tag);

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

@JS('window.addEventListener')
external void _addWindowListener(JSString type, JSFunction listener);

@JS('window.removeEventListener')
external void _removeWindowListener(JSString type, JSFunction listener);

@JS('window.innerWidth')
external JSNumber get _windowInnerWidth;

@JS('window.innerHeight')
external JSNumber get _windowInnerHeight;

@JS('screen.width')
external JSNumber get _screenWidth;

@JS('screen.height')
external JSNumber get _screenHeight;

@JS('window.matchMedia')
external JSObject _matchMedia(JSString query);

@JS('window.scrollTo')
external void _windowScrollTo(JSNumber x, JSNumber y);

@JS('document.documentElement')
external JSObject? get _documentElement;

bool _isMobileWebViewport() {
  try {
    final coarse =
        _matchMedia(
          '(pointer: coarse)'.toJS,
        ).getProperty<JSBoolean?>('matches'.toJS)?.toDart ??
        false;
    final minDim = math.min(
      _screenWidth.toDartDouble,
      _screenHeight.toDartDouble,
    );
    return coarse && minDim <= 600;
  } catch (_) {
    return false;
  }
}

/// Emits true when a mobile web viewport turns landscape, false when portrait.
Stream<bool> get deviceLandscapeChanges {
  late final StreamController<bool> changes;
  bool? last;
  final listener = ((JSAny? _) {
    if (!_isMobileWebViewport()) return;
    final landscape =
        _windowInnerWidth.toDartDouble > _windowInnerHeight.toDartDouble;
    if (last == landscape) return;
    last = landscape;
    changes.add(landscape);
  }).toJS;
  changes = StreamController<bool>(
    onListen: () {
      if (_isMobileWebViewport()) {
        last = _windowInnerWidth.toDartDouble > _windowInnerHeight.toDartDouble;
      }
      _addWindowListener('orientationchange'.toJS, listener);
      _addWindowListener('resize'.toJS, listener);
    },
    onCancel: () {
      _removeWindowListener('orientationchange'.toJS, listener);
      _removeWindowListener('resize'.toJS, listener);
      unawaited(changes.close());
    },
  );
  return changes.stream;
}

/// Best-effort fullscreen entry on physical mobile rotation; never throws when
/// browsers require a direct user gesture.
Future<bool> enterAutoWebFullscreen() async {
  try {
    final handled = await enterWebFullscreen();
    if (handled) return true;
    final docEl = _documentElement;
    if (docEl != null) {
      final fn = docEl.getProperty<JSAny?>('requestFullscreen'.toJS);
      if (fn != null && fn.isA<JSFunction>()) {
        final promise = docEl.callMethod<JSAny?>('requestFullscreen'.toJS);
        if (promise != null && promise.isA<JSPromise<JSAny?>>()) {
          await (promise as JSPromise<JSAny?>).toDart;
        }
        return true;
      }
    }
  } catch (_) {
    // Some mobile browsers require a user gesture for fullscreen; minimize chrome.
  }
  try {
    _windowScrollTo(0.toJS, 1.toJS);
  } catch (_) {}
  return false;
}

bool _supportsNativeVideoFullscreen() {
  final video = _querySelector('video'.toJS);
  if (video == null) return false;
  final prop = video.getProperty<JSAny?>('webkitEnterFullscreen'.toJS);
  if (prop != null && prop.isA<JSFunction>()) return true;
  final sup = video.getProperty<JSBoolean?>('webkitSupportsFullscreen'.toJS);
  return sup?.toDart ?? false;
}

/// Whether fullscreen gives the video more room than the page has. On iOS
/// Safari, standard page fullscreen is absent, so we use native AVPlayer video
/// fullscreen (`webkitEnterFullscreen`) when supported.
bool fullscreenEnlarges(Size window) =>
    (_fullscreenEnabled?.toDart ?? false) || _supportsNativeVideoFullscreen();

/// Attempts native iOS Safari `<video>.webkitEnterFullscreen()`. Returns true
/// if handled natively; false when standard document fullscreen should be used.
Future<bool> enterWebFullscreen() async {
  if (_fullscreenEnabled?.toDart ?? false) {
    return false;
  }
  final video = _querySelector('video'.toJS);
  if (video != null) {
    final fn = video.getProperty<JSAny?>('webkitEnterFullscreen'.toJS);
    if (fn != null && fn.isA<JSFunction>()) {
      try {
        video.setProperty('x-webkit-airplay'.toJS, 'allow'.toJS);
        video.callMethod<JSAny?>('webkitEnterFullscreen'.toJS);
        return true;
      } catch (_) {
        return false;
      }
    }
  }
  return false;
}

/// Exits native iOS video fullscreen when active. Returns true if standard
/// document fullscreen also needs to exit.
Future<bool> exitWebFullscreen() async {
  final video = _querySelector('video'.toJS);
  if (video != null) {
    final fn = video.getProperty<JSAny?>('webkitExitFullscreen'.toJS);
    if (fn != null && fn.isA<JSFunction>()) {
      try {
        video.callMethod<JSAny?>('webkitExitFullscreen'.toJS);
      } catch (_) {
        // Ignore if not currently in webkit fullscreen.
      }
    }
  }
  return _fullscreenElement != null;
}

/// Whether the browser exposes the Apple AirPlay target picker.
bool isAirPlaySupported() {
  final video = _querySelector('video'.toJS);
  if (video != null) {
    final picker = video.getProperty<JSAny?>(
      'webkitShowPlaybackTargetPicker'.toJS,
    );
    if (picker != null && picker.isA<JSFunction>()) return true;
  }
  final evt = globalContext.getProperty<JSAny?>(
    'WebKitPlaybackTargetAvailabilityEvent'.toJS,
  );
  return evt != null;
}

/// Enables AirPlay attributes on the active `<video>` and opens the native
/// Apple AirPlay picker sheet.
Future<bool> openAirPlayPicker() async {
  final video = _querySelector('video'.toJS);
  if (video == null) return false;
  try {
    video.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'x-webkit-airplay'.toJS,
      'allow'.toJS,
    );
    video.callMethod<JSAny?>('setAttribute'.toJS, 'airplay'.toJS, 'allow'.toJS);
    video.setProperty('disableRemotePlayback'.toJS, false.toJS);
    final fn = video.getProperty<JSAny?>('webkitShowPlaybackTargetPicker'.toJS);
    if (fn != null && fn.isA<JSFunction>()) {
      video.callMethod<JSAny?>('webkitShowPlaybackTargetPicker'.toJS);
      return true;
    }
  } catch (_) {
    return false;
  }
  return false;
}

/// Configures the active `<video>` DOM element for Apple Safari / AirPlay
/// playback and mirrors external WebVTT `<track>` elements so native iOS
/// fullscreen and Apple TV AirPlay display subtitles cleanly.
void configureWebVideoForApple(
  List<({String url, String label, String lang})> subtitles,
) {
  final video = _querySelector('video'.toJS);
  if (video == null) return;
  try {
    video.callMethod<JSAny?>(
      'setAttribute'.toJS,
      'x-webkit-airplay'.toJS,
      'allow'.toJS,
    );
    video.callMethod<JSAny?>('setAttribute'.toJS, 'airplay'.toJS, 'allow'.toJS);
    video.callMethod<JSAny?>('setAttribute'.toJS, 'playsinline'.toJS, ''.toJS);
    video.setProperty('disableRemotePlayback'.toJS, false.toJS);

    // Replace previously injected Filmbuster subtitle tracks cleanly.
    final oldTracks = video.callMethod<JSObject?>(
      'querySelectorAll'.toJS,
      'track[data-fb-sub="1"]'.toJS,
    );
    if (oldTracks != null) {
      final len =
          oldTracks.getProperty<JSNumber?>('length'.toJS)?.toDartInt ?? 0;
      for (var i = len - 1; i >= 0; i--) {
        final node = oldTracks.callMethod<JSObject?>('item'.toJS, i.toJS);
        node?.callMethod<JSAny?>('remove'.toJS);
      }
    }
    for (final sub in subtitles) {
      final track = _createElement('track'.toJS);
      track.callMethod<JSAny?>(
        'setAttribute'.toJS,
        'data-fb-sub'.toJS,
        '1'.toJS,
      );
      track.callMethod<JSAny?>(
        'setAttribute'.toJS,
        'kind'.toJS,
        'subtitles'.toJS,
      );
      track.callMethod<JSAny?>('setAttribute'.toJS, 'src'.toJS, sub.url.toJS);
      track.callMethod<JSAny?>(
        'setAttribute'.toJS,
        'label'.toJS,
        sub.label.toJS,
      );
      track.callMethod<JSAny?>(
        'setAttribute'.toJS,
        'srclang'.toJS,
        sub.lang.toJS,
      );
      video.callMethod<JSAny?>('appendChild'.toJS, track);
    }
  } catch (_) {
    // Non-fatal: playback proceeds without extra DOM track metadata.
  }
}

/// Reports when the page or native iOS video enters or leaves fullscreen.
Stream<bool> get fullscreenChanges {
  late final StreamController<bool> changes;
  final docTypes = ['fullscreenchange'.toJS, 'fullscreenerror'.toJS];
  final listener = ((JSAny? _) {
    final video = _querySelector('video'.toJS);
    final webkitFull =
        video
            ?.getProperty<JSBoolean?>('webkitDisplayingFullscreen'.toJS)
            ?.toDart ??
        false;
    changes.add(_fullscreenElement != null || webkitFull);
  }).toJS;
  final beginListener = ((JSAny? _) => changes.add(true)).toJS;
  final endListener = ((JSAny? _) => changes.add(false)).toJS;
  changes = StreamController(
    onListen: () {
      for (final type in docTypes) {
        _addDocumentListener(type, listener);
      }
      _addDocumentListener('webkitbeginfullscreen'.toJS, beginListener);
      _addDocumentListener('webkitendfullscreen'.toJS, endListener);
    },
    onCancel: () {
      for (final type in docTypes) {
        _removeDocumentListener(type, listener);
      }
      _removeDocumentListener('webkitbeginfullscreen'.toJS, beginListener);
      _removeDocumentListener('webkitendfullscreen'.toJS, endListener);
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
    await (video as _JsVideoElement).requestPictureInPicture().toDart;
    return true;
  } catch (_) {
    return false;
  }
}
