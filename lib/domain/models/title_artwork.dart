import 'package:equatable/equatable.dart';

/// Official stylized transparent graphic title logo (Clear Logo) for a film.
class TitleArtwork extends Equatable {
  const TitleArtwork({
    required this.url,
    required this.aspectRatio,
    this.proxyUrl,
    this.language,
    this.width,
    this.height,
    this.format = 'png',
  });

  final String url;
  final String? proxyUrl;
  final String? language;
  final double aspectRatio;
  final int? width;
  final int? height;
  final String format;

  factory TitleArtwork.fromJson(Map<String, dynamic> json) {
    final rawRatio = (json['aspectRatio'] as num?)?.toDouble();
    final w = (json['width'] as num?)?.toInt();
    final h = (json['height'] as num?)?.toInt();
    final computed = (rawRatio != null && rawRatio > 0)
        ? rawRatio
        : (w != null && h != null && h > 0 ? w / h : 2.5);
    return TitleArtwork(
      url: json['url'] as String,
      proxyUrl: json['proxyUrl'] as String?,
      language: json['language'] as String?,
      aspectRatio: computed.clamp(0.4, 14.0),
      width: w,
      height: h,
      format: (json['format'] as String?) ?? 'png',
    );
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    if (proxyUrl != null) 'proxyUrl': proxyUrl,
    if (language != null) 'language': language,
    'aspectRatio': aspectRatio,
    if (width != null) 'width': width,
    if (height != null) 'height': height,
    'format': format,
  };

  @override
  List<Object?> get props => [
    url,
    proxyUrl,
    language,
    aspectRatio,
    width,
    height,
    format,
  ];
}
