import 'package:equatable/equatable.dart';

import 'json_parsing.dart';

/// How media bytes are delivered to the player.
enum SourceDelivery { progressive, hls }

/// How the server prepares media for the requesting player profile.
enum PlaybackMode { direct, remux, transcode }

/// Player capability profile sent when opening a playback session.
enum PlaybackProfile {
  webChromium('web-chromium'),
  webFirefox('web-firefox'),
  webSafari('web-safari'),
  nativeMpv('native-mpv');

  const PlaybackProfile(this.wireValue);

  final String wireValue;
}

/// Subtitle container/text formats advertised by the server.
enum SubtitleFormat { webvtt, srt, ass, pgs }

/// Alias kept alongside [SubtitleTrackInfo] for movie source subtitles.
typedef SubtitleTrackModel = SubtitleTrackInfo;

/// External or embedded subtitle track associated with a source or session.
class SubtitleTrackInfo extends Equatable {
  const SubtitleTrackInfo({
    required this.id,
    required this.lang,
    required this.label,
    required this.format,
    this.url,
    this.burnInRequired = false,
  });

  final String id;
  final String lang;
  final String label;
  final SubtitleFormat format;
  final Uri? url;
  final bool burnInRequired;

  factory SubtitleTrackInfo.fromJson(Map<String, dynamic> json) {
    final format = SubtitleFormat.values.asNameMap()[json['format']];
    if (format == null) {
      throw FormatException('Unknown subtitle format: ${json['format']}');
    }
    final rawUrl = json['url'] as String?;
    return SubtitleTrackInfo(
      id: json['id'] as String,
      lang: json['lang'] as String,
      label: json['label'] as String,
      format: format,
      url: rawUrl == null ? null : parseAbsoluteUrl(rawUrl, allowHttp: true),
      burnInRequired: (json['burnInRequired'] as bool?) ?? false,
    );
  }

  @override
  List<Object?> get props => [id, lang, label, format, url, burnInRequired];
}

/// Audio track advertised by a [PlaybackSession].
class AudioTrackInfo extends Equatable {
  const AudioTrackInfo({
    required this.id,
    required this.lang,
    required this.label,
    required this.channels,
    required this.codec,
    this.hlsUrl,
  });

  final String id;
  final String lang;
  final String label;
  final int channels;
  final String codec;
  final Uri? hlsUrl;

  factory AudioTrackInfo.fromJson(Map<String, dynamic> json) {
    final rawHlsUrl = json['hlsUrl'] as String?;
    return AudioTrackInfo(
      id: json['id'] as String,
      lang: json['lang'] as String,
      label: json['label'] as String,
      channels: (json['channels'] as num).toInt(),
      codec: json['codec'] as String,
      hlsUrl: rawHlsUrl == null
          ? null
          : parseAbsoluteUrl(rawHlsUrl, allowHttp: true),
    );
  }

  @override
  List<Object?> get props => [id, lang, label, channels, codec, hlsUrl];
}

/// Server-created playback session returning signed progressive/HLS URLs and
/// available tracks.
class PlaybackSession extends Equatable {
  const PlaybackSession({
    required this.id,
    required this.sourceId,
    required this.mode,
    required this.delivery,
    this.directUrl,
    this.hlsUrl,
    this.durationSeconds,
    this.subtitles = const [],
    this.audioTracks = const [],
    required this.expiresAt,
  });

  final String id;
  final String sourceId;
  final PlaybackMode mode;
  final SourceDelivery delivery;
  final Uri? directUrl;
  final Uri? hlsUrl;
  final double? durationSeconds;
  final List<SubtitleTrackInfo> subtitles;
  final List<AudioTrackInfo> audioTracks;
  final DateTime expiresAt;

  /// Best playback URL matching [delivery], falling back to the alternate URL.
  Uri? get primaryUrl => delivery == SourceDelivery.hls
      ? (hlsUrl ?? directUrl)
      : (directUrl ?? hlsUrl);

  /// Total media duration reported by the server, or `null` when unknown.
  Duration? get duration {
    final seconds = durationSeconds;
    if (seconds == null || seconds <= 0 || !seconds.isFinite) return null;
    return Duration(milliseconds: (seconds * 1000).round());
  }

  factory PlaybackSession.fromJson(Map<String, dynamic> json) {
    final mode = PlaybackMode.values.asNameMap()[json['mode']];
    if (mode == null) {
      throw FormatException('Unknown playback mode: ${json['mode']}');
    }
    final delivery = SourceDelivery.values.asNameMap()[json['delivery']];
    if (delivery == null) {
      throw FormatException('Unknown playback delivery: ${json['delivery']}');
    }
    final rawDirectUrl = json['directUrl'] as String?;
    final rawHlsUrl = json['hlsUrl'] as String?;
    return PlaybackSession(
      id: json['id'] as String,
      sourceId: json['sourceId'] as String,
      mode: mode,
      delivery: delivery,
      directUrl: rawDirectUrl == null
          ? null
          : parseAbsoluteUrl(rawDirectUrl, allowHttp: true),
      hlsUrl: rawHlsUrl == null
          ? null
          : parseAbsoluteUrl(rawHlsUrl, allowHttp: true),
      durationSeconds: (json['durationSeconds'] as num?)?.toDouble(),
      subtitles: List.unmodifiable(
        parseJsonList(json['subtitles'], SubtitleTrackInfo.fromJson),
      ),
      audioTracks: List.unmodifiable(
        parseJsonList(json['audioTracks'], AudioTrackInfo.fromJson),
      ),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  @override
  List<Object?> get props => [
    id,
    sourceId,
    mode,
    delivery,
    directUrl,
    hlsUrl,
    durationSeconds,
    subtitles,
    audioTracks,
    expiresAt,
  ];
}
