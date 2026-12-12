import 'package:flutter/material.dart' show Scrollbar;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/utils/responsive.dart';
import '../../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import '../app_buttons.dart';
import '../glass_sheet.dart';

export '../../../core/mode/app_mode_controller.dart' show kCinemaConsentVersion;

/// Shows the first-entry Cinema mode consent modal.
///
/// Returns `true` only when the user explicitly activates the primary confirm
/// action; "Stay in Demo", Back, Escape, barrier tap, and sheet drag all
/// return `false`.
Future<bool> showCinemaConsentModal(
  BuildContext context, {
  Locale? locale,
}) async {
  final accepted = await showGlassModal<bool>(
    context: context,
    builder: (modalContext) => CinemaConsentModal(
      locale: locale,
      onStayInDemo: () => Navigator.of(modalContext).pop(false),
      onContinue: () => Navigator.of(modalContext).pop(true),
    ),
  );
  return accepted ?? false;
}

/// Content of the Cinema first-entry consent modal with scrollable sections
/// and a pinned responsive action footer.
class CinemaConsentModal extends StatefulWidget {
  const CinemaConsentModal({
    super.key,
    this.locale,
    required this.onStayInDemo,
    required this.onContinue,
  });

  final Locale? locale;
  final VoidCallback onStayInDemo;
  final VoidCallback onContinue;

  @override
  State<CinemaConsentModal> createState() => _CinemaConsentModalState();
}

class _CinemaConsentModalState extends State<CinemaConsentModal> {
  final _scrollController = ScrollController();
  final _scrollFocusNode = FocusNode();

  static const double _lineScrollStep = 64;

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollFocusNode.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final target = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final duration = AppMotion.of(context, AppDurations.fast);
    if (duration == Duration.zero) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: duration,
        curve: AppCurves.standard,
      );
    }
  }

  void _scrollPage(int direction) {
    if (!_scrollController.hasClients) return;
    final page = _scrollController.position.viewportDimension * 0.85;
    _scrollBy(direction * (page > 0 ? page : _lineScrollStep * 4));
  }

  AppLocalizations _resolveLocalizations(BuildContext context) {
    final override = widget.locale;
    if (override != null) {
      return override.languageCode == 'ru'
          ? lookupAppLocalizations(const Locale('ru'))
          : lookupAppLocalizations(const Locale('en'));
    }
    return context.l10n;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _resolveLocalizations(context);
    final sections = <(String, String)>[
      (l10n.consentWhatTitle, l10n.consentWhatBody),
      (l10n.consentYouDecideTitle, l10n.consentYouDecideBody),
      (l10n.consentNoContentTitle, l10n.consentNoContentBody),
      (l10n.consentServerSeesTitle, l10n.consentServerSeesBody),
      (l10n.consentGoingBackTitle, l10n.consentGoingBackBody),
    ];

    return GlassSheet(
      title: l10n.consentTitle,
      footer: _ConsentActions(
        stayLabel: l10n.consentStayInDemo,
        continueLabel: l10n.consentContinue,
        onStayInDemo: widget.onStayInDemo,
        onContinue: widget.onContinue,
      ),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
              _scrollBy(-_lineScrollStep),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
              _scrollBy(_lineScrollStep),
          const SingleActivator(LogicalKeyboardKey.pageUp): () =>
              _scrollPage(-1),
          const SingleActivator(LogicalKeyboardKey.pageDown): () =>
              _scrollPage(1),
        },
        child: Focus(
          focusNode: _scrollFocusNode,
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxxl,
                AppSpacing.xs,
                AppSpacing.xxxl,
                AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ResponsiveLayout.maxTextWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.lg,
                  children: [
                    for (final (heading, body) in sections)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.xs,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              heading,
                              style: AppTextStyles.titleMedium,
                            ),
                          ),
                          Text(body, style: AppTextStyles.bodyMedium),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsentActions extends StatelessWidget {
  const _ConsentActions({
    required this.stayLabel,
    required this.continueLabel,
    required this.onStayInDemo,
    required this.onContinue,
  });

  final String stayLabel;
  final String continueLabel;
  final VoidCallback onStayInDemo;
  final VoidCallback onContinue;

  // Horizontal padding plus border allowances for SecondaryButton + PrimaryButton.
  static const double _chromeAllowance =
      2 * AppSpacing.xl + 2 * AppSpacing.xxl + AppSpacing.md + AppSpacing.sm;

  double _singleLineWidth(BuildContext context, String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: AppTextStyles.labelMedium),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final neededRowWidth =
        _singleLineWidth(context, stayLabel) +
        _singleLineWidth(context, continueLabel) +
        _chromeAllowance;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = neededRowWidth > constraints.maxWidth;

        final stayButton = SecondaryButton(
          onPressed: onStayInDemo,
          autofocus: true,
          child: Text(stayLabel, textAlign: TextAlign.center),
        );
        final continueButton = PrimaryButton(
          onPressed: onContinue,
          child: Text(continueLabel, textAlign: TextAlign.center),
        );

        if (stack) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [continueButton, stayButton],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: AppSpacing.md,
          children: [stayButton, continueButton],
        );
      },
    );
  }
}
