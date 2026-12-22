import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/utils/responsive.dart';
import '../../domain/models/tmdb_movie.dart';
import '../theme/app_theme.dart';
import 'film_card.dart';
import 'film_row.dart';

/// Films in a scroll view: the first as a card, the others as rows in as many
/// columns as fit.
class FilmList extends StatelessWidget {
  const FilmList({
    super.key,
    required this.movies,
    required this.onOpen,
    this.firstFocusNode,
    this.isDense = false,
  });

  final List<TmdbMovie> movies;
  final ValueChanged<TmdbMovie> onOpen;
  final FocusNode? firstFocusNode;

  /// Shows the first film as a row too, where height is short.
  final bool isDense;

  static const double _minColumnWidth = 480;

  @override
  Widget build(BuildContext context) {
    if (movies.isEmpty) return const SliverToBoxAdapter();
    final layout = ResponsiveLayout.of(context);
    final gap = layout.isCompact ? AppSpacing.lg : AppSpacing.xl;
    final available =
        layout.size.width - layout.leadingMargin - layout.trailingMargin;
    final width = math.min(FilmCard.maxWidth, available);
    final columns = math.max(1, (width + gap) ~/ (_minColumnWidth + gap));
    final rows = movies.skip(1).toList();

    return SliverPadding(
      padding: layout.pageMargins + EdgeInsets.only(right: available - width),
      sliver: SliverList.separated(
        itemCount: 1 + (rows.length / columns).ceil(),
        separatorBuilder: (_, _) => SizedBox(height: gap),
        itemBuilder: (_, index) => index == 0
            ? _first()
            : _RowLine(
                movies: rows.skip((index - 1) * columns).take(columns).toList(),
                columns: columns,
                gap: gap,
                onOpen: onOpen,
              ),
      ),
    );
  }

  Widget _first() {
    final movie = movies.first;
    void open() => onOpen(movie);
    return isDense
        ? FilmRow(movie: movie, focusNode: firstFocusNode, onTap: open)
        : FilmCard(movie: movie, focusNode: firstFocusNode, onTap: open);
  }
}

/// Rows side by side; a line that is not full keeps the width of its columns.
class _RowLine extends StatelessWidget {
  const _RowLine({
    required this.movies,
    required this.columns,
    required this.gap,
    required this.onOpen,
  });

  final List<TmdbMovie> movies;
  final int columns;
  final double gap;
  final ValueChanged<TmdbMovie> onOpen;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: gap,
    children: [
      for (final movie in movies)
        Expanded(
          child: FilmRow(movie: movie, onTap: () => onOpen(movie)),
        ),
      for (var i = movies.length; i < columns; i++) const Spacer(),
    ],
  );
}
