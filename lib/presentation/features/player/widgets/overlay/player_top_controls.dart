import 'package:flutter/material.dart';

import '../../../../../core/utils/device_detector.dart';
import '../../../../../core/utils/responsive.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../theme/app_theme.dart';
import '../../services/player_platform_native.dart'
    if (dart.library.js_interop) '../../services/player_platform_web.dart';
import '../player_commands.dart';
import 'player_button.dart';

/// The back button, the title and the screen mode buttons along the top edge.
class PlayerTopControls extends StatelessWidget {
  const PlayerTopControls({
    super.key,
    required this.title,
    required this.fillsScreen,
    required this.commands,
    this.showPipOverride,
  });

  final String? title;
  final bool fillsScreen;
  final PlayerCommands commands;

  /// Optional test override for feature-detected Picture-in-Picture support.
  final bool? showPipOverride;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = ResponsiveLayout.of(context);
    final isPortrait =
        MediaQuery.orientationOf(context) == Orientation.portrait;
    final showPip = showPipOverride ?? isPictureInPictureSupported();
    final panel = Container(
      height: r.scaled(60),
      decoration: const BoxDecoration(gradient: AppGradients.topScrim),
      padding: EdgeInsets.symmetric(horizontal: r.scaled(AppSpacing.lg)),
      child: Row(
        children: [
          PlayerButton(
            control: PlayerControl.back,
            icon: Icons.arrow_back,
            label: l10n.actionBack,
            onPressed: commands.back,
          ),
          Expanded(
            child: Text(
              title ?? '',
              style: r.scaleText(AppTextStyles.bodyLarge),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (DeviceDetector.supportsVrCinema)
            PlayerButton(
              control: PlayerControl.enterVr,
              icon: Icons.view_in_ar,
              label: l10n.playerVrLabel,
              onPressed: commands.enterVr,
            ),
          if (showPip)
            PlayerButton(
              control: PlayerControl.pip,
              icon: Icons.picture_in_picture_alt_rounded,
              label: l10n.playerPipLabel,
              onPressed: commands.enterPip,
            ),
          PlayerButton(
            control: PlayerControl.fullscreen,
            icon: fillsScreen ? Icons.fullscreen_exit : Icons.fullscreen,
            label: fillsScreen
                ? l10n.playerExitFullscreenLabel
                : l10n.playerFullscreenLabel,
            onPressed: () => commands.setFillsScreen(!fillsScreen),
          ),
        ],
      ),
    );

    return isPortrait ? SafeArea(bottom: false, child: panel) : panel;
  }
}
