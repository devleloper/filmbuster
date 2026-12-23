import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/glass_surface.dart';

/// Extensible keyboard layout definition for Filmbuster's remote on-screen
/// keyboard. Adding a new language only requires adding a [VirtualKeyLayout].
class VirtualKeyLayout {
  const VirtualKeyLayout({
    required this.id,
    required this.label,
    required this.rows,
  });

  final String id;
  final String label;
  final List<List<String>> rows;

  static const VirtualKeyLayout russian = VirtualKeyLayout(
    id: 'ru',
    label: 'RU',
    rows: [
      ['й', 'ц', 'у', 'к', 'е', 'н', 'г', 'ш', 'щ', 'з', 'х'],
      ['ф', 'ы', 'в', 'а', 'п', 'р', 'о', 'л', 'д', 'ж', 'э'],
      ['я', 'ч', 'с', 'м', 'и', 'т', 'ь', 'б', 'ю', 'ё', 'ъ'],
    ],
  );

  static const VirtualKeyLayout english = VirtualKeyLayout(
    id: 'en',
    label: 'EN',
    rows: [
      ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
      ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l', '-'],
      ['z', 'x', 'c', 'v', 'b', 'n', 'm', ':', "'", '.'],
    ],
  );

  static const VirtualKeyLayout symbols = VirtualKeyLayout(
    id: '123',
    label: '123',
    rows: [
      ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
      ['-', '/', ':', ';', '(', ')', '&', '"', '.', ','],
      ['?', '!', '+', '#', '@', '_', "'", '«', '»', '№'],
    ],
  );

  static const List<VirtualKeyLayout> languages = [russian, english];
}

/// Filmbuster-styled on-screen keyboard designed for TV remotes and D-pad
/// navigation without interfering with physical keyboards or touch input.
class FilmbusterVirtualKeyboard extends StatefulWidget {
  const FilmbusterVirtualKeyboard({
    super.key,
    required this.controller,
    required this.onQueryChanged,
    required this.onSubmit,
    this.onVoicePressed,
    this.onDismiss,
    this.initialLanguageCode = 'ru',
  });

  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onSubmit;
  final VoidCallback? onVoicePressed;
  final VoidCallback? onDismiss;
  final String initialLanguageCode;

  @override
  State<FilmbusterVirtualKeyboard> createState() =>
      _FilmbusterVirtualKeyboardState();
}

class _FilmbusterVirtualKeyboardState extends State<FilmbusterVirtualKeyboard> {
  late int _langIndex;
  bool _symbolsActive = false;
  Timer? _backspaceRepeat;

  @override
  void initState() {
    super.initState();
    _langIndex = widget.initialLanguageCode.toLowerCase().startsWith('ru')
        ? 0
        : 1;
  }

  @override
  void dispose() {
    _stopBackspaceRepeat();
    super.dispose();
  }

  VirtualKeyLayout get _activeLayout => _symbolsActive
      ? VirtualKeyLayout.symbols
      : VirtualKeyLayout.languages[_langIndex];

  VirtualKeyLayout get _nextLanguage =>
      VirtualKeyLayout.languages[(_langIndex + 1) %
          VirtualKeyLayout.languages.length];

