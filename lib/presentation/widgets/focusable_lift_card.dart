import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';

/// Tappable card that lifts under the pointer or focus and shows the focus
/// ring under keyboard or D-pad focus. Screen readers announce it as a button labelled by its text.
class FocusableLiftCard extends StatelessWidget {
  const FocusableLiftCard({
    super.key,
    required this.child,
    required this.onTap,
    this.focusNode,
    this.semanticLabel,
    this.borderRadius = AppRadius.cardAll,
  });

  final Widget child;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  /// Replaces the text of [child] for screen readers.
  final String? semanticLabel;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return AppFocusable(
      onPressed: onTap,
      focusNode: focusNode,
      semanticLabel: semanticLabel,
      borderRadius: borderRadius,
      highlightedScale: AppFocus.liftScale,
      child: child,
    );
  }
}
