import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../domain/models/movie_fact.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../models/player_notice.dart';
import '../utils/player_text.dart';

/// Full cinematic loading centerpiece shown before the first video frame:
/// - Telegram-style rotating elastic arc ring over a frosted dark-glass disc
/// - Real stage-driven progress bar (`0%..100%`) with localized stage label
/// - Cross-fading carousel of spoiler-free movie facts (Kinopoisk / IMDb /
///   Wikipedia / TMDB)
class TelegramMovieLoader extends StatelessWidget {
  const TelegramMovieLoader({
    super.key,
    required this.stage,
    required this.progress,
    this.waiting,
    this.facts = const [],
  });

  final PlayerLoadingStage stage;
  final double progress;
  final PlayerWait? waiting;
  final List<MovieFact> facts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final clamped = progress.clamp(0.0, 1.0);
    final label = l10n.playerLoadingLabel(stage, waiting);
    final reduceMotion = AppMotion.reduced(context);

    return IgnorePointer(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TelegramLoadingRing(
                  progress: clamped,
                  reduceMotion: reduceMotion,
                ),
                const SizedBox(height: AppSpacing.lg),
                _StageProgressBar(
                  label: label,
                  progress: clamped,
                  reduceMotion: reduceMotion,
                ),
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  MovieFactsCarousel(facts: facts, reduceMotion: reduceMotion),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Telegram-inspired circular progress spinner: a soft dark-glass disc with a
/// subtle outer determinate progress track and a smoothly rotating elastic
/// sweep arc with rounded caps.
class TelegramLoadingRing extends StatefulWidget {
  const TelegramLoadingRing({
    super.key,
    required this.progress,
    this.size = 68,
    this.reduceMotion = false,
  });

  final double progress;
  final double size;
  final bool reduceMotion;

  @override
  State<TelegramLoadingRing> createState() => _TelegramLoadingRingState();
}

class _TelegramLoadingRingState extends State<TelegramLoadingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.loaderRing,
  );

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(TelegramLoadingRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion && _controller.isAnimating) {
      _controller.stop();
    } else if (!widget.reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${(widget.progress * 100).round()}%',
      child: SizedBox.square(
        dimension: widget.size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: widget.progress, end: widget.progress),
          duration: widget.reduceMotion ? Duration.zero : AppDurations.artwork,
          curve: Curves.easeOutCubic,
          builder: (context, animatedProgress, _) {
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _TelegramRingPainter(
                    phase: widget.reduceMotion ? 0 : _controller.value,
                    progress: animatedProgress,
                    reduceMotion: widget.reduceMotion,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _TelegramRingPainter extends CustomPainter {
  const _TelegramRingPainter({
    required this.phase,
    required this.progress,
    required this.reduceMotion,
  });

  final double phase;
  final double progress;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final discRadius = size.shortestSide / 2;

    // Soft ambient glow behind the disc.
    final haloPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.accent.withValues(alpha: 0.24),
              AppColors.accent.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: center, radius: discRadius * 1.35),
          );
    canvas.drawCircle(center, discRadius * 1.35, haloPaint);

    // Frosted dark circle inspired by Telegram's media download bubble.
    final discPaint = Paint()
      ..color = AppColors.scrimStrong.withValues(alpha: 0.85);
    canvas.drawCircle(center, discRadius, discPaint);

    // Delicate inner border.
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = AppColors.glassBorder;
    canvas.drawCircle(center, discRadius - 0.5, borderPaint);

    // Outer determinate track.
    final trackRadius = discRadius - 8.0;
    final trackRect = Rect.fromCircle(center: center, radius: trackRadius);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = AppColors.glassBorder;
    canvas.drawCircle(center, trackRadius, trackPaint);

    // Determinate stage fill behind the elastic arc.
    final progressSweep = math.max(0.08, progress) * 2 * math.pi;
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.accent.withValues(alpha: reduceMotion ? 0.95 : 0.34);
    canvas.drawArc(
      trackRect,
      -math.pi / 2,
      progressSweep,
      false,
      progressPaint,
    );

    // Telegram-style rotating elastic sweep arc.
    if (!reduceMotion) {
      final baseRotation = phase * 2 * math.pi;
      final elastic = 0.5 - 0.5 * math.cos(phase * 2 * math.pi);
      final sweep = 0.45 + elastic * 3.1; // ~26° to ~203°
      final extraShift = math.sin(phase * math.pi) * 1.65;
      final startAngle = -math.pi / 2 + baseRotation + extraShift;

      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [
            AppColors.focus.withValues(alpha: 0.2),
            AppColors.accent,
            AppColors.focus,
          ],
          stops: const [0.0, 0.55, 1.0],
          transform: GradientRotation(startAngle),
        ).createShader(trackRect);
      canvas.drawArc(trackRect, startAngle, sweep, false, arcPaint);
    }

    // Subtle center play silhouette hinting at the upcoming film.
    final triSize = size.shortestSide * 0.14;
    final playPath = Path()
      ..moveTo(center.dx - triSize * 0.65, center.dy - triSize)
      ..lineTo(center.dx + triSize * 1.05, center.dy)
      ..lineTo(center.dx - triSize * 0.65, center.dy + triSize)
      ..close();
    final playPaint = Paint()
      ..color = AppColors.textPrimary.withValues(alpha: 0.92)
      ..style = PaintingStyle.fill;
    canvas.drawPath(playPath, playPaint);
  }

