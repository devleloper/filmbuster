import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/glass_surface.dart';
import '../services/voice_search_service.dart';

/// Opens the Filmbuster voice search modal and returns the confirmed transcript,
/// or `null` if cancelled.
Future<String?> showVoiceSearchSheet(
  BuildContext context, {
  VoiceSearchEngine? engine,
  VoiceLocale? initialLocale,
}) => showDialog<String>(
  context: context,
  barrierColor: AppColors.scrimModal,
  builder: (dialogContext) => _VoiceSearchDialog(
    engine: engine,
    initialLocale:
        initialLocale ??
        VoiceLocale.forLanguageCode(
          Localizations.localeOf(context).languageCode,
        ),
  ),
);

class _VoiceSearchDialog extends StatefulWidget {
  const _VoiceSearchDialog({required this.initialLocale, this.engine});

  final VoiceSearchEngine? engine;
  final VoiceLocale initialLocale;

  @override
  State<_VoiceSearchDialog> createState() => _VoiceSearchDialogState();
}

class _VoiceSearchDialogState extends State<_VoiceSearchDialog>
    with SingleTickerProviderStateMixin {
  late final VoiceSearchEngine _engine;
  late final bool _ownsEngine;
  late final AnimationController _pulse;
  late final TextEditingController _editController;
  late final FocusNode _editFocusNode;
  late VoiceSearchSnapshot _snapshot;
  StreamSubscription<VoiceSearchSnapshot>? _sub;

  @override
  void initState() {
    super.initState();
    _ownsEngine = widget.engine == null;
    _engine = widget.engine ?? createPlatformVoiceSearchEngine();
    _editController = TextEditingController();
    _editFocusNode = FocusNode();
    _snapshot = VoiceSearchSnapshot(
      status: VoiceSearchStatus.idle,
      locale: widget.initialLocale,
    );
    _pulse = AnimationController(vsync: this, duration: AppDurations.spinner);
    _sub = _engine.updates.listen(_onUpdate);
    unawaited(_startListening());
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    if (_ownsEngine) {
      unawaited(_engine.cancel().whenComplete(_engine.dispose));
    } else {
      unawaited(_engine.cancel());
    }
    _pulse.dispose();
    _editController.dispose();
    _editFocusNode.dispose();
    super.dispose();
  }

  void _onUpdate(VoiceSearchSnapshot next) {
    if (!mounted) return;
    setState(() {
      _snapshot = next;
      if (next.transcript.isNotEmpty) {
        _editController.text = next.transcript;
        _editController.selection = TextSelection.collapsed(
          offset: next.transcript.length,
        );
      }
    });
    if (next.status == VoiceSearchStatus.listening) {
      if (!_pulse.isAnimating) {
        unawaited(_pulse.repeat(reverse: true));
      }
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  Future<void> _startListening() async {
    await _engine.start(locale: _snapshot.locale);
  }

  Future<void> _switchLocale(VoiceLocale locale) async {
    if (locale.code == _snapshot.locale.code) return;
    await _engine.cancel();
    if (!mounted) return;
    setState(() {
      _snapshot = VoiceSearchSnapshot(
        status: VoiceSearchStatus.idle,
        locale: locale,
      );
      _editController.clear();
    });
    await _engine.start(locale: locale);
  }

  void _apply() {
    final text = _editController.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop(text);
  }

  void _cancel() {
    unawaited(_engine.cancel());
    Navigator.of(context).pop();
  }

  String _statusLabel(BuildContext context) {
    final l10n = context.l10n;
    return switch (_snapshot.status) {
      VoiceSearchStatus.idle => l10n.voiceSearchHint,
      VoiceSearchStatus.requestingPermission =>
        l10n.voiceSearchRequestingPermission,
      VoiceSearchStatus.listening => l10n.voiceSearchListening,
      VoiceSearchStatus.processing => l10n.voiceSearchProcessing,
      VoiceSearchStatus.success => l10n.voiceSearchApply,
      VoiceSearchStatus.noSpeech => l10n.voiceSearchNoSpeech,
      VoiceSearchStatus.permissionDenied => l10n.voiceSearchPermissionDenied,
      VoiceSearchStatus.unavailable => l10n.voiceSearchUnavailable,
      VoiceSearchStatus.error => l10n.voiceSearchError,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final listening = _snapshot.status == VoiceSearchStatus.listening;
    final canRetry =
        _snapshot.status == VoiceSearchStatus.noSpeech ||
        _snapshot.status == VoiceSearchStatus.error ||
        _snapshot.status == VoiceSearchStatus.idle ||
        _snapshot.status == VoiceSearchStatus.success;
    final hasText = _editController.text.trim().isNotEmpty;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _cancel,
        const SingleActivator(LogicalKeyboardKey.goBack): _cancel,
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Material(
              color: AppColors.transparent,
              child: GlassSurface(
                tint: GlassTint.dense,
                borderRadius: AppRadius.sheetAll,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.voiceSearchTitle,
                            style: AppTextStyles.subsection,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        AppSpacing.hGapSm,
                        _LocaleSelector(
                          active: _snapshot.locale,
                          onSelect: _switchLocale,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppIconButton(
                          icon: Icons.close_rounded,
                          semanticLabel: l10n.actionClose,
                          onPressed: _cancel,
                        ),
                      ],
                    ),
                    AppSpacing.vGapXxl,
                    _MicVisualizer(
                      pulse: _pulse,
                      listening: listening,
                      soundLevel: _snapshot.soundLevel,
                      isError:
                          _snapshot.status == VoiceSearchStatus.error ||
                          _snapshot.status ==
                              VoiceSearchStatus.permissionDenied,
                      onTap: listening
                          ? () => unawaited(_engine.stop())
                          : (canRetry
                                ? () => unawaited(_startListening())
                                : null),
                    ),
                    AppSpacing.vGapXl,
                    Text(
                      _statusLabel(context),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        color:
                            _snapshot.status == VoiceSearchStatus.error ||
                                _snapshot.status ==
                                    VoiceSearchStatus.permissionDenied
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                    ),
                    if (_snapshot.status == VoiceSearchStatus.success ||
                        _snapshot.status == VoiceSearchStatus.unavailable ||
                        hasText) ...[
                      AppSpacing.vGapXl,
                      AppTextField(
                        controller: _editController,
                        focusNode: _editFocusNode,
                        semanticLabel: l10n.voiceSearchTitle,
                        hintText: l10n.voiceSearchHint,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _apply(),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                    AppSpacing.vGapXl,
                    Row(
                      children: [
                        if (listening)
                          Expanded(
                            child: SecondaryButton(
                              onPressed: () => unawaited(_engine.stop()),
                              child: Text(l10n.voiceSearchStop),
                            ),
                          )
                        else if (canRetry)
                          Expanded(
                            child: SecondaryButton(
                              onPressed: () => unawaited(_startListening()),
                              child: Text(l10n.actionRetry),
                            ),
                          ),
                        if ((listening || canRetry) && hasText)
                          AppSpacing.hGapMd,
                        if (hasText)
                          Expanded(
                            child: PrimaryButton(
                              onPressed: _apply,
                              child: Text(l10n.voiceSearchApply),
                            ),
                          )
                        else if (!listening && !canRetry)
                          Expanded(
                            child: SecondaryButton(
                              onPressed: _cancel,
                              child: Text(l10n.actionClose),
                            ),
                          ),
                      ],
                    ),
                    AppSpacing.vGapLg,
                    Text(
                      l10n.voiceSearchPrivacyNote,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textCaption,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LocaleSelector extends StatelessWidget {
  const _LocaleSelector({required this.active, required this.onSelect});

  final VoiceLocale active;
  final ValueChanged<VoiceLocale> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        for (final locale in VoiceLocale.supported)
          AppFocusable(
            onPressed: () => onSelect(locale),
            checked: locale.code == active.code,
            semanticLabel: locale.code,
            borderRadius: AppRadius.pillAll,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: locale.code == active.code
                    ? AppColors.accent
                    : AppColors.surface,
                borderRadius: AppRadius.pillAll,
                border: Border.all(
                  color: locale.code == active.code
                      ? AppColors.accent
                      : AppColors.border,
                ),
              ),
              child: Text(
                locale.shortLabel,
                style: AppTextStyles.captionStrong.copyWith(
                  color: locale.code == active.code
                      ? AppColors.onAccent
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MicVisualizer extends StatelessWidget {
  const _MicVisualizer({
    required this.pulse,
    required this.listening,
    required this.soundLevel,
    required this.isError,
    required this.onTap,
  });

  final Animation<double> pulse;
  final bool listening;
  final double soundLevel;
  final bool isError;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = isError ? AppColors.error : AppColors.accent;
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final scale = listening
            ? 1.0 + (pulse.value * 0.16) + (soundLevel * 0.12)
            : 1.0;
        final ringOpacity = listening ? (0.35 - pulse.value * 0.22) : 0.0;
        return SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (listening)
                Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activeColor.withValues(alpha: ringOpacity),
                    ),
                  ),
                ),
              child!,
            ],
          ),
        );
      },
      child: AppFocusable(
        onPressed: onTap,
        semanticLabel: context.l10n.searchVoiceLabel,
        borderRadius: AppRadius.pillAll,
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: listening ? activeColor : AppColors.surface,
            border: Border.all(
              color: listening ? activeColor : AppColors.borderStrong,
              width: 1.5,
            ),
          ),
          child: Icon(
            listening ? Icons.mic_rounded : Icons.mic_none_rounded,
            size: 30,
            color: listening ? AppColors.onAccent : activeColor,
          ),
        ),
      ),
    );
  }
}
