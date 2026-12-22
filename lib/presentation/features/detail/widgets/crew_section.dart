import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_credit_person.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/person_avatar.dart';

/// The leading cast, then the directors, writers and producers, in a row
/// that scrolls sideways when it is longer than the page is wide.
class CrewSection extends StatelessWidget {
  const CrewSection({
    super.key,
    required this.cast,
    required this.crew,
    this.filmPoster,
  });

  static const int _maxCast = 12;
  static const int _maxPersons = 18;
  static const Set<String> _keyDepartments = {
    'Directing',
    'Writing',
    'Production',
  };

  final List<TmdbCreditPerson> cast;
  final List<TmdbCreditPerson> crew;

  /// Path of the poster that colours people without a portrait.
  final String? filmPoster;

  List<TmdbCreditPerson> get _persons {
    final persons = cast.take(_maxCast).toList();
    final shown = {for (final person in persons) person.id};
    for (final member in crew) {
      if (persons.length >= _maxPersons) break;
      if (!_keyDepartments.contains(member.department)) continue;
      if (!shown.add(member.id)) continue;
      persons.add(member);
    }
    return persons;
  }

  @override
  Widget build(BuildContext context) {
    final persons = _persons;
    if (persons.isEmpty) return const SizedBox.shrink();

    final layout = ResponsiveLayout.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: layout.isCompact ? AppSpacing.lg : 18,
      children: [
        Padding(
          padding: layout.filmMargins,
          child: Semantics(
            header: true,
            child: Text(
              cast.isEmpty ? l10n.detailCrewTitle : l10n.detailCastAndCrewTitle,
              style: layout.isCompact
                  ? AppTextStyles.subsection
                  : AppTextStyles.section,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: layout.filmMargins,
          child: Row(
            spacing: AppSpacing.lg,
            children: [
              for (final person in persons)
                _PersonTile(person: person, filmPoster: filmPoster),
            ],
          ),
        ),
      ],
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.filmPoster});

  final TmdbCreditPerson person;
  final String? filmPoster;

  static const double _textWidth = 166;
  static const double _avatarGap = 14;
  static const double _chevronSize = 22;
  static const double _minHeight = 62;
  static const double _avatarSize = 52;

  /// The character for cast, the job for crew.
  String _role(AppLocalizations l10n) => switch (person) {
    TmdbCreditPerson(:final character?) => character,
    TmdbCreditPerson(:final job?) => l10n.job(job),
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final role = _role(context.l10n);
    const fixedWidth = _avatarSize + _avatarGap + _chevronSize;
    final pageWidth =
        MediaQuery.widthOf(context) -
        ResponsiveLayout.of(context).filmMargins.horizontal;
    // Grows with the text, so that long names still break between words.
    final textWidth = math.max(
      _textWidth,
      math.min(
        MediaQuery.textScalerOf(context).scale(_textWidth),
        pageWidth - fixedWidth,
      ),
    );
    return AppFocusable(
      onPressed: () => context.push(AppRoutes.person(person.id)),
      borderRadius: AppRadius.controlAll,
      builder: (context, state, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: state.hovered || state.pressed
              ? AppColors.selectedFill
              : AppColors.transparent,
          borderRadius: AppRadius.controlAll,
        ),
        child: child,
      ),
      child: Container(
        width: textWidth + fixedWidth,
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Row(
          children: [
            PersonAvatar(
              name: person.name,
              profilePath: person.profilePath,
              filmPoster: filmPoster,
              size: _avatarSize,
            ),
            const SizedBox(width: _avatarGap),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xxxs,
                children: [
                  Text(
                    person.name,
                    style: AppTextStyles.action,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (role.isNotEmpty)
                    Text(
                      role,
                      style: AppTextStyles.meta.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: _chevronSize,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
