import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../../core/utils/responsive.dart';
import '../../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import '../glass_sheet.dart';
import '../text_link.dart';
import 'app_loading_indicator.dart';

/// Connectivity state represented by a [ReconnectBanner].
enum ReconnectBannerMode { reconnecting, offline }

/// Inline status bar shown above screen content after [revealDelay] of
/// continuous disconnection, pushing content down rather than overlaying it.
class ReconnectBanner extends StatefulWidget {
  const ReconnectBanner({
    super.key,
    required this.visible,
    this.mode = ReconnectBannerMode.reconnecting,
    this.message,
    this.actionLabel,
    this.onAction,
    this.revealDelay = AppDurations.statusDelay,
    this.onlineAnnouncement,
  });

  /// Whether connectivity is currently lost.
  final bool visible;
  final ReconnectBannerMode mode;

  /// Overrides the default status copy for [mode].
  final String? message;

  /// Optional trailing action link, such as "Server settings".
  final String? actionLabel;
  final VoidCallback? onAction;

  /// How long [visible] must stay true before the banner reveals itself.
  final Duration revealDelay;

  /// Polite announcement read when a shown banner disappears.
  final String? onlineAnnouncement;

  @override
  State<ReconnectBanner> createState() => _ReconnectBannerState();
}

class _ReconnectBannerState extends State<ReconnectBanner> {
  Timer? _revealTimer;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    if (widget.visible) {
      _scheduleReveal();
    }
  }

  @override
  void didUpdateWidget(ReconnectBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;

    if (widget.visible) {
      _scheduleReveal();
    } else {
      _cancelTimer();
      if (_shown) {
        setState(() => _shown = false);
        _announceBackOnline();
      }
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  void _scheduleReveal() {
    _cancelTimer();
    if (widget.revealDelay <= Duration.zero) {
      _shown = true;
      return;
    }
    _revealTimer = Timer(widget.revealDelay, () {
      if (!mounted || !widget.visible) return;
      setState(() => _shown = true);
    });
  }

  void _cancelTimer() {
    _revealTimer?.cancel();
    _revealTimer = null;
  }

  void _announceBackOnline() {
    final message = widget.onlineAnnouncement ?? context.l10n.bannerBackOnline;
    if (message.isEmpty) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  String get _effectiveMessage =>
      widget.message ??
      switch (widget.mode) {
        ReconnectBannerMode.reconnecting => context.l10n.bannerReconnecting,
        ReconnectBannerMode.offline => context.l10n.bannerOffline,
      };

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    final duration = AppMotion.of(context, AppDurations.fast);
    final horizontalMargin = ResponsiveLayout.of(context).horizontalPadding;
    final actionLabel = widget.actionLabel;
    final onAction = widget.onAction;

    final content = _shown
        ? Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: GlassSheetSurface(
                borderRadius: AppRadius.mdAll,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  spacing: AppSpacing.md,
                  children: [
                    switch (widget.mode) {
                      ReconnectBannerMode.reconnecting =>
                        const AppLoadingIndicator.small(),
                      ReconnectBannerMode.offline => const Icon(
                        Icons.cloud_off_rounded,
                        size: AppSizes.iconSm,
                        color: AppColors.textSecondary,
                      ),
                    },
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.xs,
                        children: [
                          Text(
                            _effectiveMessage,
                            style: AppTextStyles.bodyMedium,
                          ),
                          if (actionLabel != null && onAction != null)
                            TextLink(
                              label: actionLabel,
                              onTap: onAction,
                              icon: Icons.chevron_right_rounded,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        : const SizedBox.shrink();

    if (reduced) return content;

    return AnimatedSize(
      duration: duration,
      curve: _shown ? AppCurves.standard : AppCurves.exit,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        duration: duration,
        curve: _shown ? AppCurves.standard : AppCurves.exit,
        opacity: _shown ? 1 : 0,
        child: content,
      ),
    );
  }
}
