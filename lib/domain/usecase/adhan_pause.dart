import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';

/// «Off for today» and «off for one week», saved as the moment they were turned
/// on, by the phone's clock.
///
/// A pause holds for whole calendar days, starting with that day. It is only
/// forgotten once all of them have passed, so planning a later day never ends
/// it early.
class AdhanPause {
  const AdhanPause._(this.key, this.days);

  static const AdhanPause today = AdhanPause._(
    LocalNotificationConstant.disableAllForTodayDate,
    1,
  );

  static const AdhanPause week = AdhanPause._(
    LocalNotificationConstant.disableAllForWeekDate,
    7,
  );

  /// Where the start is saved.
  final String key;

  /// How many days it holds, the first one included.
  final int days;

  /// The saved start of a pause that still runs on [now], or "" when there is
  /// none. A pause that is over is removed.
  Future<String> running(DateTime now) async {
    final preferences = locator<IslamPreferences>();
    final String saved = preferences.getValue(key: key, defaultValue: '');
    if (saved.isEmpty) return '';

    final start = DateTime.tryParse(saved);
    if (start != null && _daysBetween(start, now) < days) return saved;

    await preferences.setValue<String>(key: key, value: '');
    return '';
  }

  /// Whether the pause that started at [start] holds on [day]. False for "".
  bool covers(String start, DateTime day) {
    final first = DateTime.tryParse(start);
    if (first == null) return false;
    final passed = _daysBetween(first, day);
    return passed >= 0 && passed < days;
  }

  /// Calendar days, so that a clock change never shortens or lengthens one.
  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}
