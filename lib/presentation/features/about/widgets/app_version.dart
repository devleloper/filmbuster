import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';

/// The version of the running build. Takes no space until it is known.
class AppVersion extends StatefulWidget {
  const AppVersion({super.key});

  @override
  State<AppVersion> createState() => _AppVersionState();
}

class _AppVersionState extends State<AppVersion> {
  static const _log = AppLogger('About');

  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _info = info);
    } catch (error, stackTrace) {
      _log.error('The app version is unknown', error, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (info == null) return const SizedBox.shrink();
    return Text(
      context.l10n.aboutVersion(info.version, info.buildNumber),
      style: AppTextStyles.note,
    );
  }
}