  void _insert(String text) {
    final value = widget.controller.value;
    final sel = value.selection;
    final start = sel.isValid ? sel.start : value.text.length;
    final end = sel.isValid ? sel.end : value.text.length;
    final updated = value.text.replaceRange(start, end, text);
    final caret = start + text.length;
    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: caret),
    );
    widget.onQueryChanged(updated);
  }

  void _backspace() {
    final value = widget.controller.value;
    if (value.text.isEmpty) return;
    final sel = value.selection;
    final start = sel.isValid ? sel.start : value.text.length;
    final end = sel.isValid ? sel.end : value.text.length;
    final String updated;
    final int caret;
    if (start != end) {
      updated = value.text.replaceRange(start, end, '');
      caret = start;
    } else if (start > 0) {
      updated = value.text.replaceRange(start - 1, start, '');
      caret = start - 1;
    } else {
      return;
    }
    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: caret),
    );
    widget.onQueryChanged(updated);
  }

  void _startBackspaceRepeat() {
    _stopBackspaceRepeat();
    _backspace();
    _backspaceRepeat = Timer.periodic(
      AppDurations.instant,
      (_) => _backspace(),
    );
  }

  void _stopBackspaceRepeat() {
    _backspaceRepeat?.cancel();
    _backspaceRepeat = null;
  }

  void _clear() {
    widget.controller.clear();
    widget.onQueryChanged('');
  }

  void _cycleLanguage() {
    setState(() {
      _symbolsActive = false;
      _langIndex = (_langIndex + 1) % VirtualKeyLayout.languages.length;
    });
  }

  void _toggleSymbols() {
    setState(() => _symbolsActive = !_symbolsActive);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final layout = _activeLayout;

    return CallbackShortcuts(
      bindings: {
        if (widget.onDismiss case final onDismiss?) ...{
          const SingleActivator(LogicalKeyboardKey.escape): onDismiss,
          const SingleActivator(LogicalKeyboardKey.goBack): onDismiss,
        },
      },
      child: FocusTraversalGroup(
        child: GlassSurface(
          tint: GlassTint.dense,
          borderRadius: AppRadius.cardAll,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              AnimatedSwitcher(
                duration: AppMotion.of(context, AppDurations.fast),
                child: Column(
                  key: ValueKey(layout.id),
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.xs,
                  children: [
                    for (final row in layout.rows)
                      Row(
                        spacing: AppSpacing.xs,
                        children: [
                          for (final key in row)
                            Expanded(
                              child: _KeyCap(
                                label: key,
                                onPressed: () => _insert(key),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              Row(
                spacing: AppSpacing.xs,
                children: [
                  _ActionKey(
                    label: _nextLanguage.label,
                    semanticLabel: _nextLanguage.label,
                    onPressed: _cycleLanguage,
                  ),
                  _ActionKey(
                    label: _symbolsActive
                        ? VirtualKeyLayout.languages[_langIndex].label
                        : '123',
                    semanticLabel: '123',
                    onPressed: _toggleSymbols,
                  ),
                  Expanded(
                    flex: 3,
                    child: _ActionKey(
                      label: l10n.keyboardSpace,
                      semanticLabel: l10n.keyboardSpace,
                      onPressed: () => _insert(' '),
                    ),
                  ),
                  _BackspaceKey(
                    semanticLabel: l10n.keyboardBackspace,
                    onTap: _backspace,
                    onHoldStart: _startBackspaceRepeat,
                    onHoldEnd: _stopBackspaceRepeat,
                  ),
                  _ActionKey(
                    label: l10n.keyboardClear,
                    semanticLabel: l10n.keyboardClear,
                    onPressed: _clear,
                  ),
                  if (widget.onVoicePressed case final onVoice?)
                    _ActionKey(
                      icon: Icons.mic_rounded,
                      semanticLabel: l10n.searchVoiceLabel,
                      onPressed: onVoice,
                    ),
                  Expanded(
                    flex: 2,
                    child: _ActionKey(
                      label: l10n.searchSubmit,
                      semanticLabel: l10n.searchSubmit,
                      isPrimary: true,
                      onPressed: () => widget.onSubmit(widget.controller.text),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyCap extends StatelessWidget {
  const _KeyCap({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AppFocusable(
      onPressed: onPressed,
      semanticLabel: label,
      borderRadius: AppRadius.smAll,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.smAll,
          border: Border.all(color: AppColors.border),
        ),
        child: Text(label, style: AppTextStyles.label),
      ),
    );
  }
}

class _ActionKey extends StatelessWidget {
  const _ActionKey({
    required this.semanticLabel,
    required this.onPressed,
    this.label,
    this.icon,
    this.isPrimary = false,
  });

  final String? label;
  final IconData? icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return AppFocusable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      borderRadius: AppRadius.smAll,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.accent : AppColors.surfaceRaised,
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: isPrimary ? AppColors.accent : AppColors.border,
          ),
        ),
        child: icon != null
            ? Icon(
                icon,
                size: 18,
                color: isPrimary ? AppColors.onAccent : AppColors.textPrimary,
              )
            : Text(
                label ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.captionStrong.copyWith(
                  color: isPrimary ? AppColors.onAccent : AppColors.textPrimary,
                ),
              ),
      ),
    );
  }
}

class _BackspaceKey extends StatelessWidget {
  const _BackspaceKey({
    required this.semanticLabel,
    required this.onTap,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final String semanticLabel;
  final VoidCallback onTap;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (_) => onHoldStart(),
      onLongPressEnd: (_) => onHoldEnd(),
      onLongPressCancel: onHoldEnd,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, event) {
          if (event is KeyRepeatEvent &&
              (event.logicalKey == LogicalKeyboardKey.select ||
                  event.logicalKey == LogicalKeyboardKey.enter)) {
            onTap();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: _ActionKey(
          icon: Icons.backspace_outlined,
          semanticLabel: semanticLabel,
          onPressed: onTap,
        ),
      ),
    );
  }
}
