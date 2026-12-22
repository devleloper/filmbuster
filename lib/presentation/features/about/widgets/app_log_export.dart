import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/logging/log_buffer.dart';
import '../../../../l10n/l10n.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/feedback/app_snack_bar.dart';

/// Copies the recent app log to the clipboard, so a user can paste it into a
/// bug report.
class AppLogExport extends StatelessWidget {
  const AppLogExport({super.key, required this.log});

  final LogBuffer log;

  Future<void> _copy(BuildContext context) async {
    final text = log.export();
    if (text.isEmpty) {
      _confirm(context, context.l10n.aboutLogEmpty);
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } on PlatformException {
      // A browser may deny clipboard access.
      if (context.mounted) {
        showErrorSnackBar(context, context.l10n.aboutLogCopyFailed);
      }
      return;
    }
    if (context.mounted) _confirm(context, context.l10n.aboutLogCopied);
  }

  static void _confirm(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SecondaryButton(
        onPressed: () => _copy(context),
        child: Text(context.l10n.aboutCopyLog),
      ),
    );
  }
}
