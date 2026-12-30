import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/mode/app_mode_controller.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/cinema/cinema_consent_modal.dart';
import '../../../widgets/navigation/dock_fade.dart';
import '../../../widgets/selectable_row.dart';

/// Application settings: language, showcase autoplay, reduced motion, Cinema
/// server controls, and About entry.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    this.settingsController,
    this.modeController,
  });

  final AppSettingsController? settingsController;
  final AppModeController? modeController;

  @override
  Widget build(BuildContext context) {
    final settings =
        settingsController ??
        (getIt.isRegistered<AppSettingsController>()
            ? getIt<AppSettingsController>()
            : null);
    final mode =
        modeController ??
        (getIt.isRegistered<AppModeController>()
            ? getIt<AppModeController>()
            : null);

    final listenables = <Listenable>[?settings, ?mode];
    if (listenables.isEmpty) {
      return const _SettingsView(settings: null, modeController: null);
    }

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) =>
          _SettingsView(settings: settings, modeController: mode),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView({required this.settings, required this.modeController});

  final AppSettingsController? settings;
  final AppModeController? modeController;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final l10n = context.l10n;
    final topPadding = math.max(
      MediaQuery.paddingOf(context).top + AppSpacing.sm,
      layout.isCompact ? 48.0 : 52.0,
    );
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xxxl;

    final selectedLocale = settings?.localeCode;
    final autoplayShowcase = settings?.autoplayShowcase ?? true;
    final reduceMotion = settings?.reduceMotion ?? false;
    final mode = modeController;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: ScreenLight(
              child: SingleChildScrollView(
                padding:
                    layout.pageMargins +
                    EdgeInsets.only(top: topPadding, bottom: bottomPadding),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ResponsiveLayout.maxTextWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xl,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.settingsTitle,
                          style: layout.isCompact
                              ? AppTextStyles.screen
                              : AppTextStyles.screenLarge,
                        ),
                      ),
                      _SettingsCard(
                        icon: Icons.language,
                        title: l10n.settingsLanguageTitle,
                        description: l10n.settingsLanguageDescription,
                        children: [
                          SelectableRow(
                            title: l10n.settingsLanguageSystem,
                            isSelected: selectedLocale == null,
                            onTap: settings == null
                                ? null
                                : () => settings!.setLocaleCode(null),
                          ),
                          SelectableRow(
                            title: l10n.settingsLanguageEn,
                            isSelected: selectedLocale == 'en',
                            onTap: settings == null
                                ? null
                                : () => settings!.setLocaleCode('en'),
                          ),
                          SelectableRow(
                            title: l10n.settingsLanguageRu,
                            isSelected: selectedLocale == 'ru',
                            onTap: settings == null
                                ? null
                                : () => settings!.setLocaleCode('ru'),
                          ),
                        ],
                      ),
                      _SettingsCard(
                        icon: Icons.tune,
                        title: l10n.settingsPlaybackTitle,
                        children: [
                          _ToggleRow(
                            title: l10n.settingsAutoplayShowcase,
                            value: autoplayShowcase,
                            onChanged: settings == null
                                ? null
                                : (value) =>
                                      settings!.setAutoplayShowcase(value),
                          ),
                          _ToggleRow(
                            title: l10n.settingsReducedMotion,
                            value: reduceMotion,
                            onChanged: settings == null
                                ? null
                                : (value) => settings!.setReduceMotion(value),
                          ),
                        ],
                      ),
                      if (mode != null)
                        _SettingsCard(
                          icon: Icons.dns_outlined,
                          title: l10n.settingsServerTitle,
                          description: mode.serverAddress != null
                              ? '${mode.serverAddress} · ${mode.isServerConnected ? l10n.aboutServerConnected : l10n.aboutServerNotConnected}'
                              : l10n.aboutServerNoAddress,
                          children: [
                            Wrap(
                              spacing: AppSpacing.md,
                              runSpacing: AppSpacing.sm,
                              children: [
                                if (mode.mode == AppMode.cinema)
                                  SecondaryButton(
                                    onPressed: () =>
                                        mode.switchMode(AppMode.demo),
                                    child: Text(l10n.connectBackToDemo),
                                  )
                                else if (!mode.isCinemaBlockedOnWeb)
                                  SecondaryButton(
                                    onPressed: () async {
                                      if (!mode.hasCurrentConsent) {
                                        final accepted =
                                            await showCinemaConsentModal(
                                              context,
                                            );
                                        if (!accepted || !context.mounted) {
                                          return;
                                        }
                                        await mode.acceptConsent();
                                      }
                                      await mode.switchMode(AppMode.cinema);
                                      if (context.mounted) {
                                        context.go(AppRoutes.home);
                                      }
                                    },
                                    child: Text(l10n.connectAction),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      _AboutTile(onTap: () => context.push(AppRoutes.about)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (layout.isCompact)
            const Positioned(left: 0, right: 0, bottom: 0, child: DockFade()),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.children,
    this.description,
  });

  final IconData icon;
  final String title;
  final String? description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardLargeAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              Icon(icon, size: AppSizes.iconMd, color: AppColors.accent),
              Expanded(child: Text(title, style: AppTextStyles.subsection)),
            ],
          ),
          if (description != null)
            Text(
              description!,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return AppFocusable(
      onPressed: onChanged == null ? null : () => onChanged!(!value),
      checked: value,
      semanticLabel: title,
      borderRadius: AppRadius.controlAll,
      builder: (context, state, child) => Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: state.hovered || state.pressed
              ? AppColors.selectedFill
              : AppColors.optionFill,
          borderRadius: AppRadius.controlAll,
        ),
        child: child,
      ),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Expanded(child: Text(title, style: AppTextStyles.action)),
          ExcludeSemantics(
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.onAccent,
              activeTrackColor: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutTile extends StatelessWidget {
  const _AboutTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFocusable(
      onPressed: onTap,
      semanticLabel: l10n.aboutTitle,
      borderRadius: AppRadius.cardLargeAll,
      builder: (context, state, child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: state.hovered || state.pressed
              ? AppColors.selectedFill
              : AppColors.surface,
          borderRadius: AppRadius.cardLargeAll,
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          const Icon(
            Icons.info_outline,
            size: AppSizes.iconMd,
            color: AppColors.accent,
          ),
          Expanded(
            child: Text(l10n.aboutTitle, style: AppTextStyles.subsection),
          ),
          const Icon(
            Icons.chevron_right,
            size: AppSizes.iconMd,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
