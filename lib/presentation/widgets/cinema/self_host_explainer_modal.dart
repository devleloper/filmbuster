import 'package:flutter/widgets.dart';

import '../../../core/utils/external_url.dart';
import '../../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import '../app_buttons.dart';
import '../glass_sheet.dart';
import '../text_link.dart';

/// Explains why Cinema mode is unavailable on public web builds (`CINEMA_WEB=off`)
/// and how to self-host or install a native build.
Future<void> showSelfHostExplainerModal(BuildContext context) {
  final l10n = context.l10n;
  return showGlassModal<void>(
    context: context,
    title: l10n.selfHostTitle,
    footer: Align(
      alignment: Alignment.centerRight,
      child: PrimaryButton(
        autofocus: true,
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.actionGotIt),
      ),
    ),
    builder: (_) => const SelfHostExplainerBody(),
  );
}

class SelfHostExplainerBody extends StatelessWidget {
  const SelfHostExplainerBody({super.key});

  static final Uri _guideUri = Uri.parse(
    'https://github.com/devleloper/filmbuster#cinema-mode',
  );
  static final Uri _releasesUri = Uri.https(
    'github.com',
    '/devleloper/filmbuster/releases',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final steps = [l10n.selfHostStep1, l10n.selfHostStep2, l10n.selfHostStep3];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxxl,
        AppSpacing.xs,
        AppSpacing.xxxl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          for (final step in steps) Text(step, style: AppTextStyles.bodyMedium),
          AppSpacing.vGapXs,
          TextLink(
            label: l10n.selfHostGuideLink,
            onTap: ExternalUrl.onTapFor(_guideUri),
            semanticHint: ExternalUrl.semanticHint,
          ),
          TextLink(
            label: l10n.selfHostAppsLink,
            onTap: ExternalUrl.onTapFor(_releasesUri),
            semanticHint: ExternalUrl.semanticHint,
          ),
        ],
      ),
    );
  }
}
