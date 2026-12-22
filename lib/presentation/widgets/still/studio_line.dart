import 'package:flutter/widgets.dart';

import '../../theme/app_theme.dart';

/// Who made a film, above its title.
class StudioLine extends StatelessWidget {
  const StudioLine({super.key, required this.studio, this.showLeader = true});

  final String studio;

  /// Draws a short rule before the name.
  final bool showLeader;

  /// The line with its distance to the title.
  static const double height = 22;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (showLeader)
        Container(
          margin: const EdgeInsets.only(top: 7, right: 13),
          width: 30,
          height: 2,
          color: AppColors.accent,
        ),
      Flexible(
        child: Text(
          studio.toUpperCase().replaceAll(' ', '  '),
          semanticsLabel: studio,
          style: AppTextStyles.eyebrow,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}
