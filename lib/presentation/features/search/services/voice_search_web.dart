import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'voice_search_service.dart';

/// Browser Web Speech API (`SpeechRecognition` / `webkitSpeechRecognition`)
/// implementation for Chrome, Edge, and Safari on Web.
///
/// Requests microphone access strictly on user-initiated [start], streams
/// interim transcripts, and auto-completes on speech pause.
class WebVoiceSearchEngine implements VoiceSearchEngine {
  final StreamController<VoiceSearchSnapshot> _controller =
      StreamController<VoiceSearchSnapshot>.broadcast();

  JSObject? _recognition;
  VoiceLocale _locale = VoiceLocale.russian;
  String _transcript = '';
  bool _gotResult = false;
  bool _terminalEmitted = false;
  bool _disposed = false;

  @override
  Stream<VoiceSearchSnapshot> get updates => _controller.stream;

  void _emit(VoiceSearchSnapshot snapshot) {
    if (_disposed || _controller.isClosed) return;
    _controller.add(snapshot);
  }

  JSFunction? _constructor() {
    final g = globalContext;
    final std = g.getProperty<JSAny?>('SpeechRecognition'.toJS);
    if (std != null && std.isA<JSFunction>()) return std as JSFunction;
    final webkit = g.getProperty<JSAny?>('webkitSpeechRecognition'.toJS);
    if (webkit != null && webkit.isA<JSFunction>()) return webkit as JSFunction;
    return null;
  }

  @override
  Future<bool> isAvailable() async => _constructor() != null;

  @override
  Future<void> start({required VoiceLocale locale}) async {
    _stopActive(silent: true);
    _locale = locale;
    _transcript = '';
    _gotResult = false;
    _terminalEmitted = false;

    final ctor = _constructor();
    if (ctor == null) {
      _emit(
        VoiceSearchSnapshot(
          status: VoiceSearchStatus.unavailable,
          locale: locale,
        ),
      );
      return;
    }

    _emit(
      VoiceSearchSnapshot(
        status: VoiceSearchStatus.requestingPermission,
        locale: locale,
      ),
    );

    try {
      final rec = ctor.callAsConstructor<JSObject>();
      _recognition = rec;
      rec.setProperty('lang'.toJS, locale.code.toJS);
      rec.setProperty('interimResults'.toJS, true.toJS);
      rec.setProperty('continuous'.toJS, false.toJS);
      rec.setProperty('maxAlternatives'.toJS, 1.toJS);

      rec.setProperty(
        'onstart'.toJS,
        ((JSAny? _) {
          _emit(
            VoiceSearchSnapshot(
              status: VoiceSearchStatus.listening,
              locale: _locale,
              soundLevel: 0.35,
            ),
          );
        }).toJS,
      );

      rec.setProperty(
        'onresult'.toJS,
        ((JSObject event) {
          final results = event.getProperty<JSObject?>('results'.toJS);
          if (results == null) return;
          final len =
              results.getProperty<JSNumber?>('length'.toJS)?.toDartInt ?? 0;
          final buffer = StringBuffer();
          var isFinal = false;
          for (var i = 0; i < len; i++) {
            final item = results.getProperty<JSObject?>(i.toJS);
            if (item == null) continue;
            final finalFlag =
                item.getProperty<JSBoolean?>('isFinal'.toJS)?.toDart ?? false;
            if (finalFlag) isFinal = true;
            final alt = item.getProperty<JSObject?>(0.toJS);
            final text =
                alt?.getProperty<JSString?>('transcript'.toJS)?.toDart ?? '';
            if (text.isNotEmpty) {
              if (buffer.isNotEmpty) buffer.write(' ');
              buffer.write(text.trim());
            }
          }
          final text = buffer.toString().trim();
          if (text.isEmpty) return;
          _transcript = text;
          _gotResult = true;
          if (isFinal) {
            _terminalEmitted = true;
            _emit(
              VoiceSearchSnapshot(
                status: VoiceSearchStatus.success,
                locale: _locale,
                transcript: text,
                isFinal: true,
              ),
            );
          } else {
            _emit(
              VoiceSearchSnapshot(
                status: VoiceSearchStatus.listening,
                locale: _locale,
                transcript: text,
                soundLevel: 0.7,
              ),
            );
          }
        }).toJS,
      );

      rec.setProperty(
        'onerror'.toJS,
        ((JSObject event) {
          _terminalEmitted = true;
          final code =
              event.getProperty<JSString?>('error'.toJS)?.toDart ?? 'unknown';
          final status = switch (code) {
            'not-allowed' ||
            'service-not-allowed' => VoiceSearchStatus.permissionDenied,
            'no-speech' => VoiceSearchStatus.noSpeech,
            'aborted' => VoiceSearchStatus.idle,
            _ => VoiceSearchStatus.error,
          };
          _emit(
            VoiceSearchSnapshot(
              status: status,
              locale: _locale,
              errorMessage: code,
            ),
          );
        }).toJS,
      );

      rec.setProperty(
        'onend'.toJS,
        ((JSAny? _) {
          if (_terminalEmitted) return;
          _terminalEmitted = true;
          if (_gotResult && _transcript.isNotEmpty) {
            _emit(
              VoiceSearchSnapshot(
                status: VoiceSearchStatus.success,
                locale: _locale,
                transcript: _transcript,
                isFinal: true,
              ),
            );
          } else {
            _emit(
              VoiceSearchSnapshot(
                status: VoiceSearchStatus.noSpeech,
                locale: _locale,
              ),
            );
          }
        }).toJS,
      );

      rec.callMethod<JSAny?>('start'.toJS);
    } catch (error) {
      _terminalEmitted = true;
      final msg = error.toString().toLowerCase();
      // Safari/iOS may block async start() outside a direct tap gesture; drop
      // to idle so the user can tap the mic button directly to begin cleanly.
      final status = msg.contains('not-allowed') || msg.contains('notallowed')
          ? VoiceSearchStatus.idle
          : VoiceSearchStatus.error;
      _emit(
        VoiceSearchSnapshot(
          status: status,
          locale: locale,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  @override
  Future<void> stop() async {
    final rec = _recognition;
    if (rec == null) return;
    if (_transcript.isNotEmpty) {
      _emit(
        VoiceSearchSnapshot(
          status: VoiceSearchStatus.processing,
          locale: _locale,
          transcript: _transcript,
        ),
      );
    }
    try {
      rec.callMethod<JSAny?>('stop'.toJS);
    } catch (_) {
      // Ignore browser stop errors.
    }
  }

  @override
  Future<void> cancel() async {
    _terminalEmitted = true;
    _stopActive(silent: false);
  }

  void _stopActive({required bool silent}) {
    final rec = _recognition;
    _recognition = null;
    if (rec != null) {
      try {
        rec.callMethod<JSAny?>('abort'.toJS);
      } catch (_) {
        // Ignore abort errors on already-stopped recognition.
      }
    }
    if (!silent) {
      _emit(
        VoiceSearchSnapshot(status: VoiceSearchStatus.idle, locale: _locale),
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _stopActive(silent: true);
    await _controller.close();
  }
}

VoiceSearchEngine createVoiceSearchEngineImpl() => WebVoiceSearchEngine();
