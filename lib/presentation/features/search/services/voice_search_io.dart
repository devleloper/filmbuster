import 'dart:async';

import 'package:flutter/services.dart';

import 'voice_search_service.dart';

/// Native platform-channel speech recognition engine (`dev.devlet.filmbuster/speech`).
///
/// Requests microphone permission only when [start] is invoked. On platforms
/// without a registered native speech recognizer, reports
/// [VoiceSearchStatus.unavailable] cleanly without breaking text search.
class PlatformVoiceSearchEngine implements VoiceSearchEngine {
  PlatformVoiceSearchEngine({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handleCallback);
  }

  static const String _channelName = 'dev.devlet.filmbuster/speech';

  final MethodChannel _channel;
  final StreamController<VoiceSearchSnapshot> _controller =
      StreamController<VoiceSearchSnapshot>.broadcast();

  VoiceLocale _locale = VoiceLocale.russian;
  String _lastTranscript = '';
  bool _disposed = false;

  @override
  Stream<VoiceSearchSnapshot> get updates => _controller.stream;

  void _emit(VoiceSearchSnapshot snapshot) {
    if (_disposed || _controller.isClosed) return;
    _controller.add(snapshot);
  }

  @override
  Future<bool> isAvailable() async {
    try {
      final result = await _channel.invokeMethod<bool>('isAvailable');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> start({required VoiceLocale locale}) async {
    _locale = locale;
    _lastTranscript = '';
    _emit(
      VoiceSearchSnapshot(
        status: VoiceSearchStatus.requestingPermission,
        locale: locale,
      ),
    );
    try {
      final started = await _channel.invokeMethod<bool>('start', {
        'locale': locale.code,
      });
      if (started == false) {
        _emit(
          VoiceSearchSnapshot(
            status: VoiceSearchStatus.unavailable,
            locale: locale,
          ),
        );
      } else {
        _emit(
          VoiceSearchSnapshot(
            status: VoiceSearchStatus.listening,
            locale: locale,
          ),
        );
      }
    } on MissingPluginException {
      _emit(
        VoiceSearchSnapshot(
          status: VoiceSearchStatus.unavailable,
          locale: locale,
        ),
      );
    } on PlatformException catch (error) {
      final status = switch (error.code) {
        'permission_denied' => VoiceSearchStatus.permissionDenied,
        'unavailable' => VoiceSearchStatus.unavailable,
        'no_speech' => VoiceSearchStatus.noSpeech,
        _ => VoiceSearchStatus.error,
      };
      _emit(
        VoiceSearchSnapshot(
          status: status,
          locale: locale,
          errorMessage: error.message,
        ),
      );
    }
  }

  @override
  Future<void> stop() async {
    if (_lastTranscript.trim().isNotEmpty) {
      _emit(
        VoiceSearchSnapshot(
          status: VoiceSearchStatus.processing,
          locale: _locale,
          transcript: _lastTranscript,
        ),
      );
    }
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Nothing to stop when unavailable.
    } on PlatformException {
      // Ignore stop failures during teardown.
    }
  }

  @override
  Future<void> cancel() async {
    _lastTranscript = '';
    try {
      await _channel.invokeMethod<void>('cancel');
    } on MissingPluginException {
      // Nothing to cancel.
    } on PlatformException {
      // Ignore cancel failures during teardown.
    }
    _emit(VoiceSearchSnapshot(status: VoiceSearchStatus.idle, locale: _locale));
  }

  Future<dynamic> _handleCallback(MethodCall call) async {
    final args = call.arguments is Map
        ? Map<Object?, Object?>.from(call.arguments as Map)
        : const <Object?, Object?>{};
    switch (call.method) {
      case 'onPartial':
        final text = (args['text'] as String?) ?? '';
        _lastTranscript = text;
        _emit(
          VoiceSearchSnapshot(
            status: VoiceSearchStatus.listening,
            locale: _locale,
            transcript: text,
            soundLevel: ((args['level'] as num?) ?? 0.4).toDouble().clamp(0, 1),
          ),
        );
      case 'onFinal':
        final text = ((args['text'] as String?) ?? _lastTranscript).trim();
        _lastTranscript = text;
        if (text.isEmpty) {
          _emit(
            VoiceSearchSnapshot(
              status: VoiceSearchStatus.noSpeech,
              locale: _locale,
            ),
          );
        } else {
          _emit(
            VoiceSearchSnapshot(
              status: VoiceSearchStatus.success,
              locale: _locale,
              transcript: text,
              isFinal: true,
            ),
          );
        }
      case 'onSoundLevel':
        _emit(
          VoiceSearchSnapshot(
            status: VoiceSearchStatus.listening,
            locale: _locale,
            transcript: _lastTranscript,
            soundLevel: ((args['level'] as num?) ?? 0).toDouble().clamp(0, 1),
          ),
        );
      case 'onError':
        final code = (args['code'] as String?) ?? '';
        final status = switch (code) {
          'permission_denied' => VoiceSearchStatus.permissionDenied,
          'no_speech' => VoiceSearchStatus.noSpeech,
          'unavailable' => VoiceSearchStatus.unavailable,
          _ => VoiceSearchStatus.error,
        };
        _emit(
          VoiceSearchSnapshot(
            status: status,
            locale: _locale,
            errorMessage: args['message'] as String?,
          ),
        );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _channel.setMethodCallHandler(null);
    await _controller.close();
  }
}

VoiceSearchEngine createVoiceSearchEngineImpl() => PlatformVoiceSearchEngine();
