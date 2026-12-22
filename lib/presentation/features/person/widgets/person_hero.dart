import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_person_details.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/person_avatar.dart';

/// Portrait, name, profession and biography.
class PersonHero extends StatelessWidget {
  const PersonHero({super.key, required this.person, this.filmPoster});

  static double avatarSizeFor(ResponsiveLayout layout) =>
      layout.isCompact ? 80 : 104;

  final TmdbPersonDetails person;

  /// Path of the poster that colours the initials without a portrait.
  final String? filmPoster;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final compact = layout.isCompact;
    final biography = person.biography?.trim() ?? '';
    final department = person.knownForDepartment ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xl,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xl,
          children: [
            PersonAvatar(
              name: person.name,
              profilePath: person.profilePath,
              size: avatarSizeFor(layout),
              filmPoster: filmPoster,
              initialsStyle: AppTextStyles.monogram,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        person.name,
                        style: compact
                            ? AppTextStyles.name
                            : AppTextStyles.nameLarge,
                      ),
                    ),
                    if (department.isNotEmpty)
                      Text(
                        context.l10n.department(department),
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (biography.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ResponsiveLayout.maxTextWidth,
            ),
            child: Text(
              biography,
              maxLines: 8,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body,
            ),
          ),
      ],
    );
  }
}
