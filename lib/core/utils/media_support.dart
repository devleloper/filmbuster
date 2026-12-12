/// [codecs] is an RFC 6381 list such as `avc1.640028, mp4a.40.2`; `null`
/// means unknown codecs, which are accepted for MP4, WebM, and HLS.
///
/// Server-managed streams ([isServerStream]) are always browser-playable
/// because the server negotiates Direct Play, remux, or HLS transcoding.
bool isBrowserPlayable(
  String mimeType,
  String? codecs, {
  bool isServerStream = false,
}) {
  if (isServerStream) return true;
  final normalized = mimeType.trim().toLowerCase();
  if (normalized == 'application/vnd.apple.mpegurl' ||
      normalized == 'application/x-mpegurl') {
    return true;
  }
  final isPlayableCodec = switch (normalized) {
    'video/mp4' => _isMp4Codec,
    'video/webm' => _isWebmCodec,
    _ => null,
  };
  if (isPlayableCodec == null) return false;
  if (codecs == null) return true;
  final codecList = codecs
      .split(',')
      .map((codec) => codec.trim().toLowerCase())
      .where((codec) => codec.isNotEmpty)
      .toList();
  return codecList.isNotEmpty && codecList.every(isPlayableCodec);
}

bool _isMp4Codec(String codec) =>
    codec.startsWith('avc1.') || codec.startsWith('mp4a.') || codec == 'opus';

bool _isWebmCodec(String codec) =>
    const {'vp8', 'vp9', 'opus', 'vorbis'}.contains(codec) ||
    codec.startsWith('av01.');
