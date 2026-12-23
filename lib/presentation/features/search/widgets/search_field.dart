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
    this.onChanged,
    this.onCancel,
    this.onVoicePressed,
    this.onKeyboardToggle,
    this.isVirtualKeyboardOpen = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String>? onChanged;
  final FocusNode focusNode;

  /// Puts the on-screen keyboard away; null while there is none.
  final VoidCallback? onCancel;

  /// Launches voice search; null hides the microphone action.
  final VoidCallback? onVoicePressed;

  /// Toggles the remote on-screen keyboard; null hides the keyboard icon.
  final VoidCallback? onKeyboardToggle;
  final bool isVirtualKeyboardOpen;

  static const double _buttonWidth = 120;

  void _clear() {
    controller.clear();
    onSubmit('');
    focusNode.requestFocus();
  }

  /// Right on a remote goes on from the end of the query to the buttons beside
  /// the field. The field itself would keep the key, and a remote has no Tab.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent || !focusNode.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    if (onKeyboardToggle != null &&
        (event.logicalKey == LogicalKeyboardKey.select ||
            event.logicalKey == LogicalKeyboardKey.gameButtonA)) {
      onKeyboardToggle!();
      return KeyEventResult.handled;
    }
    final isRight = event.logicalKey == LogicalKeyboardKey.arrowRight;
    final cursor = controller.selection;
    final isAtEnd =
        !cursor.isValid ||
        cursor.isCollapsed && cursor.end == controller.text.length;
    if (!isRight || !isAtEnd) {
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
          builder: (context, value, _) {
            final trailingButtons = <Widget>[
              if (value.text.isNotEmpty)
                AppIconButton(
                  icon: Icons.close,
                  semanticLabel: l10n.searchClear,
                  onPressed: _clear,
                ),
              if (!isRemote && onVoicePressed != null)
                AppIconButton(
                  icon: Icons.mic_none_rounded,
                  semanticLabel: l10n.searchVoiceLabel,
                  onPressed: onVoicePressed,
                ),
            ];
            return AppTextField(
              controller: controller,
              focusNode: focusNode,
              semanticLabel: l10n.searchTitle,
              hintText: l10n.searchHint,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              onSubmitted: onSubmit,
              leading: const Icon(
                Icons.search,
                size: AppSizes.iconMd,
                color: AppColors.textSecondary,
              ),
              trailing: trailingButtons.isEmpty
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: trailingButtons,
                    ),
            );
          },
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
        if (isRemote && onKeyboardToggle != null)
          AppIconButton(
            icon: isVirtualKeyboardOpen
                ? Icons.keyboard_hide_rounded
                : Icons.keyboard_alt_outlined,
            semanticLabel: l10n.searchKeyboardLabel,
            onPressed: onKeyboardToggle,
          ),
        if (isRemote && onVoicePressed != null)
          AppIconButton(
            icon: Icons.mic_none_rounded,
            semanticLabel: l10n.searchVoiceLabel,
            onPressed: onVoicePressed,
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
