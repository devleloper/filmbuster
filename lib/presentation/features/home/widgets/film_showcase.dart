import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart' show Icons, Theme;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/page_indicator.dart';
import '../../../widgets/still/film_still.dart';
import '../../../widgets/still/still_picture.dart';
import 'next_film_card.dart';
import 'showcase_controls.dart';
import 'showcase_metrics.dart';
import 'showcase_texts.dart';

/// Featured films that change on their own, each with its still across the top
/// of the page. The picture, the title and the button open the film.
///
/// Films stop changing while the viewer drags, while another screen covers
/// this one, after the pause button, with reduced motion and with a screen
/// reader.
class FilmShowcase extends StatefulWidget {
  const FilmShowcase({
    super.key,
    required this.movies,
    required this.header,
    required this.onMovieTap,
    this.autoplay = true,
    this.overscroll,
  }) : assert(movies.length > 0);

  final List<TmdbMovie> movies;

  /// Lies on the still, above the film.
  final Widget header;
  final ValueChanged<TmdbMovie> onMovieTap;
  final bool autoplay;

  /// Live pull-down overscroll distance so the hero backdrop stays pinned to
  /// the top edge of the viewport without detaching during bounce.
  final ValueListenable<double>? overscroll;

  @override
  State<FilmShowcase> createState() => _FilmShowcaseState();
}

