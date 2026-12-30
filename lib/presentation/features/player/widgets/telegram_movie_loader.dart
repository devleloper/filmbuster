import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

import '../../../../domain/models/movie_fact.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../models/player_notice.dart';
import '../utils/player_text.dart';

/// Spacious cinematic loading screen shown strictly before playback starts:
/// - Animated Telegram sticker (Lottie JSON restored from repo history)
/// - FilmBuster-native smooth glass & brand-yellow progress bar (`0%..100%`)
/// - Device-aware spoiler-free movie facts: concise facts only on phones (no
///   truncation), and the complete fact list on tablets, desktop, and web.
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

  /// Maximum rune length for facts displayed on portrait phones.
  static const int portraitPhoneMaxFactRunes = 112;

  /// Maximum rune length for facts displayed on short landscape phones.
  static const int shortLandscapeMaxFactRunes = 92;

  final PlayerLoadingStage stage;
  final double progress;
  final String animationAsset;
  final PlayerWait? waiting;
  final List<MovieFact> facts;

  /// Selects spoiler-free facts suited for the viewport so phones never clip
  /// long sentences while tablets, desktop, and web display every fact.
  static List<MovieFact> selectFactsForViewport(
    List<MovieFact> facts, {
    required bool isCompactPhone,
    required bool isShortLandscape,
  }) {
    if (facts.isEmpty) return const [];
    if (!isCompactPhone && !isShortLandscape) {
      return facts;
    }
    final maxRunes = isShortLandscape
        ? shortLandscapeMaxFactRunes
        : portraitPhoneMaxFactRunes;
    final shortFacts = [
      for (final fact in facts)
        if (fact.text.runes.length <= maxRunes) fact,
    ];
    if (shortFacts.isNotEmpty) {
      return shortFacts;
    }
    final byLength = [...facts]
      ..sort((a, b) => a.text.runes.length.compareTo(b.text.runes.length));
    return [
      for (final fact in byLength.take(3))
        MovieFact(
          text: _trimFactCleanly(fact.text, maxRunes),
          source: fact.source,
        ),
    ];
  }

  static String _trimFactCleanly(String raw, int maxRunes) {
    final runes = raw.runes.toList();
    if (runes.length <= maxRunes) return raw;
    final cut = String.fromCharCodes(runes.take(maxRunes)).trimRight();
    for (final sep in const ['. ', '! ', '? ']) {
      final idx = cut.lastIndexOf(sep);
      if (idx >= (maxRunes * 0.45).round()) {
        return cut.substring(0, idx + 1).trimRight();
      }
    }
    final lastSpace = cut.lastIndexOf(' ');
    if (lastSpace >= (maxRunes * 0.55).round()) {
      final trimmed = cut
          .substring(0, lastSpace)
          .replaceFirst(RegExp(r'[,;:\-–—]+$'), '')
          .trimRight();
      return '$trimmed…';
    }
    return '$cut…';
  }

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
            final visibleFacts = selectFactsForViewport(
              facts,
              isCompactPhone: isPortraitPhone,
              isShortLandscape: isShortLandscape,
            );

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
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SmoothStageProgressBar(
                                label: label,
                                progress: clamped,
                                reduceMotion: reduceMotion,
                                barHeight: 6,
                              ),
                              if (visibleFacts.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.lg),
                                MovieFactsCarousel(
                                  facts: visibleFacts,
                                  reduceMotion: reduceMotion,
                                  textAlign: TextAlign.start,
                                  maxLines: 3,
                                  minHeight: 56,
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
            final barMaxWidth = isPortraitPhone ? 260.0 : 320.0;
            final factMaxWidth = isPortraitPhone ? 310.0 : 540.0;
            final factMaxLines = isPortraitPhone ? 4 : 5;
            final factMinHeight = isPortraitPhone ? 76.0 : 84.0;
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
                        child: _SmoothStageProgressBar(
                          label: label,
                          progress: clamped,
                          reduceMotion: reduceMotion,
                          barHeight: isPortraitPhone ? 6 : 7,
                        ),
                      ),
                      if (visibleFacts.isNotEmpty) ...[
                        SizedBox(height: barToFactGap),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: factMaxWidth),
                          child: MovieFactsCarousel(
                            facts: visibleFacts,
                            reduceMotion: reduceMotion,
                            textAlign: TextAlign.center,
                            maxLines: factMaxLines,
                            minHeight: factMinHeight,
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

/// FilmBuster-native recessed glass & brand-yellow progress bar driven by real
/// pipeline progress with frame-rate-independent smoothing, bounded asymptotic
/// creep while waiting on network/FFmpeg/buffering, and a subtle light sheen.
class _SmoothStageProgressBar extends StatefulWidget {
  const _SmoothStageProgressBar({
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
  State<_SmoothStageProgressBar> createState() =>
      _SmoothStageProgressBarState();
}

class _SmoothStageProgressBarState extends State<_SmoothStageProgressBar>
    with TickerProviderStateMixin {
  Ticker? _ticker;
  AnimationController? _sheen;
  Duration? _lastTick;
  late double _displayed;
  double _creep = 0;
  double _lastPainted = -1;

  @override
  void initState() {
    super.initState();
    _displayed = widget.progress.clamp(0.0, 1.0);
    _lastPainted = _displayed;
    if (!widget.reduceMotion) {
      _startAnimations();
    }
  }

  @override
  void didUpdateWidget(_SmoothStageProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextProgress = widget.progress.clamp(0.0, 1.0);
    final prevProgress = oldWidget.progress.clamp(0.0, 1.0);
    if (nextProgress + 0.05 < prevProgress) {
      // Full retry or fallback to a fresh source resets displayed progress.
      _displayed = nextProgress;
      _creep = 0;
    } else if (nextProgress > prevProgress) {
      // Real milestone arrived: absorb accumulated creep smoothly.
      _creep = 0;
    }

    if (widget.reduceMotion && !oldWidget.reduceMotion) {
      _stopAnimations();
      _displayed = nextProgress;
      _creep = 0;
      _lastPainted = _displayed;
    } else if (!widget.reduceMotion && oldWidget.reduceMotion) {
      _startAnimations();
    }
  }

  void _startAnimations() {
    _sheen ??= AnimationController(
      vsync: this,
      duration: AppDurations.loaderSheen,
    )..repeat();
    _lastTick = null;
    _ticker ??= createTicker(_onTick)..start();
  }

  void _stopAnimations() {
    _ticker?.dispose();
    _ticker = null;
    _sheen?.dispose();
    _sheen = null;
    _lastTick = null;
  }

  void _onTick(Duration elapsed) {
    final prev = _lastTick;
    _lastTick = elapsed;
    if (prev == null) return;
    final dt = ((elapsed - prev).inMicroseconds / 1e6).clamp(0.0, 0.05);
    if (dt <= 0) return;

    final rawTarget = widget.progress.clamp(0.0, 1.0);
    double effectiveTarget;
    if (rawTarget >= 0.995) {
      _creep = 0;
      effectiveTarget = 1.0;
    } else if (rawTarget < 0.96) {
      final ceiling = math.min(0.07, 0.96 - rawTarget);
      if (ceiling > 0) {
        final headroom = (ceiling - _creep).clamp(0.0, ceiling);
        _creep += headroom * (1 - math.exp(-dt * 0.22));
      }
      effectiveTarget = math.min(0.96, rawTarget + _creep);
    } else {
      effectiveTarget = rawTarget;
    }

    final rate = effectiveTarget >= 0.995 ? 11.0 : 5.5;
    final next =
        _displayed +
        (effectiveTarget - _displayed) * (1 - math.exp(-dt * rate));
    _displayed = math.max(_displayed, next).clamp(0.0, 1.0);

    if ((_displayed - _lastPainted).abs() >= 0.0005 && mounted) {
      _lastPainted = _displayed;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _stopAnimations();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.reduceMotion
        ? widget.progress.clamp(0.0, 1.0)
        : _displayed;
    final pct = (value * 100).round();
    final sheen = _sheen;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: widget.reduceMotion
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
                  widget.label,
                  key: ValueKey(widget.label),
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.textPrimary.withValues(alpha: 0.92),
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
                color: AppColors.accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.glassClear,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: AppColors.glassBorder, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(1),
            child: ClipRRect(
              borderRadius: AppRadius.pillAll,
              child: SizedBox(
                height: widget.barHeight,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.timeline.withValues(alpha: 0.22),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: value.clamp(0.04, 1.0),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          borderRadius: AppRadius.pillAll,
                          color: AppColors.accent,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accentGlow,
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (sheen != null && value < 0.995)
                              AnimatedBuilder(
                                animation: sheen,
                                builder: (context, _) {
                                  final t = sheen.value * 2.4 - 1.2;
                                  return DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment(t - 0.55, 0),
                                        end: Alignment(t + 0.55, 0),
                                        colors: [
                                          AppColors.transparent,
                                          AppColors.focus.withValues(
                                            alpha: 0.42,
                                          ),
                                          AppColors.transparent,
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: SizedBox(
                                width: widget.barHeight * 2.2,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: AppRadius.pillAll,
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColors.transparent,
                                        AppColors.accentHover,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Rotates spoiler-free movie facts with a gentle cross-fade inside a stable
/// vertical slot so rotating lines never shift the sticker or progress bar.
class MovieFactsCarousel extends StatefulWidget {
  const MovieFactsCarousel({
    super.key,
    required this.facts,
    this.interval = AppDurations.factInterval,
    this.reduceMotion = false,
    this.textAlign = TextAlign.center,
    this.maxLines = 4,
    this.minHeight = 72,
  });

  final List<MovieFact> facts;
  final Duration interval;
  final bool reduceMotion;
  final TextAlign textAlign;
  final int maxLines;
  final double minHeight;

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
    final slotAlignment = widget.textAlign == TextAlign.start
        ? Alignment.topLeft
        : Alignment.topCenter;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      child: Align(
        alignment: slotAlignment,
        heightFactor: 1,
        child: AnimatedSwitcher(
          duration: widget.reduceMotion ? Duration.zero : AppDurations.factFade,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: slotAlignment,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          transitionBuilder: (child, animation) {
            if (widget.reduceMotion) return child;
            final slide = Tween<Offset>(
              begin: const Offset(0, 0.05),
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
                  height: 1.5,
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
        ),
      ),
    );
  }
}
