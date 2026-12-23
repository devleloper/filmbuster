import 'package:flutter/widgets.dart';

import '../../domain/models/tmdb_movie.dart';
import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';

/// Short facts on one line: "2010 · 15 min".
class MetaLine extends StatelessWidget {
  const MetaLine(
    this.facts, {
    super.key,
    this.style = AppTextStyles.meta,
    this.spaces = _spaces,
    this.textAlign,
    this.maxLines = 2,
  });

  /// Year and length of [movie], as far as they are known.
  MetaLine.of(
    TmdbMovie movie,
    AppLocalizations l10n, {
    super.key,
    this.style = AppTextStyles.meta,
    this.spaces = _spaces,
    this.textAlign,
    this.maxLines = 2,
  }) : facts = [
         if (movie.releaseYear case final year?) '$year',
         if (movie.runtime case final minutes?) l10n.metaMinutes(minutes),
       ];

  static const int _spaces = 4;

  final List<String> facts;
  final TextStyle style;

  /// How many spaces set the dot off on either side.
  final int spaces;
  final TextAlign? textAlign;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    if (facts.isEmpty) return const SizedBox.shrink();
    final gap = ' ' * spaces;
    return Text(
      facts.join('$gap·$gap'),
      semanticsLabel: facts.join(', '),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
