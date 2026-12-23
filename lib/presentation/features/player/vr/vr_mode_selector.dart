import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/glass_surface.dart';
import 'camera_background.dart';
import 'camera_permission_warning.dart';
import 'services/vr_camera.dart';
import 'spatial_dimming_control.dart';
import 'vr_mode_card.dart';
import 'vr_mode_selection.dart';

/// Opens the redesigned Filmbuster VR entry modal and returns the chosen
/// environment, or `null` when dismissed. The spatial preview opens [camera]
/// and leaves it open for the caller to close.
Future<VrModeSelection?> showVrModeSelector(
  BuildContext context,
  VrCamera camera,
) {
  final wide = MediaQuery.sizeOf(context).width >= 600;
  if (wide) {
    return showDialog<VrModeSelection>(
      context: context,
      barrierColor: AppColors.scrimModal,
      builder: (context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Material(
              color: AppColors.transparent,
              child: _VrModeSelectorSheet(camera, isDialog: true),
            ),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<VrModeSelection>(
    context: context,
    backgroundColor: AppColors.transparent,
    barrierColor: AppColors.scrimModal,
    isScrollControlled: true,
    builder: (context) => _VrModeSelectorSheet(camera, isDialog: false),
  );
}

class _VrModeSelectorSheet extends StatefulWidget {
  const _VrModeSelectorSheet(this.camera, {required this.isDialog});

  final VrCamera camera;
  final bool isDialog;

  @override
  State<_VrModeSelectorSheet> createState() => _VrModeSelectorSheetState();
}

class _VrModeSelectorSheetState extends State<_VrModeSelectorSheet> {
  VrMode _mode = VrMode.blackScreen;
  double _dimming = VrModeSelection.defaultDimming;

  void _select(VrMode mode) => setState(() => _mode = mode);

  void _dismiss() => Navigator.of(context).pop();

  void _confirm() => Navigator.of(
    context,
  ).pop(VrModeSelection(mode: _mode, spatialDimming: _dimming));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spatial = _mode == VrMode.spatial;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _dismiss,
        const SingleActivator(LogicalKeyboardKey.goBack): _dismiss,
      },
      child: GlassSurface(
        tint: GlassTint.dense,
        borderRadius: widget.isDialog ? AppRadius.sheetAll : AppRadius.sheetTop,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          widget.isDialog ? AppSpacing.xxl : AppSpacing.lg,
          AppSpacing.xxl,
          widget.isDialog ? AppSpacing.xxl : 0,
        ),
        child: SafeArea(
          top: false,
          bottom: !widget.isDialog,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.isDialog) ...[
                  const Center(child: _DragHandle()),
                  AppSpacing.vGapLg,
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.accentTint,
                        borderRadius: AppRadius.controlAll,
                        border: Border.all(color: AppColors.accentBorder),
                      ),
                      child: const Icon(
                        Icons.view_in_ar_rounded,
                        size: 20,
                        color: AppColors.accent,
                      ),
                    ),
                    AppSpacing.hGapMd,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.vrTitle, style: AppTextStyles.subsection),
                          const SizedBox(height: 2),
                          Text(
                            l10n.vrChooseEnvironment,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      semanticLabel: l10n.actionClose,
                      onPressed: _dismiss,
                    ),
                  ],
                ),
                AppSpacing.vGapXl,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: VrModeCard(
                        title: l10n.vrBlackScreen,
                        subtitle: l10n.vrBlackScreenHint,
                        icon: Icons.dark_mode_rounded,
                        isSelected: !spatial,
                        onTap: () => _select(VrMode.blackScreen),
                        preview: const _DarkTheaterPreview(),
                      ),
                    ),
                    AppSpacing.hGapMd,
                    Expanded(
                      child: VrModeCard(
                        title: l10n.vrSpatial,
                        subtitle: l10n.vrSpatialHint,
                        icon: Icons.camera_rounded,
                        isSelected: spatial,
                        onTap: () => _select(VrMode.spatial),
                        preview: Stack(
                          fit: StackFit.expand,
                          children: [
                            CameraPreviewThumbnail(camera: widget.camera),
                            ColoredBox(
                              color: AppColors.black.withValues(
                                alpha: _dimming,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (spatial) const CameraPermissionWarning(),
                AnimatedSize(
                  duration: AppMotion.of(context, AppDurations.medium),
                  curve: Curves.easeOutCubic,
                  child: spatial
                      ? SpatialDimmingControl(
                          dimming: _dimming,
                          maxDimming: VrModeSelection.maxDimming,
                          onChanged: (value) =>
                              setState(() => _dimming = value),
                        )
                      : const SizedBox.shrink(),
                ),
                AppSpacing.vGapLg,
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.optionFill,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.touch_app_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      AppSpacing.hGapSm,
                      Expanded(
                        child: Text(
                          l10n.vrGestureHint,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.vGapXl,
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    icon: Icons.headset_rounded,
                    onPressed: _confirm,
                    child: Text(l10n.vrEnter),
                  ),
                ),
                if (!widget.isDialog) AppSpacing.vGapLg,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkTheaterPreview extends StatelessWidget {
  const _DarkTheaterPreview();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.black,
        gradient: RadialGradient(
          center: Alignment(0, -0.15),
          radius: 0.9,
          colors: [AppColors.accentGlow, AppColors.black],
        ),
      ),
      child: Center(
        child: Container(
          width: 68,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: AppRadius.smAll,
            border: Border.all(color: AppColors.borderStrong),
          ),
          child: const Icon(
            Icons.play_arrow_rounded,
            color: AppColors.accent,
            size: 18,
          ),
        ),
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.borderStrong,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
