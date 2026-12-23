import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/utils/external_url.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/server_address_validator.dart';
import '../../../domain/models/server_capabilities.dart';
import '../../../domain/repositories/cinema_repository.dart';
import '../../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import '../app_buttons.dart';
import '../app_text_field.dart';
import '../feedback/app_loading_indicator.dart';
import '../glass_sheet.dart';
import '../glass_surface.dart';
import '../text_link.dart';

enum _StepStatus { pending, running, done, failed }

/// Page or sheet for entering, validating, and probing a
/// Filmbuster server address before entering Cinema mode.
class ConnectServerView extends StatefulWidget {
  const ConnectServerView({
    super.key,
    required this.prober,
    required this.onConnected,
    required this.onBackToDemo,
    this.initialAddress,
    this.initialError,
    this.sameOriginMode = false,
    this.sameOriginUri,
    this.checklistDelay = AppDurations.statusDelay,
    this.showBackToDemo = true,
    this.inSheet = false,
  });

  final ServerProber prober;
  final void Function(Uri serverUri, ServerCapabilities capabilities)
  onConnected;
  final VoidCallback onBackToDemo;
  final Uri? initialAddress;
  final ServerProbeFailure? initialError;

  /// When `true`, skips the address field and probes [sameOriginUri] directly.
  final bool sameOriginMode;
  final Uri? sameOriginUri;

  /// Delay before showing the two-step checklist so fast servers do not flash.
  final Duration checklistDelay;

  /// Whether to show the "Back to Demo" secondary button.
  final bool showBackToDemo;

  /// Whether the view fills a sheet instead of a page.
  final bool inSheet;

  @override
  State<ConnectServerView> createState() => _ConnectServerViewState();
}

class _ConnectServerViewState extends State<ConnectServerView> {
  static final Uri _setupGuideUri = Uri.parse(
    'https://github.com/devleloper/filmbuster#cinema-mode',
  );

  late final TextEditingController _controller;
  final _fieldFocusNode = FocusNode();
  final _primaryFocusNode = FocusNode();

  ProbeCancellation? _cancellation;
  Timer? _checklistTimer;

  bool _isChecking = false;
  bool _showChecklist = false;
  bool _hasValidationError = false;
  String? _validationError;

  _StepStatus _healthStatus = _StepStatus.pending;
  _StepStatus _capabilitiesStatus = _StepStatus.pending;

