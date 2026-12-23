import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../l10n/l10n.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/page_indicator.dart';

/// The dots of the featured films and the pause button.
class ShowcaseControls extends StatelessWidget {
  const ShowcaseControls({
    super.key,
    required this.count,
    required this.current,
    required this.paused,
    required this.canPause,
    required this.onSelected,
    required this.onTogglePause,
  });

  final int count;
  final int current;
  final bool paused;
  final bool canPause;
  final ValueChanged<int> onSelected;
  final VoidCallback onTogglePause;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: PageIndicator(
              count: count,
              currentIndex: current,
              onSelected: onSelected,
            ),
          ),
        ),
        if (canPause)
          AppIconButton(
            icon: paused ? Icons.play_arrow : Icons.pause,
            semanticLabel: paused
                ? context.l10n.carouselResume
                : context.l10n.carouselPause,
            onPressed: onTogglePause,
          ),
      ],
    );
  }
}
