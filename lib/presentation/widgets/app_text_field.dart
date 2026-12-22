import 'package:flutter/material.dart'
    show Icons, InputBorder, InputDecoration, TextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';

/// Design-system text input with label above, helper or error message below,
/// optional trailing action, and two-tone keyboard focus ring.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.leading,
    this.trailing,
    this.keyboardType,
    this.textInputAction,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.textCapitalization = TextCapitalization.none,
    this.readOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.obscureText = false,
    this.minLines,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.autofillHints,
    this.semanticLabel,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;

  /// Optional icon before the text.
  final Widget? leading;

  /// Optional action placed at the trailing edge inside the input container.
  final Widget? trailing;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextCapitalization textCapitalization;
  final bool readOnly;
  final bool enabled;
  final bool autofocus;
  final bool obscureText;
  final int? minLines;
  final int? maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final String? semanticLabel;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  static const double _minHeight = 50;
  static const BorderRadius _radius = AppRadius.sheetAll;

  FocusNode? _ownedFocusNode;
  bool _hasFocus = false;
  late FocusHighlightMode _highlightMode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  bool get _showFocusRing =>
      _hasFocus && _highlightMode == FocusHighlightMode.traditional;

  @override
  void initState() {
    super.initState();
    _highlightMode = FocusManager.instance.highlightMode;
    _hasFocus = _focusNode.hasFocus;
    _focusNode.addListener(_onFocusChange);
    FocusManager.instance.addHighlightModeListener(_onHighlightModeChange);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      final oldNode = oldWidget.focusNode ?? _ownedFocusNode;
      oldNode?.removeListener(_onFocusChange);
      if (widget.focusNode != null) {
        _ownedFocusNode?.dispose();
        _ownedFocusNode = null;
      }
      _hasFocus = _focusNode.hasFocus;
      _focusNode.addListener(_onFocusChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    FocusManager.instance.removeHighlightModeListener(_onHighlightModeChange);
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    final focused = _focusNode.hasFocus;
    if (focused != _hasFocus) setState(() => _hasFocus = focused);
  }

  void _onHighlightModeChange(FocusHighlightMode mode) {
    if (mode != _highlightMode) setState(() => _highlightMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final errorText = widget.errorText;
    final helperText = widget.helperText;
    final hasError = errorText != null && errorText.isNotEmpty;
    final hasHelper = !hasError && helperText != null && helperText.isNotEmpty;

    final borderColor = hasError
        ? AppColors.error
        : _hasFocus
        ? AppColors.focus
        : AppColors.border;
    final borderWidth = hasError || _hasFocus ? 1.5 : 1.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null && label.isNotEmpty) ...[
          ExcludeSemantics(child: Text(label, style: AppTextStyles.label)),
          AppSpacing.vGapXs,
        ],
        CustomPaint(
          foregroundPainter: _showFocusRing
              ? const _FieldFocusRingPainter(_radius)
              : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: _minHeight),
            decoration: BoxDecoration(
              color: AppColors.field,
              borderRadius: _radius,
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: Row(
              crossAxisAlignment: (widget.maxLines ?? 1) == 1
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                if (widget.leading case final leading?)
                  Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: ExcludeSemantics(child: leading),
                  ),
                Expanded(
                  child: Semantics(
                    label: widget.semanticLabel ?? label,
                    readOnly: widget.readOnly,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      autocorrect: widget.autocorrect,
                      enableSuggestions: widget.enableSuggestions,
                      textCapitalization: widget.textCapitalization,
                      readOnly: widget.readOnly,
                      enabled: widget.enabled,
                      autofocus: widget.autofocus,
                      obscureText: widget.obscureText,
                      minLines: widget.minLines,
                      maxLines: widget.maxLines,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      inputFormatters: widget.inputFormatters,
                      autofillHints: widget.autofillHints,
                      style: AppTextStyles.action.copyWith(
                        color: widget.readOnly || !widget.enabled
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: widget.hintText,
                        hintStyle: AppTextStyles.action.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.trailing case final trailing?)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xxs),
                    child: trailing,
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          AppSpacing.vGapXs,
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: AppSizes.iconSm,
                  color: AppColors.error,
                ),
                Expanded(
                  child: Text(
                    errorText,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (hasHelper) ...[
          AppSpacing.vGapXs,
          Text(helperText, style: AppTextStyles.caption),
        ],
      ],
    );
  }
}

class _FieldFocusRingPainter extends CustomPainter {
  const _FieldFocusRingPainter(this.borderRadius);

  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) =>
      paintFocusRing(canvas, borderRadius.toRRect(Offset.zero & size));

  @override
  bool shouldRepaint(_FieldFocusRingPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}
