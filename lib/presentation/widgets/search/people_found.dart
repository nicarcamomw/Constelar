import 'package:flutter/material.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../screens/sunny/movies/movie_grid.dart' show personDepartment;
import '../game/game_visuals.dart' show decodeWidth;
import '../glass/glass_controls.dart';
import '../net_image.dart';
import '../pressable.dart';
import 'refine.dart' show UnfoldingRow;

/// Whoever goes by the words searched ("nolan"), in a row over the titles.
/// While the next results come it keeps the last ones, instead of folding
/// at each letter.
class PeopleFound extends StatefulWidget {
  const PeopleFound({
    super.key,
    required this.people,
    required this.onOpen,
    required this.onAll,
  });

  /// Null while it isn't known yet.
  final List<PersonResult>? people;
  final ValueChanged<PersonResult> onOpen;

  /// To everyone by that name.
  final VoidCallback onAll;

  @override
  State<PeopleFound> createState() => _PeopleFoundState();
}

class _PeopleFoundState extends State<PeopleFound> {
  late var _people = widget.people ?? const <PersonResult>[];

  @override
  void didUpdateWidget(PeopleFound old) {
    super.didUpdateWidget(old);
    if (widget.people case final people?) _people = people;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return UnfoldingRow(
      child: _people.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel(
                    l.movieKindPeople,
                    trailing: TextButton(
                      onPressed: widget.onAll,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: SunnyColors.alba,
                      ),
                      child: Text(
                        l.movieShelfSeeAll,
                        style: AppFonts.label(color: SunnyColors.alba),
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    // Others found: from the first again.
                    key: ValueKey(_people.first.id),
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      children: [
                        for (final (i, p) in _people.indexed) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.sm),
                          _Person(p, onTap: () => widget.onOpen(p)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Someone: their face, their name and what they do.
class _Person extends StatelessWidget {
  const _Person(this.person, {required this.onTap});

  final PersonResult person;
  final VoidCallback onTap;

  static const _face = 48.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final palette = AmbientPalette.of(context);
    final does = personDepartment(l, person.department);
    final photo = MovieResult.image(person.photo, 'w185');
    const blank = ColoredBox(
      color: Color(0x22FFFFFF),
      child: Icon(Icons.person_rounded, size: 22, color: AppColors.lunaFaint),
    );
    return Semantics(
      button: true,
      label: '${person.name}, $does',
      hint: l.personOpenHint,
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsetsDirectional.fromSTEB(5, 5, 18, 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.glassFillTop, palette.glassFillBottom],
            ),
            border: Border.all(color: palette.rimBright.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: SizedBox.square(
                  dimension: _face,
                  child: photo == null
                      ? blank
                      : NetImage(
                          url: photo,
                          alignment: const Alignment(0, -0.5),
                          decodeWidth: decodeWidth(
                            _face,
                            MediaQuery.devicePixelRatioOf(context),
                          ),
                          placeholder: blank,
                          error: blank,
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.body,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      does,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