class _FilmShowcaseState extends State<FilmShowcase>
    with SingleTickerProviderStateMixin {
  /// A flick faster than this many pixels per second changes the film.
  static const double _flickVelocity = 300;

  /// How far a title travels while it fades, in window widths.
  static const double _textTravel = 0.3;

  /// Share of a desktop window that the texts on the still take.
  static const double _textShare = 0.432;

  /// Right margin of the arrows on wide windows.
  static const double _arrowsMargin = 70;

  /// Runs through the films without end; the film is the rounded position
  /// modulo the number of films.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
  );
  Timer? _autoplay;
  int _target = 0;
  bool _paused = false;
  bool _dragging = false;
  bool _canAdvance = false;

  int get _count => widget.movies.length;

  int _filmAt(int place) => place % _count;

  TmdbMovie get _film => widget.movies[_filmAt(_target)];

  void _open() => widget.onMovieTap(_film);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateCanAdvance();
  }

  @override
  void didUpdateWidget(FilmShowcase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoplay != oldWidget.autoplay) {
      _updateCanAdvance();
    }
    if (widget.movies == oldWidget.movies) return;
    final shown = oldWidget.movies[_target % oldWidget.movies.length];
    final index = widget.movies.indexWhere((movie) => movie.id == shown.id);
    _target = math.max(index, 0);
    _position.value = _target.toDouble();
    _updateCanAdvance();
  }

  void _updateCanAdvance() {
    _canAdvance =
        widget.autoplay &&
        _count > 1 &&
        !AppMotion.reduced(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    _scheduleAdvance();
  }

  @override
  void dispose() {
    _autoplay?.cancel();
    _position.dispose();
    super.dispose();
  }

  void _scheduleAdvance() {
    _autoplay?.cancel();
    _autoplay = null;
    final covered = !TickerMode.valuesOf(context).enabled;
    if (!_canAdvance || _paused || _dragging || covered) return;
    _autoplay = Timer(AppDurations.showcaseInterval, () => _moveBy(1));
  }

  void _moveBy(int places) => _moveTo(_target + places);

  void _moveTo(int place) {
    if (place != _target) {
      setState(() => _target = place);
    }
    if (AppMotion.reduced(context)) {
      _position.value = place.toDouble();
    } else {
      _position.animateTo(
        place.toDouble(),
        duration: AppDurations.artwork,
        curve: AppCurves.enter,
      );
    }
    _scheduleAdvance();
  }

  /// Goes to a film by the shorter way round.
  void _showFilm(int film) {
    var distance = (film - _filmAt(_target)) % _count;
    if (distance > _count / 2) distance -= _count;
    _moveBy(distance);
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    _scheduleAdvance();
  }

  void _startDrag(DragStartDetails _) {
    _dragging = true;
    _position.stop();
    _scheduleAdvance();
  }

  void _drag(DragUpdateDetails details) {
    _position.value -= details.primaryDelta! / context.size!.width;
  }

  void _endDrag(double velocity) {
    _dragging = false;
    final position = _position.value;
    final place = velocity.abs() < _flickVelocity
        ? position.round()
        : velocity < 0
        ? position.ceil()
        : position.floor();
    _moveTo(place);
  }

  void _cancelDrag() {
    if (_dragging) _endDrag(0);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || _count < 2) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowRight:
        _moveBy(1);
      // From the first film the key leaves the showcase, so a remote can
      // still reach the navigation on the left.
      case LogicalKeyboardKey.arrowLeft when _filmAt(_target) != 0:
        _moveBy(-1);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final metrics = ShowcaseMetrics.of(layout);
    final stillSize = Size(layout.size.width, metrics.stillHeight);
    final canDrag = _count > 1;
    final still = RepaintBoundary(
      child: FilmStill(
        size: stillSize,
        picture: AnimatedBuilder(
          animation: _position,
          builder: (context, _) => _pictures(stillSize),
        ),
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _open,
      onHorizontalDragStart: canDrag ? _startDrag : null,
      onHorizontalDragUpdate: canDrag ? _drag : null,
      onHorizontalDragEnd: canDrag
          ? (details) => _endDrag(details.primaryVelocity!)
          : null,
      onHorizontalDragCancel: canDrag ? _cancelDrag : null,
      child: Stack(
        // The still reaches a little under the first shelf and pins above y=0
        // during pull-down overscroll via a GPU-composited Transform.
        clipBehavior: Clip.none,
        children: [
          if (widget.overscroll case final overscroll?)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: metrics.stillHeight,
              child: ValueListenableBuilder<double>(
                valueListenable: overscroll,
                child: still,
                builder: (context, pull, child) {
                  if (pull <= 0) return child!;
                  final scaleY =
                      (metrics.stillHeight + pull) / metrics.stillHeight;
                  return Transform.translate(
                    offset: Offset(0, -pull),
                    child: Transform.scale(
                      scaleY: scaleY,
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  );
                },
              ),
            )
          else
            Positioned(top: 0, child: still),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: metrics.height,
              minWidth: double.infinity,
            ),
            child: layout.isCompact
                ? _phoneContent(layout)
                : _wideContent(layout, metrics),
          ),
        ],
      ),
    );
  }

  /// The still of the film at the current position, with the next one fading
  /// in over it. The next one is there from the start, so that it has loaded
  /// by the time it shows. On glass the still below would shine through, so it
  /// fades out meanwhile.
  Widget _pictures(Size size) {
    final position = _position.value;
    final under = position.floor();
    final progress = position - under;
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: Theme.of(context).isOnGlass ? 1 - progress : 1,
          child: _picture(under, size),
        ),
        if (_count > 1)
          Opacity(opacity: progress, child: _picture(under + 1, size)),
      ],
    );
  }

  Widget _picture(int place, Size size) {
    final layout = ResponsiveLayout.of(context);
    return StillPicture(
      key: ValueKey(_filmAt(place)),
      path: widget.movies[_filmAt(place)].backdropPath,
      size: size,
      textEnd: layout.stillMargin + ShowcaseTexts.wideDescriptionWidth(layout),
      textShare: _textShare,
    );
  }

  Widget _phoneContent(ResponsiveLayout layout) => Column(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      widget.header,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
              left: layout.stillMargin,
              right: layout.trailingMargin,
            ),
            child: _texts(layout.size.width),
          ),
          const SizedBox(height: AppSpacing.xl),
          Padding(
            padding: EdgeInsets.only(
              left: layout.stillMargin,
              right: layout.trailingMargin,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: AppSpacing.md,
              children: [
                Flexible(child: _openButton(minWidth: 156)),
                if (_count > 1)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.sm,
                    children: [_arrow(towards: -1), _arrow(towards: 1)],
                  ),
              ],
            ),
          ),
          if (_count > 1) ...[
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: EdgeInsets.only(
                left: math.max(0, layout.stillMargin - PageIndicator.leading),
                right: layout.trailingMargin,
              ),
              child: _controls,
            ),
          ],
        ],
      ),
    ],
  );

  Widget _wideContent(ResponsiveLayout layout, ShowcaseMetrics metrics) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: metrics.titleTop),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: metrics.isLow ? 0 : AppSpacing.lg,
                ),
                child: widget.header,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                left: layout.stillMargin,
                right: layout.trailingMargin,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _texts(layout.size.width),
                  SizedBox(
                    height: metrics.isLow ? AppSpacing.md : AppSpacing.xxl,
                  ),
                  _openButton(minWidth: 182),
                ],
              ),
            ),
          ],
        ),
        if (_count > 1) _wideControls(layout, metrics),
      ],
    );
  }

  Widget _wideControls(ResponsiveLayout layout, ShowcaseMetrics metrics) =>
      Padding(
        padding: EdgeInsets.only(
          left: layout.stillMargin - PageIndicator.leading,
          right: _arrowsMargin,
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  top: metrics.isLow ? 0 : AppSpacing.lg,
                ),
                child: _controls,
              ),
            ),
            if (!metrics.isLow) ...[
              ExcludeFocus(
                child: NextFilmCard(
                  movie: widget.movies[_filmAt(_target + 1)],
                  onTap: () => _moveBy(1),
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
            ],
            _arrow(towards: -1),
            const SizedBox(width: 14),
            _arrow(towards: 1),
          ],
        ),
      );

  /// Texts of the neighbouring films pass each other while the film changes.
  /// Screen readers meet the film that is coming in only.
  Widget _texts(double windowWidth) => AnimatedBuilder(
    animation: _position,
    builder: (context, _) {
      final position = _position.value;
      final places = {_target, position.floor(), position.ceil()};
      return Stack(
        children: [
          for (final place in places)
            if (place == _target)
              _passing(place, place - position, windowWidth)
            else
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: ExcludeSemantics(
                  child: _passing(place, place - position, windowWidth),
                ),
              ),
        ],
      );
    },
  );

  Widget _passing(int place, double offset, double windowWidth) => Opacity(
    opacity: (1 - offset.abs() * 2).clamp(0, 1),
    child: Transform.translate(
      offset: Offset(offset * windowWidth * _textTravel, 0),
      child: ShowcaseTexts(movie: widget.movies[_filmAt(place)]),
    ),
  );

  Widget _openButton({required double minWidth}) => ConstrainedBox(
    constraints: BoxConstraints(minWidth: minWidth),
    child: Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: PrimaryButton(
        onPressed: _open,
        semanticLabel: context.l10n.carouselOpenFilm(_film.title),
        child: Text(context.l10n.homeFilmDetails),
      ),
    ),
  );

  // The arrow keys do the same on the button.
  Widget _arrow({required int towards}) => ExcludeFocus(
    child: AppIconButton.glass(
      icon: towards < 0 ? Icons.chevron_left : Icons.chevron_right,
      iconSize: 30,
      semanticLabel: towards < 0
          ? context.l10n.carouselPrevious
          : context.l10n.carouselNext,
      onPressed: () => _moveBy(towards),
    ),
  );

  Widget get _controls => ShowcaseControls(
    count: _count,
    current: _filmAt(_target),
    paused: _paused,
    canPause: _canAdvance,
    onSelected: _showFilm,
    onTogglePause: _togglePause,
  );
}
