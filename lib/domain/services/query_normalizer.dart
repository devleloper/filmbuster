/// Pure query normalization, keyboard-layout correction (EN <-> RU), and
/// transliteration helpers for resilient film search.
abstract final class QueryNormalizer {
  static final RegExp _multiSpace = RegExp(r'\s+');
  static final RegExp _hasLatin = RegExp(r'[A-Za-z]');
  static final RegExp _hasCyrillic = RegExp(r'[А-Яа-яЁё]');

  static const Map<String, String> _enToRuLayout = {
    'q': 'й',
    'w': 'ц',
    'e': 'у',
    'r': 'к',
    't': 'е',
    'y': 'н',
    'u': 'г',
    'i': 'ш',
    'o': 'щ',
    'p': 'з',
    '[': 'х',
    ']': 'ъ',
    'a': 'ф',
    's': 'ы',
    'd': 'в',
    'f': 'а',
    'g': 'п',
    'h': 'р',
    'j': 'о',
    'k': 'л',
    'l': 'д',
    ';': 'ж',
    "'": 'э',
    'z': 'я',
    'x': 'ч',
    'c': 'с',
    'v': 'м',
    'b': 'и',
    'n': 'т',
    'm': 'ь',
    ',': 'б',
    '.': 'ю',
    '`': 'ё',
  };

  static final Map<String, String> _ruToEnLayout = {
    for (final entry in _enToRuLayout.entries) entry.value: entry.key,
  };

  static const Map<String, String> _ruToEnTranslit = {
    'а': 'a',
    'б': 'b',
    'в': 'v',
    'г': 'g',
    'д': 'd',
    'е': 'e',
    'ё': 'e',
    'ж': 'zh',
    'з': 'z',
    'и': 'i',
    'й': 'y',
    'к': 'k',
    'л': 'l',
    'м': 'm',
    'н': 'n',
    'о': 'o',
    'п': 'p',
    'р': 'r',
    'с': 's',
    'т': 't',
    'у': 'u',
    'ф': 'f',
    'х': 'kh',
    'ц': 'ts',
    'ч': 'ch',
    'ш': 'sh',
    'щ': 'shch',
    'ъ': '',
    'ы': 'y',
    'ь': '',
    'э': 'e',
    'ю': 'yu',
    'я': 'ya',
  };

  static const List<MapEntry<String, String>> _enToRuDigraphs = [
    MapEntry('shch', 'щ'),
    MapEntry('sch', 'щ'),
    MapEntry('zh', 'ж'),
    MapEntry('kh', 'х'),
    MapEntry('ts', 'ц'),
    MapEntry('ch', 'ч'),
    MapEntry('sh', 'ш'),
    MapEntry('yu', 'ю'),
    MapEntry('ya', 'я'),
    MapEntry('yo', 'ё'),
    MapEntry('ye', 'е'),
  ];

  static const Map<String, String> _enToRuSingle = {
    'a': 'а',
    'b': 'б',
    'c': 'к',
    'd': 'д',
    'e': 'е',
    'f': 'ф',
    'g': 'г',
    'h': 'х',
    'i': 'и',
    'j': 'дж',
    'k': 'к',
    'l': 'л',
    'm': 'м',
    'n': 'н',
    'o': 'о',
    'p': 'п',
    'q': 'к',
    'r': 'р',
    's': 'с',
    't': 'т',
    'u': 'у',
    'v': 'в',
    'w': 'в',
    'x': 'кс',
    'y': 'й',
    'z': 'з',
  };

  /// Collapses extra whitespace and trims outer spaces.
  static String normalize(String raw) =>
      raw.trim().replaceAll(_multiSpace, ' ');

  /// Converts text typed on the wrong keyboard layout (QWERTY <-> ЙЦУКЕН).
  /// Returns `null` if the string is empty or mixes both scripts already.
  static String? swapKeyboardLayout(String raw) {
    final text = normalize(raw);
    if (text.isEmpty) return null;
    final hasLat = _hasLatin.hasMatch(text);
    final hasCyr = _hasCyrillic.hasMatch(text);
    if (hasLat == hasCyr) return null;

    final table = hasLat ? _enToRuLayout : _ruToEnLayout;
    final buffer = StringBuffer();
    var changed = false;
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      final lower = ch.toLowerCase();
      final mapped = table[lower];
      if (mapped != null) {
        buffer.write(mapped);
        changed = true;
      } else {
        buffer.write(ch);
      }
    }
    if (!changed) return null;
    final result = normalize(buffer.toString());
    return result.isEmpty || result.toLowerCase() == text.toLowerCase()
        ? null
        : result;
  }

  /// Transliterates Cyrillic text into Latin characters.
  static String transliterateRuToEn(String raw) {
    final text = normalize(raw).toLowerCase();
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_ruToEnTranslit[ch] ?? ch);
    }
    return normalize(buffer.toString());
  }

  /// Transliterates Latin text into Cyrillic characters.
  static String transliterateEnToRu(String raw) {
    final text = normalize(raw).toLowerCase();
    final buffer = StringBuffer();
    var i = 0;
    while (i < text.length) {
      var matched = false;
      for (final pair in _enToRuDigraphs) {
        if (text.startsWith(pair.key, i)) {
          buffer.write(pair.value);
          i += pair.key.length;
          matched = true;
          break;
        }
      }
      if (!matched) {
        final ch = text[i];
        buffer.write(_enToRuSingle[ch] ?? ch);
        i++;
      }
    }
    return normalize(buffer.toString());
  }

  /// Returns ordered, deduplicated fallback queries when the primary query
  /// yields no results (keyboard layout swap first, then transliteration).
  static List<String> fallbackQueries(String raw) {
    final original = normalize(raw);
    if (original.length < 2) return const [];
    final lowerOrig = original.toLowerCase();
    final seen = <String>{lowerOrig};
    final out = <String>[];

    void addCandidate(String? candidate) {
      if (candidate == null) return;
      final norm = normalize(candidate);
      if (norm.length < 2) return;
      if (seen.add(norm.toLowerCase())) {
        out.add(norm);
      }
    }

    addCandidate(swapKeyboardLayout(original));
    if (_hasCyrillic.hasMatch(original) && !_hasLatin.hasMatch(original)) {
      addCandidate(transliterateRuToEn(original));
    } else if (_hasLatin.hasMatch(original) &&
        !_hasCyrillic.hasMatch(original)) {
      addCandidate(transliterateEnToRu(original));
    }
    return out;
  }
}
