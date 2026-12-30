import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// The clock the Hijri calendar shows its days in.
///
/// - A country picked from the list keeps the clock of its city, wherever the
///   phone is. Otherwise it is the phone's clock.
/// - Each day gets its own UTC difference, so a clock change is followed.
/// - A time difference picked by hand in the settings is used for every day.
class CalendarClock {
  CalendarClock({DateTime Function()? now, Duration Function(DateTime)? offsetAt})
    : _now = now ?? DateTime.now,
      _phoneOffsetAt = offsetAt ?? ((time) => time.toLocal().timeZoneOffset);

  final DateTime Function() _now;

  /// The phone's UTC difference at a given moment.
  final Duration Function(DateTime) _phoneOffsetAt;

  /// Morocco left GMT+1 on 20 September 2026. The time zone data inside the app
  /// is older than that.
  static final DateTime _moroccoOnGmtSince = DateTime.utc(2026, 9, 20, 2);

  /// The cities of the country list, by their position, which is what a pick
  /// saves. "Other" in that list is nowhere and has no clock.
  static const List<(double, double, String)> _cities = [
    (34.5553, 69.2075, 'Asia/Kabul'),
    (41.3275, 19.8189, 'Europe/Tirane'),
    (36.7538, 3.0422, 'Africa/Algiers'),
    (40.4093, 49.8671, 'Asia/Baku'),
    (26.2285, 50.5860, 'Asia/Bahrain'),
    (23.8103, 90.4125, 'Asia/Dhaka'),
    (4.9031, 114.9398, 'Asia/Brunei'),
    (12.3686, -1.5276, 'Africa/Ouagadougou'),
    (12.1348, 15.0557, 'Africa/Ndjamena'),
    (-11.7172, 43.2473, 'Indian/Comoro'),
    (11.5721, 43.1456, 'Africa/Djibouti'),
    (30.0444, 31.2357, 'Africa/Cairo'),
    (13.4549, -16.5790, 'Africa/Banjul'),
    (9.6412, -13.5784, 'Africa/Conakry'),
    (-6.2088, 106.8456, 'Asia/Jakarta'),
    (35.6892, 51.3890, 'Asia/Tehran'),
    (33.3152, 44.3661, 'Asia/Baghdad'),
    (31.9516, 35.9236, 'Asia/Amman'),
    (51.1694, 71.4491, 'Asia/Almaty'),
    (29.3759, 47.9774, 'Asia/Kuwait'),
    (42.8746, 74.5698, 'Asia/Bishkek'),
    (33.8938, 35.5018, 'Asia/Beirut'),
    (32.8872, 13.1913, 'Africa/Tripoli'),
    (3.1390, 101.6869, 'Asia/Kuala_Lumpur'),
    (4.1755, 73.5093, 'Indian/Maldives'),
    (12.6392, -8.0029, 'Africa/Bamako'),
    (18.0735, -15.9582, 'Africa/Nouakchott'),
    (33.5731, -7.5898, 'Africa/Casablanca'),
    (9.0579, 7.4951, 'Africa/Lagos'),
    (23.5859, 58.4059, 'Asia/Muscat'),
    (33.6844, 73.0479, 'Asia/Karachi'),
    (31.7683, 35.2137, 'Asia/Hebron'),
    (25.2760, 51.5200, 'Asia/Qatar'),
    (24.7136, 46.6753, 'Asia/Riyadh'),
    (14.7167, -17.4677, 'Africa/Dakar'),
    (2.0469, 45.3182, 'Africa/Mogadishu'),
    (15.5007, 32.5599, 'Africa/Khartoum'),
    (33.5138, 36.2765, 'Asia/Damascus'),
    (38.5598, 68.7870, 'Asia/Dushanbe'),
    (36.8065, 10.1815, 'Africa/Tunis'),
    (39.9334, 32.8597, 'Europe/Istanbul'),
    (37.9601, 58.3261, 'Asia/Ashgabat'),
    (24.4539, 54.3773, 'Asia/Dubai'),
    (41.2995, 69.2401, 'Asia/Tashkent'),
    (15.3694, 44.1910, 'Asia/Aden'),
  ];

  /// The time zone of the listed city at this position, or null.
  static String? zoneOfCity(double latitude, double longitude) {
    for (final (cityLatitude, cityLongitude, zone) in _cities) {
      if ((cityLatitude - latitude).abs() < 0.0001 &&
          (cityLongitude - longitude).abs() < 0.0001) {
        return zone;
      }
    }
    return null;
  }

  static IslamPreferences get _preferences => locator<IslamPreferences>();

  String? get _pickedCityZone {
    if (!SetupUserSettingUseCase.isLocationPickedByHand()) return null;
    return zoneOfCity(
      _preferences.getValue<double>(
        key: DatabaseFieldLocationConstant.selectedLat,
        defaultValue: 0,
      ),
      _preferences.getValue<double>(
        key: DatabaseFieldLocationConstant.selectedLong,
        defaultValue: 0,
      ),
    );
  }

  Duration _cityOffsetAt(String zone, DateTime moment) {
    if (zone == 'Africa/Casablanca' && !moment.isBefore(_moroccoOnGmtSince)) {
      return Duration.zero;
    }
    if (!tz.timeZoneDatabase.isInitialized) tz_data.initializeTimeZones();
    return Duration(
      milliseconds: tz
          .getLocation(zone)
          .timeZone(moment.millisecondsSinceEpoch)
          .offset,
    );
  }

  /// The saved UTC difference, if the user picked it in the settings.
  ///
  /// The first setup saves the phone's difference of that day, which is out of
  /// date after a clock change. So a saved difference that the phone or the
  /// picked city has now, in January or in July is the app's own.
  Duration? get _offsetPickedByHand {
    final hours = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour,
      defaultValue: '',
    );
    if (hours.isEmpty) return null;
    final minutes = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin,
      defaultValue: '',
    );
    final saved = Duration(
      hours: int.tryParse(hours) ?? 0,
      minutes: int.tryParse(minutes) ?? 0,
    );

    final now = _now();
    final city = _pickedCityZone;
    for (final moment in [
      now,
      DateTime(now.year, 1, 15),
      DateTime(now.year, 7, 15),
    ]) {
      if (saved == _phoneOffsetAt(moment)) return null;
      if (city != null && saved == _cityOffsetAt(city, moment)) return null;
    }
    return saved;
  }

  /// The UTC difference to calculate [day] with.
  Duration offsetOn(DateTime day) {
    final picked = _offsetPickedByHand;
    if (picked != null) return picked;

    // Noon: clocks change at night, before the day's first prayer or after its
    // last.
    final noon = DateTime.utc(day.year, day.month, day.day, 12);
    final city = _pickedCityZone;
    return city == null ? _phoneOffsetAt(noon) : _cityOffsetAt(city, noon);
  }

  /// What a clock at the place shows now. Its date is the place's "today".
  DateTime now() {
    final moment = _now();
    final city = _offsetPickedByHand == null ? _pickedCityZone : null;
    return city == null
        ? moment.toLocal()
        : moment.toUtc().add(_cityOffsetAt(city, moment));
  }
}
