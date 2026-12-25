import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks for a Google Play rating at a calm, happy moment – never at start,
/// never on the first day and at most once in [_pauseDays] days.
class ReviewPrompter {
  ReviewPrompter(this._prefs, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const int _needMoments = 5;
  static const int _pauseDays = 75;

  final SharedPreferences _prefs;
  final DateTime Function() _now;

  static int _dayOf(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  /// Counts one good moment (title saved, title rated…).
  Future<void> good() async {
    final today = _dayOf(_now());
    if (_prefs.getInt('rv_first') == null) await _prefs.setInt('rv_first', today);
    await _prefs.setInt('rv_good', (_prefs.getInt('rv_good') ?? 0) + 1);
  }

  bool get due {
    final today = _dayOf(_now());
    final first = _prefs.getInt('rv_first');
    final asked = _prefs.getInt('rv_asked');
    return first != null &&
        today > first &&
        (_prefs.getInt('rv_good') ?? 0) >= _needMoments &&
        (asked == null || today - asked >= _pauseDays);
  }

  Future<void> askIfDue() async {
    if (!due) return;
    await _prefs.setInt('rv_asked', _dayOf(_now()));
    await _prefs.setInt('rv_good', 0);
    try {
      final r = InAppReview.instance;
      if (await r.isAvailable()) await r.requestReview();
    } catch (_) {
      // No Play Store on the device: nothing to do.
    }
  }

  static Future<void> openStore() async {
    try {
      await InAppReview.instance.openStoreListing();
    } catch (_) {}
  }
}
