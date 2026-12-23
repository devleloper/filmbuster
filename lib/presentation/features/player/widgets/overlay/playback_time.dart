import 'package:flutter/widgets.dart';

import '../../../../../l10n/l10n.dart';
import '../../../../theme/app_theme.dart';

/// How far playback is and how long the film runs; a screen reader hears both
/// as one label.
class PlaybackTime extends StatelessWidget {
  const PlaybackTime({
    super.key,
    required this.position,
    required this.duration,
  }) : _toEdges = false;

  /// The position on the left and the length on the right of the line.
  const PlaybackTime.toEdges({
    super.key,
    required this.position,
    required this.duration,
  }) : _toEdges = true;

  final String position;
  final String duration;
  final bool _toEdges;

  static const _enSpace = '\u2002';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.playerElapsed(position, duration),
      excludeSemantics: true,
      child: _toEdges
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Flexible(child: _line(position)),
                Flexible(child: _line(duration, color: AppColors.textCaption)),
              ],
            )
          : _line('$position$_enSpace /$_enSpace $duration'),
    );
  }

  /// Very large text shrinks to the room there is: a time cut short would be
  /// wrong.
  static Widget _line(String text, {Color? color}) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      style: AppTextStyles.time.copyWith(color: color),
      maxLines: 1,
      softWrap: false,
    ),
  );
}
