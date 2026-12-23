import 'dart:async';

import 'voice_search_io.dart'
    if (dart.library.js_interop) 'voice_search_web.dart';

/// Lifecycle states of a voice search session.
enum VoiceSearchStatus {
  idle,
  requestingPermission,
  listening,
  processing,
  success,
  noSpeech,
  permissionDenied,
  unavailable,
  error,
}

/// Supported voice recognition locales (extensible by adding entries here).
class VoiceLocale {
  const VoiceLocale({required this.code, required this.shortLabel});

  final String code;
  final String shortLabel;

  static const VoiceLocale russian = VoiceLocale(
    code: 'ru-RU',
    shortLabel: 'RU',
  );
  static const VoiceLocale english = VoiceLocale(
    code: 'en-US',
    shortLabel: 'EN',
  );

  static const List<VoiceLocale> supported = [russian, english];

  static VoiceLocale forLanguageCode(String languageCode) {
    final lower = languageCode.toLowerCase();
    return lower.startsWith('ru') ? russian : english;
  }
}

/// Immutable state emitted by [VoiceSearchEngine].
class VoiceSearchSnapshot {
  const VoiceSearchSnapshot({
    required this.status,
    required this.locale,
    this.transcript = '',
    this.isFinal = false,
    this.soundLevel = 0,
    this.errorMessage,
  });

  final VoiceSearchStatus status;
  final VoiceLocale locale;
  final String transcript;
  final bool isFinal;
  final double soundLevel;
  final String? errorMessage;

  bool get isActive =>
      status == VoiceSearchStatus.requestingPermission ||
      status == VoiceSearchStatus.listening ||
      status == VoiceSearchStatus.processing;

  VoiceSearchSnapshot copyWith({
    VoiceSearchStatus? status,
    VoiceLocale? locale,
    String? transcript,
    bool? isFinal,
    double? soundLevel,
    String? errorMessage,
    bool clearError = false,
  }) => VoiceSearchSnapshot(
    status: status ?? this.status,
    locale: locale ?? this.locale,
    transcript: transcript ?? this.transcript,
    isFinal: isFinal ?? this.isFinal,
    soundLevel: soundLevel ?? this.soundLevel,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
  );
}

/// Platform-agnostic contract for on-device / browser speech recognition.
abstract interface class VoiceSearchEngine {
  Stream<VoiceSearchSnapshot> get updates;

  Future<bool> isAvailable();

  Future<void> start({required VoiceLocale locale});

  Future<void> stop();

  Future<void> cancel();

  Future<void> dispose();
}

/// Creates the platform-appropriate [VoiceSearchEngine].
VoiceSearchEngine createPlatformVoiceSearchEngine() =>
    createVoiceSearchEngineImpl();
