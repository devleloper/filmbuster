import 'package:flutter/material.dart' show Icons, kMinInteractiveDimension;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/utils/device_detector.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/app_text_field.dart';

/// Text field that searches when the keyboard submits it. Wide windows add a
/// button for the same.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.onSubmit,
    required this.focusNode,
    this.onCancel,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;
  final FocusNode focusNode;

  /// Puts the on-screen keyboard away; null while there is none.
  final VoidCallback? onCancel;

  static const double _buttonWidth = 120;

  void _clear() {
    controller.clear();
    onSubmit('');
    focusNode.requestFocus();
  }

  /// Right on a remote goes on from the end of the query to the buttons beside
  /// the field. The field itself would keep the key, and a remote has no Tab.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    final isRight =
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.arrowRight;
    final cursor = controller.selection;
    final isAtEnd =
        !cursor.isValid ||
        cursor.isCollapsed && cursor.end == controller.text.length;
    if (!isRight || !isAtEnd || !focusNode.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    return focusNode.focusInDirection(TraversalDirection.right)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isRemote =
        DeviceDetector.inputKindOf(context) == InputKind.directional;
    final field = ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ResponsiveLayout.maxResultsWidth,
      ),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: isRemote ? _onKey : null,
        child: ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) => AppTextField(
            controller: controller,
            focusNode: focusNode,
            semanticLabel: l10n.searchTitle,
            hintText: l10n.searchHint,
            textInputAction: TextInputAction.search,
            onSubmitted: onSubmit,
            leading: const Icon(
              Icons.search,
              size: AppSizes.iconMd,
              color: AppColors.textSecondary,
            ),
            trailing: value.text.isEmpty
                ? null
                : AppIconButton(
                    icon: Icons.close,
                    semanticLabel: l10n.searchClear,
                    onPressed: _clear,
                  ),
          ),
        ),
      ),
    );

    if (ResponsiveLayout.of(context).isCompact) {
      return Row(
        spacing: AppSpacing.lg,
        children: [
          Expanded(child: field),
          if (onCancel case final onCancel?) _CancelButton(onPressed: onCancel),
        ],
      );
    }
    return Row(
      spacing: 14,
      children: [
        Flexible(child: field),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _buttonWidth),
          child: PrimaryButton(
            onPressed: () => onSubmit(controller.text),
            child: Text(l10n.searchSubmit),
          ),
        ),
      ],
    );
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppFocusable(
    onPressed: onPressed,
    borderRadius: AppRadius.smAll,
    child: Container(
      constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
      alignment: Alignment.center,
      child: Text(
        context.l10n.actionCancel,
        style: AppTextStyles.label.copyWith(color: AppColors.accent),
      ),
    ),
  );
}
