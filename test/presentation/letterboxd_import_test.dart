import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:constelar/data/local/letterboxd_file.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/presentation/state/import_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/import/letterboxd_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

/// TMDB as the test wants it: a few titles, or no answer at all.
class _Tmdb extends DemoMovieSearch {
  _Tmdb({this.down = false});
  final bool down;
  final asked = <String>[];

  /// What happens while a film is looked for.
  Future<void> Function(String query)? onAsk;

  static const known = {
    'dune: part two': MovieResult(
      id: 693134,
      title: 'Dune: Parte dos',
      originalTitle: 'Dune: Part Two',
      year: 2024,
    ),
    'perfect days': MovieResult(id: 976893, title: 'Perfect Days', year: 2023),
    'amélie': MovieResult(
      id: 194,
      title: 'Amélie',
      originalTitle: 'Le Fabuleux Destin d\'Amélie Poulain',
      year: 2001,
    ),
  };

  @override
  Future<ResultPage<MovieResult>> search(
    String query, {
    bool? series,
    int page = 1,
  }) async {
    asked.add(query);
    await onAsk?.call(query);
    if (down) throw const SearchFailed('offline');
    final r = known[query.toLowerCase()];
    return ResultPage([?r]);
  }
}

const diary = '''Date,Name,Year,Letterboxd URI,Rating,Rewatch,Tags,Watched Date
2024-03-10,Dune: Part Two,2024,https://boxd.it/a1,4.5,,,2024-03-09
2024-04-10,Nowhere Film,1999,https://boxd.it/a2,3,,,2024-04-09
''';
const watched = '''Date,Name,Year,Letterboxd URI
2023-01-02,Amélie,2001,https://boxd.it/f1
''';
const watchlist = '''Date,Name,Year,Letterboxd URI
2022-05-05,Perfect Days,2023,https://boxd.it/w1
''';

void main() {
  late MemoryStore store;
  late ProviderContainer c;

  ProviderContainer make(_Tmdb tmdb) {
    store = MemoryStore();
    final c = ProviderContainer(
      overrides: [
        ...store.overrides,
        movieSearchServiceProvider.overrideWithValue(tmdb),
        importPaceProvider.overrideWithValue(Duration.zero),
        importBackoffProvider.overrideWithValue((_) => Duration.zero),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 15, 12)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('films come in seen, waiting, or missing; twice adds nothing', () async {
    final tmdb = _Tmdb();
    c = make(tmdb);
    final sub = c.listen(letterboxdImportProvider, (_, _) {});
    final files = {
      'diary.csv': diary,
      'watched.csv': watched,
      'watchlist.csv': watchlist,
    };
    await c.read(letterboxdImportProvider.notifier).start(files);
    final p = sub.read();
    expect(p.phase, ImportPhase.done);
    expect(p.total, 4);
    expect(p.looked, 4);
    expect(p.added, 3);
    expect(p.missing, ['Nowhere Film (1999)']);

    final lib = {for (final m in await store.movies.watchAll().first) m.id: m};
    expect(lib['tmdb:693134']!.status, MovieStatus.vista);
    expect(lib['tmdb:693134']!.viewings, [DateTime(2024, 3, 9, 21)]);
    expect(lib['tmdb:693134']!.rating, 4.5);
    expect(lib['tmdb:194']!.viewings, [DateTime(2023, 1, 2, 21)]);
    expect(lib['tmdb:976893']!.status, MovieStatus.porVer);

    // Again: the ones already there aren't even looked up.
    tmdb.asked.clear();
    c.read(letterboxdImportProvider.notifier).reset();
    await c.read(letterboxdImportProvider.notifier).start(files);
    expect(sub.read().added, 0);
    expect(sub.read().updated, 0);
    expect(tmdb.asked, ['Nowhere Film']);
  });

  test('what changes in the library while it runs is kept', () async {
    final tmdb = _Tmdb();
    c = make(tmdb);
    Movie owned(int id, String title, int year) => Movie(
      id: 'tmdb:$id',
      tmdbId: id,
      title: title,
      year: year,
      status: MovieStatus.porVer,
      addedAt: DateTime(2022),
      updatedAt: DateTime(2022),
    );
    final dune = owned(693134, 'Dune: Part Two', 2024);
    await store.movies.save(dune);
    await store.movies.save(owned(194, 'Amélie', 2001));
    // The last one asked for: what follows happens before anything's saved.
    tmdb.onAsk = (query) async {
      if (query != 'Perfect Days') return;
      await store.movies.save(dune.copyWith(rating: 2, review: 'Mía'));
      await store.movies.delete('tmdb:194');
    };
    await c.read(letterboxdImportProvider.notifier).start({
      'diary.csv': diary,
      'watched.csv': watched,
      'watchlist.csv': watchlist,
    });
    final lib = {for (final m in await store.movies.watchAll().first) m.id: m};
    expect(lib['tmdb:693134']!.rating, 2, reason: 'rated meanwhile');
    expect(lib['tmdb:693134']!.review, 'Mía');
    expect(lib['tmdb:693134']!.viewings, [DateTime(2024, 3, 9, 21)]);
    expect(lib, isNot(contains('tmdb:194')), reason: 'let go meanwhile');
    expect(lib, contains('tmdb:976893'));
  });

  test('TMDB out of reach: stops, nothing counted missing', () async {
    c = make(_Tmdb(down: true));
    final sub = c.listen(letterboxdImportProvider, (_, _) {});
    await c.read(letterboxdImportProvider.notifier).start({
      'diary.csv': diary,
      'watched.csv': watched,
      'watchlist.csv': watchlist,
    });
    expect(sub.read().phase, ImportPhase.offline);
    expect(sub.read().missing, isEmpty);
    expect(await store.movies.watchAll().first, isEmpty);
  });

  test('a file without films', () async {
    c = make(_Tmdb());
    final sub = c.listen(letterboxdImportProvider, (_, _) {});
    await c.read(letterboxdImportProvider.notifier).start(const {});
    expect(sub.read().phase, ImportPhase.failed);
  });

  test('the ZIP Letterboxd mails, and one CSV renamed', () {
    final zip = Archive()
      ..add(ArchiveFile.bytes('diary.csv', utf8.encode(diary)))
      ..add(ArchiveFile.bytes('profile.csv', utf8.encode('a,b\n')))
      ..add(ArchiveFile.bytes('deleted/diary.csv', utf8.encode(diary)));
    final bytes = Uint8List.fromList(ZipEncoder().encode(zip));
    final read = readLetterboxdExport('letterboxd-export.zip', bytes);
    expect(read.keys.toSet(), {'diary.csv', 'deleted/diary.csv'});
    expect(readLetterboxdExport('mi-diario.csv', utf8.encode(diary)).keys, [
      'diary.csv',
    ]);
    expect(readLetterboxdExport('x.zip', Uint8List(3)), isEmpty);
  });

  testWidgets('a file the phone cannot read says so; none chosen, nothing', (
    tester,
  ) async {
    c = make(_Tmdb());
    Future<Map<String, String>?> Function() pick = () async =>
        throw const FormatException('cut short');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: LetterboxdCard(pick: () => pick())),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Elegir archivo'));
    await tester.pumpAndSettle();
    expect(c.read(letterboxdImportProvider).phase, ImportPhase.failed);
    expect(tester.takeException(), isNull);

    // The chooser left without choosing: as it was.
    pick = () async => null;
    await tester.tap(find.text('Elegir archivo'));
    await tester.pumpAndSettle();
    expect(c.read(letterboxdImportProvider).phase, ImportPhase.failed);
  });
}