  ServerProbeFailure? _probeFailure;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialAddress?.toString() ?? '',
    );
    _probeFailure = widget.initialError;
    if (widget.sameOriginMode && widget.sameOriginUri != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _probeUri(widget.sameOriginUri!);
      });
    }
  }

  @override
  void dispose() {
    _cancelActiveProbe();
    _controller.dispose();
    _fieldFocusNode.dispose();
    _primaryFocusNode.dispose();
    super.dispose();
  }

  void _cancelActiveProbe() {
    _checklistTimer?.cancel();
    _checklistTimer = null;
    _cancellation?.cancel();
    _cancellation = null;
  }

  void _onAddressChanged(String value) {
    if (!_hasValidationError) return;
    final validation = ServerAddressValidator.validate(value);
    setState(() {
      _validationError = switch (validation) {
        ServerAddressValid() => null,
        ServerAddressInvalid(:final problem) => context.l10n.addressProblem(
          problem,
        ),
      };
    });
  }

  Future<void> _onPrimaryPressed() async {
    if (_isChecking) {
      _cancelActiveProbe();
      setState(() {
        _isChecking = false;
        _showChecklist = false;
      });
      return;
    }

    if (widget.sameOriginMode) {
      final origin = widget.sameOriginUri;
      if (origin != null) {
        await _probeUri(origin);
      }
      return;
    }

    final validation = ServerAddressValidator.validate(_controller.text);
    switch (validation) {
      case ServerAddressInvalid(:final problem):
        setState(() {
          _hasValidationError = true;
          _validationError = context.l10n.addressProblem(problem);
          _probeFailure = null;
        });
        _fieldFocusNode.requestFocus();
      case ServerAddressValid(:final uri):
        setState(() {
          _hasValidationError = false;
          _validationError = null;
          _probeFailure = null;
        });
        await _probeUri(uri);
    }
  }

  Future<void> _probeUri(Uri uri) async {
    _cancelActiveProbe();
    final cancellation = ProbeCancellation();
    _cancellation = cancellation;

    setState(() {
      _isChecking = true;
      _probeFailure = null;
      _healthStatus = _StepStatus.running;
      _capabilitiesStatus = _StepStatus.pending;
      _showChecklist = widget.checklistDelay <= Duration.zero;
    });

    if (widget.checklistDelay > Duration.zero) {
      _checklistTimer = Timer(widget.checklistDelay, () {
        if (mounted && _isChecking) {
          setState(() => _showChecklist = true);
        }
      });
    }

    final result = await widget.prober.probe(
      uri,
      cancellation: cancellation,
      onStep: (step, done) {
        if (!mounted || cancellation.isCancelled) return;
        setState(() {
          switch (step) {
            case ServerProbeStep.health:
              _healthStatus = done ? _StepStatus.done : _StepStatus.running;
            case ServerProbeStep.capabilities:
              _capabilitiesStatus = done
                  ? _StepStatus.done
                  : _StepStatus.running;
          }
        });
      },
    );

    _checklistTimer?.cancel();
    _checklistTimer = null;

    if (!mounted || cancellation.isCancelled) return;

    switch (result) {
      case ServerProbeSuccess(:final normalizedUri, :final capabilities):
        if (!widget.sameOriginMode) {
          _controller.text = normalizedUri.toString();
        }
        setState(() {
          _isChecking = false;
          _healthStatus = _StepStatus.done;
          _capabilitiesStatus = _StepStatus.done;
          _probeFailure = null;
        });
        unawaited(
          SemanticsService.sendAnnouncement(
            View.of(context),
            context.l10n.connectAnnounceConnected(normalizedUri.host),
            Directionality.of(context),
          ),
        );
        widget.onConnected(normalizedUri, capabilities);
      case final ServerProbeFailure failure:
        if (failure.kind == ServerProbeErrorKind.cancelled) {
          setState(() {
            _isChecking = false;
            _showChecklist = false;
          });
          return;
        }
        setState(() {
          _isChecking = false;
          if (_healthStatus == _StepStatus.running) {
            _healthStatus = _StepStatus.failed;
          } else if (_capabilitiesStatus == _StepStatus.running) {
            _capabilitiesStatus = _StepStatus.failed;
          }
          _probeFailure = failure;
        });
        _primaryFocusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final probeError = switch (_probeFailure) {
      final failure? => _errorCopyFor(l10n, failure),
      null => null,
    };
    final primaryLabel = _isChecking
        ? l10n.actionCancel
        : probeError != null
        ? l10n.actionTryAgain
        : l10n.connectAction;

    final secondaryAction = widget.showBackToDemo
        ? SecondaryButton(
            onPressed: widget.onBackToDemo,
            child: Text(l10n.connectBackToDemo),
          )
        : null;
    final form = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.sameOriginMode) ...[
          AppTextField(
            controller: _controller,
            focusNode: _fieldFocusNode,
            label: l10n.connectServerAddressLabel,
            hintText: l10n.connectServerAddressHint,
            helperText: l10n.connectServerAddressHelper,
            errorText: _validationError,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            autocorrect: false,
            enableSuggestions: false,
            readOnly: _isChecking,
            onChanged: _onAddressChanged,
            onSubmitted: (_) => _onPrimaryPressed(),
          ),
          AppSpacing.vGapXl,
        ],
        if (_showChecklist && _isChecking) ...[
          _Checklist(health: _healthStatus, capabilities: _capabilitiesStatus),
          AppSpacing.vGapXl,
        ],
        if (probeError != null) ...[_ProbeError(probeError), AppSpacing.vGapXl],
        PrimaryButton(
          focusNode: _primaryFocusNode,
          autofocus: probeError != null,
          onPressed: _onPrimaryPressed,
          child: Text(primaryLabel),
        ),
        if (secondaryAction != null) ...[AppSpacing.vGapMd, secondaryAction],
        AppSpacing.vGapSm,
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextLink(
            label: l10n.connectGuideLink,
            onTap: ExternalUrl.onTapFor(_setupGuideUri),
            semanticHint: ExternalUrl.semanticHint,
          ),
        ),
      ],
    );
    final description = widget.sameOriginMode
        ? l10n.connectSameOriginBody
        : l10n.connectEnterAddressBody;

    return widget.inSheet
        ? _SheetFrame(
            title: l10n.connectTitle,
            description: description,
            form: form,
          )
        : _PageFrame(
            title: l10n.connectTitle,
            description: description,
            form: form,
          );
  }
}

/// The form on a frosted panel under a screen heading.
class _PageFrame extends StatelessWidget {
  const _PageFrame({
    required this.title,
    required this.description,
    required this.form,
  });

  final String title;
  final String description;
  final Widget form;

  /// Distance above the heading as a share of the page, so that the form
  /// moves up when a keyboard takes the lower part.
  static const double _topShare = 0.185;

