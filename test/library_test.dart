import 'dart:ui';

import 'package:film_advisor/l10n/lang_ar.dart';
import 'package:film_advisor/l10n/lang_de.dart';
import 'package:film_advisor/l10n/lang_en.dart';
import 'package:film_advisor/l10n/lang_es.dart';
import 'package:film_advisor/l10n/lang_fr.dart';
import 'package:film_advisor/l10n/lang_tr.dart';
import 'package:film_advisor/l10n/strings.dart';
import 'package:film_advisor/models/media.dart';
import 'package:film_advisor/screens/library_screen.dart';
import 'package:film_advisor/services/review.dart';
import 'package:film_advisor/services/share.dart';
import 'package:film_advisor/state/library_state.dart';
import 'package:film_advisor/state/settings_state.dart';
import 'package:film_advisor/widgets/tonight_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

MediaItem film(int id, {String title = 'F', double vote = 7, String date = '2000-01-01', List<int> genres = const []}) =>
    MediaItem(id: id, type: MediaType.movie, title: title, voteAverage: vote, date: date, genreIds: genres);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('stars mark a title as watched, survive a restart and steer the seeds', () async {
    final prefs = await SharedPreferences.getInstance();
    var good = 0;
    final lib = LibraryState(prefs, onGood: () async => good++);
    final a = film(1), b = film(2), c = film(3);
    await lib.addToWatchlist(a);
    await lib.rate(a, 5);
    await lib.rate(b, 1);
    await lib.toggleWatched(c);
    expect(good, 2); // saved + five stars, not the one star
    expect(lib.isInWatchlist(a), isFalse);
    expect(lib.isWatched(a), isTrue);
    expect(lib.liked.map((m) => m.id), [1, 3]);
    expect(lib.seeds.map((m) => m.id), [1, 3]);

    final again = LibraryState(prefs);
    expect(again.ratingOf(a), 5);
    expect(again.ratingOf(b), 1);
    await again.remove(a);
    expect(again.ratingOf(a), 0);
    await again.clearAll();
    expect(LibraryState(prefs).ratingOf(b), 0);
  });

  test('sorting the library', () {
    final l = [film(1, title: 'b', vote: 6, date: '1999-01-01'), film(2, title: 'a', vote: 9), film(3, title: 'C', vote: 6)];
    List<int> ids(LibrarySort s) => sortLibrary(l, s, (m) => m.id == 3 ? 5 : 0).map((m) => m.id).toList();
    expect(ids(LibrarySort.added), [1, 2, 3]);
    expect(ids(LibrarySort.rating), [2, 1, 3]);
    expect(ids(LibrarySort.mine), [3, 1, 2]);
    expect(ids(LibrarySort.year), [2, 3, 1]);
    expect(ids(LibrarySort.title), [2, 1, 3]);
    expect(topGenre([film(1, genres: [18]), film(2, genres: [35, 18])]), 'drama');
    expect(topGenre([film(1)]), isNull);
  });

  test('pick of the day is stable within a day and skips seen titles', () {
    final pool = [for (int i = 1; i <= 20; i++) film(i)];
    final d = daySeed(DateTime(2026, 12, 25, 1));
    expect(d, daySeed(DateTime(2026, 12, 25, 23)));
    expect(daySeed(DateTime(2026, 12, 26)), d + 1);
    final p = pickOfTheDay(pool, d, (_) => false)!;
    expect(pickOfTheDay(pool, d, (_) => false)!.id, p.id);
    expect(pickOfTheDay(pool, d + 1, (_) => false)!.id, isNot(p.id));
    expect(pickOfTheDay(pool, d, (m) => m.id == p.id)!.id, isNot(p.id));
    expect(pickOfTheDay(pool, d, (_) => true), isNull);
  });

  test('rating prompt waits for a second day and five good moments', () async {
    final prefs = await SharedPreferences.getInstance();
    var now = DateTime(2026, 12, 25);
    final r = ReviewPrompter(prefs, now: () => now);
    for (int i = 0; i < 6; i++) {
      await r.good();
    }
    expect(r.due, isFalse);
    now = DateTime(2026, 12, 26);
    expect(r.due, isTrue);
    await r.askIfDue();
    expect(r.due, isFalse);
    for (int i = 0; i < 6; i++) {
      await r.good();
    }
    expect(r.due, isFalse);
    now = DateTime(2027, 4, 1);
    expect(r.due, isTrue);
  });

  test('language follows the phone, English otherwise', () {
    expect(SettingsState.supportedLanguage(const [Locale('tr', 'TR')]), 'tr');
    expect(SettingsState.supportedLanguage(const [Locale('ja'), Locale('de')]), 'de');
    expect(SettingsState.supportedLanguage(const [Locale('ja')]), 'en');
  });

  test('share texts and complete translations', () {
    final m = film(603, title: 'The Matrix', date: '1999-03-31');
    expect(shareTitleText(const S('en'), m), contains('The Matrix (1999)'));
    expect(shareTitleText(const S('en'), m), contains('themoviedb.org/movie/603'));
    expect(shareListText(const S('tr'), [for (int i = 0; i < 30; i++) film(i)]), contains('+5'));
    for (final t in [stringsAr, stringsDe, stringsEs, stringsFr, stringsTr]) {
      for (final k in ['tonight_title', 'rate_hint', 'roulette_title', 'share', 'about_h7', 'sort_added']) {
        expect(t[k], isNotNull);
        expect(stringsEn[k], isNotNull);
      }
    }
  });
}
