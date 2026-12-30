import '../../domain/models/playback_session.dart';

/// Detects the server playback profile for native builds.
PlaybackProfile detectPlaybackProfile() => PlaybackProfile.nativeMpv;
