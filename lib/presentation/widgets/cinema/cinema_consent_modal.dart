import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/responsive.dart';
import '../../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import '../app_buttons.dart';
import '../app_icon_button.dart';
import '../glass_surface.dart';

/// Asks for consent before the first entry to Cinema: a full page on phones,
/// a dialog on wider windows.
///
/// Returns true only when the viewer presses the confirm button. Staying in
/// Demo, the close button, Back, Escape and a tap outside return false.
Future<bool> showCinemaConsentModal(BuildContext context) async {
  final accepted = await Navigator.of(context, rootNavigator: true).push(
    RawDialogRoute<bool>(
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: AppColors.scrimModal,
      transitionDuration: AppMotion.fade(context, AppDurations.dialogEnter),
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      pageBuilder: (_, _, _) => const _ConsentPanel(),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: AppCurves.enter,
          reverseCurve: AppCurves.exit,
        ),
        child: child,
      ),
    ),
  );
  return accepted ?? false;
}

class _ConsentPanel extends StatelessWidget {
  const _ConsentPanel();

  static const double _dialogWidth = 650;
  static const double _dialogHeight = 768;
  static const double _pageTop = 42;
  static const double _pageBottom = 36;

  @override
  Widget build(BuildContext context) {
    final safeArea = MediaQuery.paddingOf(context);
    if (ResponsiveLayout.of(context).isCompact) {
      return GlassSurface(
        tint: GlassTint.dense,
        borderRadius: BorderRadius.zero,
        border: null,
        child: Padding(
          padding: EdgeInsets.only(
            top: math.max(_pageTop, safeArea.top),
            bottom: math.max(_pageBottom, safeArea.bottom),
          ),
          child: const _ConsentContent(margin: AppSpacing.xl, isPage: true),
        ),
      );
    }
    return SafeArea(
      minimum: const EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: _dialogWidth,
            maxHeight: _dialogHeight,
          ),
          child: const GlassSurface(
            tint: GlassTint.dense,
            child: Padding(
              padding: EdgeInsets.only(top: AppSpacing.xl, bottom: 28),
              child: _ConsentContent(margin: AppSpacing.xxxl, isPage: false),
            ),
          ),
        ),
      ),
    );
  }
}

/// Title, terms and the two answers. The answers stay in view while the terms
/// scroll; where that would leave no room to read, everything scrolls.
class _ConsentContent extends StatelessWidget {
  const _ConsentContent({required this.margin, required this.isPage});

  final double margin;
  final bool isPage;

  /// The height, at normal text size, from which the answers can stay in view.
  static const double _pinnedHeight = 280;

  /// How much larger than normal the terms are. Android enlarges small text
  /// more than large text, so a height cannot be scaled like a font size.
  static double _textGrowth(BuildContext context) {
    final size = AppTextStyles.body.fontSize!;
    return MediaQuery.textScalerOf(context).scale(size) / size;
  }

  @override
  Widget build(BuildContext context) {
    final title = _Title(margin: margin, isPage: isPage);
    final terms = _Terms(margin: margin);
    final answers = _Answers(margin: margin, isPage: isPage);
    final titleGap = SizedBox(height: isPage ? 14 : AppSpacing.xl);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight < _pinnedHeight * _textGrowth(context)) {
          return _KeyScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [title, titleGap, terms, answers],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            titleGap,
            Expanded(child: _KeyScrollView(child: terms)),
            if (!isPage) AppSpacing.vGapXl,
            answers,
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.margin, required this.isPage});

  final double margin;
  final bool isPage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.only(left: margin, right: 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.consentTitle,
                style: isPage
                    ? AppTextStyles.subsection
                    : AppTextStyles.section,
              ),
            ),
          ),
          AppIconButton(
            icon: Icons.close,
            semanticLabel: l10n.actionClose,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

class _Answers extends StatelessWidget {
  const _Answers({required this.margin, required this.isPage});

  final double margin;
  final bool isPage;

  static const double _wideStayWidth = 226;
  static const double _wideConfirmWidth = 278;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final confirm = PrimaryButton(
      onPressed: () => Navigator.of(context).pop(true),
      child: Text(l10n.consentContinue),
    );
    final stay = SecondaryButton(
      autofocus: true,
      onPressed: () => Navigator.of(context).pop(false),
      child: Text(l10n.consentStayInDemo),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 1, child: ColoredBox(color: AppColors.divider)),
        Padding(
          padding: EdgeInsets.fromLTRB(margin, isPage ? 17 : 23, margin, 0),
          child: isPage
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [confirm, stay],
                )
              : OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  overflowSpacing: AppSpacing.md,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: _wideStayWidth,
                      ),
                      child: stay,
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: _wideConfirmWidth,
                      ),
                      child: confirm,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Scrolls with the arrow and page keys, whichever button has the focus.
class _KeyScrollView extends StatefulWidget {
  const _KeyScrollView({required this.child});

  final Widget child;

  @override
  State<_KeyScrollView> createState() => _KeyScrollViewState();
}

class _KeyScrollViewState extends State<_KeyScrollView> {
  static const double _lineStep = 64;
  static const double _pageShare = 0.85;

  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _scroll.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is KeyUpEvent || !_scroll.hasClients) return false;
    final page = _scroll.position.viewportDimension * _pageShare;
    final delta = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -_lineStep,
      LogicalKeyboardKey.arrowDown => _lineStep,
      LogicalKeyboardKey.pageUp => -page,
      LogicalKeyboardKey.pageDown => page,
      _ => null,
    };
    if (delta == null) return false;
    _scroll.animateTo(
      (_scroll.offset + delta).clamp(0, _scroll.position.maxScrollExtent),
      duration: AppMotion.fade(context, AppDurations.fast),
      curve: AppCurves.enter,
    );
    return false;
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _scroll,
    child: SingleChildScrollView(controller: _scroll, child: widget.child),
  );
}

class _Terms extends StatelessWidget {
  const _Terms({required this.margin});

  final double margin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sections = [
      (l10n.consentWhatTitle, l10n.consentWhatBody),
      (l10n.consentYouDecideTitle, l10n.consentYouDecideBody),
      (l10n.consentNoContentTitle, l10n.consentNoContentBody),
      (l10n.consentServerSeesTitle, l10n.consentServerSeesBody),
      (l10n.consentGoingBackTitle, l10n.consentGoingBackBody),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(margin, 0, margin + 10, AppSpacing.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 22,
        children: [
          for (final (title, body) in sections)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: AppTextStyles.action),
                ),
                Text(
                  body,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