  static const double _headingGap = 34;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.only(
          left: layout.stillMargin,
          top: constraints.maxHeight * _topShare,
          right: layout.trailingMargin,
          bottom: AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: layout.isCompact
                      ? AppTextStyles.screen
                      : AppTextStyles.screenLarge,
                ),
              ),
              const SizedBox(height: _headingGap),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ResponsiveLayout.maxTextWidth,
                ),
                child: Text(
                  description,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              AppSpacing.vGapXxl,
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.dialogMaxWidth,
                ),
                child: GlassSurface(
                  tint: GlassTint.dense,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.md,
                  ),
                  child: form,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The form inside a sheet that already has a title.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({
    required this.title,
    required this.description,
    required this.form,
  });

  final String title;
  final String description;
  final Widget form;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: GlassSheet.listPadding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: AppTextStyles.action),
        ),
        AppSpacing.vGapSm,
        Text(
          description,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        AppSpacing.vGapXl,
        form,
      ],
    ),
  );
}

/// The steps of a check that takes long enough to notice.
class _Checklist extends StatelessWidget {
  const _Checklist({required this.health, required this.capabilities});

  final _StepStatus health;
  final _StepStatus capabilities;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        _ChecklistRow(label: context.l10n.connectStepReaching, status: health),
        _ChecklistRow(
          label: context.l10n.connectStepCapabilities,
          status: capabilities,
        ),
      ],
    ),
  );
}

class _ProbeError extends StatelessWidget {
  const _ProbeError(this.copy);

  final _ProbeErrorCopy copy;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xxs,
      children: [
        Text(copy.title, style: AppTextStyles.label),
        Text(copy.explanation, style: AppTextStyles.note),
      ],
    ),
  );
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.label, required this.status});

  final String label;
  final _StepStatus status;

  @override
  Widget build(BuildContext context) {
    final leading = switch (status) {
      _StepStatus.pending => const SizedBox.square(
        dimension: AppSizes.iconSm,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.borderStrong,
            ),
            child: SizedBox.square(dimension: AppSpacing.sm),
          ),
        ),
      ),
      _StepStatus.running => const AppLoadingIndicator.small(),
      _StepStatus.done => const Icon(
        Icons.check_rounded,
        size: AppSizes.iconSm,
        color: AppColors.accent,
      ),
      _StepStatus.failed => const Icon(
        Icons.close_rounded,
        size: AppSizes.iconSm,
        color: AppColors.error,
      ),
    };

    return Row(
      spacing: AppSpacing.md,
      children: [
        leading,
        Expanded(child: Text(label, style: AppTextStyles.note)),
      ],
    );
  }
}

class _ProbeErrorCopy {
  const _ProbeErrorCopy({required this.title, required this.explanation});

  final String title;
  final String explanation;
}

_ProbeErrorCopy _errorCopyFor(
  AppLocalizations l10n,
  ServerProbeFailure failure,
) => switch (failure.kind) {
  ServerProbeErrorKind.unreachable ||
  ServerProbeErrorKind.cancelled => _ProbeErrorCopy(
    title: l10n.probeUnreachableTitle,
    explanation: l10n.probeUnreachableBody,
  ),
  ServerProbeErrorKind.tlsUntrusted => _ProbeErrorCopy(
    title: l10n.probeTlsTitle,
    explanation: l10n.probeTlsBody,
  ),
  ServerProbeErrorKind.localNetworkDenied => _ProbeErrorCopy(
    title: l10n.probeLocalNetworkTitle,
    explanation: l10n.probeLocalNetworkBody,
  ),
  ServerProbeErrorKind.plainHttpBlocked => _ProbeErrorCopy(
    title: l10n.probePlainHttpTitle,
    explanation: l10n.probePlainHttpBody,
  ),
  ServerProbeErrorKind.wrongService => _ProbeErrorCopy(
    title: l10n.probeWrongServiceTitle,
    explanation: l10n.probeWrongServiceBody,
  ),
  ServerProbeErrorKind.versionTooOld => _ProbeErrorCopy(
    title: l10n.probeVersionTooOldTitle,
    explanation: l10n.probeVersionTooOldBody(
      failure.reportedVersion ?? l10n.probeOlderVersionFallback,
    ),
  ),
  ServerProbeErrorKind.refusedDevice => _ProbeErrorCopy(
    title: l10n.probeRefusedDeviceTitle,
    explanation: l10n.probeRefusedDeviceBody,
  ),
  ServerProbeErrorKind.offline => _ProbeErrorCopy(
    title: l10n.probeOfflineTitle,
    explanation: l10n.probeOfflineBody,
  ),
};