  @override
  bool shouldRepaint(_TelegramRingPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.progress != progress ||
      oldDelegate.reduceMotion != reduceMotion;
}

class _StageProgressBar extends StatelessWidget {
  const _StageProgressBar({
    required this.label,
    required this.progress,
    required this.reduceMotion,
  });

  final String label;
  final double progress;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : AppDurations.sheetEnter,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  ),
                  child: Text(
                    label,
                    key: ValueKey(label),
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textPrimary.withValues(alpha: 0.94),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '$pct%',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textPrimary.withValues(alpha: 0.72),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: SizedBox(
              height: 4,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.focus.withValues(alpha: 0.16),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: progress, end: progress),
                  duration: reduceMotion ? Duration.zero : AppDurations.slow,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: value.clamp(0.04, 1.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.pillAll,
                            gradient: LinearGradient(
                              colors: [
                                AppColors.accent.withValues(alpha: 0.85),
                                AppColors.focus.withValues(alpha: 0.96),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.55),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rotates spoiler-free movie facts with a gentle cross-fade every 6 seconds.
class MovieFactsCarousel extends StatefulWidget {
  const MovieFactsCarousel({
    super.key,
    required this.facts,
    this.interval = AppDurations.factInterval,
    this.reduceMotion = false,
  });

  final List<MovieFact> facts;
  final Duration interval;
  final bool reduceMotion;

  @override
  State<MovieFactsCarousel> createState() => _MovieFactsCarouselState();
}

class _MovieFactsCarouselState extends State<MovieFactsCarousel> {
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _scheduleTimer();
  }

  @override
  void didUpdateWidget(MovieFactsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.facts.length != widget.facts.length ||
        oldWidget.interval != widget.interval) {
      if (_index >= widget.facts.length) _index = 0;
      _timer?.cancel();
      _scheduleTimer();
    }
  }

  void _scheduleTimer() {
    if (widget.facts.length <= 1) return;
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted || widget.facts.isEmpty) return;
      setState(() {
        _index = (_index + 1) % widget.facts.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.facts.isEmpty) return const SizedBox.shrink();
    final safeIdx = _index % widget.facts.length;
    final fact = widget.facts[safeIdx];
    final l10n = context.l10n;
    final sourceLabel = l10n.playerFactSourceLabel(fact.source);

    return AnimatedSwitcher(
      duration: widget.reduceMotion ? Duration.zero : AppDurations.factFade,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        if (widget.reduceMotion) return child;
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: Column(
        key: ValueKey('${fact.source}:${fact.text}'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${l10n.playerFactEyebrow.toUpperCase()}  ·  $sourceLabel',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textCaption,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            fact.text,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              color: AppColors.textOnStill,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
