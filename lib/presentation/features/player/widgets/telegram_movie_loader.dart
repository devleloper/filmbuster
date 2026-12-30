import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

import '../../../../domain/models/movie_fact.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../models/player_notice.dart';
import '../utils/player_text.dart';

/// Spacious cinematic loading screen shown strictly before playback starts:
/// - Animated Telegram sticker (Lottie JSON restored from repo history)
/// - Slim stage-driven progress bar (`0%..100%`) with localized stage label
/// - Airy, concise spoiler-free movie facts with smooth cross-fades
///
/// Adapts cleanly to portrait phones (generous iOS safe-area breathing room),
/// short landscape phones (two-column horizontal layout), and tablets/desktops.
class TelegramMovieLoader extends StatelessWidget {
  const TelegramMovieLoader({
    super.key,
    required this.stage,
    required this.progress,
    this.animationAsset = defaultAnimationAsset,
    this.waiting,
    this.facts = const [],
  });

  static const String defaultAnimationAsset = 'assets/animations/cat.json';

  final PlayerLoadingStage stage;
  final double progress;
  final String animationAsset;
  final PlayerWait? waiting;
  final List<MovieFact> facts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final clamped = progress.clamp(0.0, 1.0);
    final label = l10n.playerLoadingLabel(stage, waiting);
    final reduceMotion = AppMotion.reduced(context);

    return IgnorePointer(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isShortLandscape = constraints.maxHeight < 460;
            final isPortraitPhone =
                !isShortLandscape && constraints.maxWidth < 600;

            if (isShortLandscape) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.xxxl,
                  AppSpacing.xxl,
                  AppSpacing.lg,
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      TelegramStickerAnimation(
                        asset: animationAsset,
                        size: 112,
                        reduceMotion: reduceMotion,
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _StageProgressBar(
                                label: label,
                                progress: clamped,
                                reduceMotion: reduceMotion,
                                barHeight: 3.5,
                              ),
                              if (facts.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.lg),
                                MovieFactsCarousel(
                                  facts: facts,
                                  reduceMotion: reduceMotion,
                                  textAlign: TextAlign.start,
                                  maxLines: 2,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final stickerSize = isPortraitPhone ? 148.0 : 184.0;
            final barMaxWidth = isPortraitPhone ? 236.0 : 280.0;
            final factMaxWidth = isPortraitPhone ? 300.0 : 420.0;
            final topPadding = isPortraitPhone ? 72.0 : 84.0;
            final bottomPadding = isPortraitPhone ? 32.0 : 40.0;
            final stickerToBarGap = isPortraitPhone ? 28.0 : 32.0;
            final barToFactGap = isPortraitPhone ? 36.0 : 40.0;

            return SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                topPadding,
                AppSpacing.xxl,
                bottomPadding,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - topPadding - bottomPadding)
                          .clamp(0.0, double.infinity),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TelegramStickerAnimation(
                        asset: animationAsset,
                        size: stickerSize,
                        reduceMotion: reduceMotion,
                      ),
                      SizedBox(height: stickerToBarGap),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: barMaxWidth),
                        child: _StageProgressBar(
                          label: label,
                          progress: clamped,
                          reduceMotion: reduceMotion,
                          barHeight: isPortraitPhone ? 3.5 : 4.0,
                        ),
                      ),
                      if (facts.isNotEmpty) ...[
                        SizedBox(height: barToFactGap),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: factMaxWidth),
                          child: MovieFactsCarousel(
                            facts: facts,
                            reduceMotion: reduceMotion,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Renders one of the animated Telegram Lottie stickers over a soft ambient
/// radial glow, degrading gracefully if an asset cannot decode in tests.
class TelegramStickerAnimation extends StatelessWidget {
  const TelegramStickerAnimation({
    super.key,
    required this.asset,
    required this.size,
    this.reduceMotion = false,
  });

  final String asset;
  final double size;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accent.withValues(alpha: 0.16),
                    AppColors.transparent,
                  ],
                ),
              ),
            ),
          ),
          ExcludeSemantics(
            child: Lottie.asset(
              asset,
              width: size,
              height: size,
              fit: BoxFit.contain,
              repeat: true,
              animate: !reduceMotion,
              backgroundLoading: true,
              errorBuilder: (_, _, _) => SizedBox.square(
                dimension: size * 0.42,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.glassClear,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageProgressBar extends StatelessWidget {
  const _StageProgressBar({
    required this.label,
    required this.progress,
    required this.reduceMotion,
    required this.barHeight,
  });

  final String label;
  final double progress;
  final bool reduceMotion;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return Column(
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
                    color: AppColors.textPrimary.withValues(alpha: 0.9),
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
                color: AppColors.textCaption,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: SizedBox(
            height: barHeight,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.focus.withValues(alpha: 0.14),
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
                              AppColors.focus.withValues(alpha: 0.95),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accent.withValues(alpha: 0.45),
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
    );
  }
}

/// Rotates concise spoiler-free movie facts with a gentle cross-fade.
class MovieFactsCarousel extends StatefulWidget {
  const MovieFactsCarousel({
    super.key,
    required this.facts,
    this.interval = AppDurations.factInterval,
    this.reduceMotion = false,
    this.textAlign = TextAlign.center,
    this.maxLines = 3,
  });

  final List<MovieFact> facts;
  final Duration interval;
  final bool reduceMotion;
  final TextAlign textAlign;
  final int maxLines;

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
    final sourceLabel = context.l10n.playerFactSourceLabel(fact.source);
    final align = widget.textAlign == TextAlign.start
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center;

    return AnimatedSwitcher(
      duration: widget.reduceMotion ? Duration.zero : AppDurations.factFade,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        if (widget.reduceMotion) return child;
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.06),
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
        crossAxisAlignment: align,
        children: [
          Text(
            fact.text,
            textAlign: widget.textAlign,
            maxLines: widget.maxLines,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              color: AppColors.textOnStill.withValues(alpha: 0.9),
              height: 1.55,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            sourceLabel,
            textAlign: widget.textAlign,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textCount,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
