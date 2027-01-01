import 'package:islam_app/domain/usecase/setup_user_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// The clock of the saved place, which prayer times are shown in.
///
/// - A country picked from the list keeps the clock of its city, wherever the
///   phone is.
/// - Otherwise the phone's clock, while it is in the time zone of the saved
///   place.
/// - A time difference picked by hand, or a phone that changed its time zone
///   without saying where it is: the saved difference, as it is.
///
/// "Wall time" is what a clock at the place shows. It is held in a [DateTime]
/// marked as UTC, the way the prayer times are calculated.
class PlaceClock {
  PlaceClock({DateTime Function()? now, Duration Function(DateTime)? offsetAt})
    : _now = now ?? DateTime.now,
      _offsetAt = offsetAt ?? ((time) => time.toLocal().timeZoneOffset);

  /// The one the app registered, so that tests can replace it.
  // ignore: prefer_constructors_over_static_methods
  static PlaceClock get current => locator.isRegistered<PlaceClock>()
      ? locator<PlaceClock>()
      : PlaceClock();

  final DateTime Function() _now;

  /// The phone's UTC difference at a given moment.
  final Duration Function(DateTime) _offsetAt;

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

  /// The time zone of the city picked from the list, or null when the place
  /// wasn't picked there.
  String? get pickedCityZone {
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

  /// The UTC difference in [zone] at [moment].
  Duration zoneOffset(String zone, DateTime moment) {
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

  /// The difference the app takes by itself around [moment]: the picked city's,
  /// else the phone's.
  Duration automaticOffset(DateTime moment) {
    final city = pickedCityZone;
    return city == null ? _offsetAt(moment) : zoneOffset(city, moment);
  }

  /// The saved UTC difference, or null before the first setup.
  Duration? get savedOffset {
    final hours = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCHour,
      defaultValue: '',
    );
    if (hours.isEmpty) return null;
    final minutes = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.selectedDifferenceWithUTCMin,
      defaultValue: '',
    );
    return Duration(
      hours: int.tryParse(hours) ?? 0,
      minutes: int.tryParse(minutes) ?? 0,
    );
  }

  /// The difference the app itself took last, from the phone or the city.
  int? get lastAutomaticMinutes => _preferences.getValue<int?>(
    key: DatabaseFieldPrayCalculationConstant.lastDeviceUtcOffsetMinutes,
    defaultValue: null,
  );

  /// Whether [offsetAt] gives [saved] now, in January or in July.
  bool _hasInSomeSeason(
    Duration saved,
    Duration Function(DateTime) offsetAt,
  ) {
    final now = _now();
    return [
      now,
      DateTime(now.year, 1, 15),
      DateTime(now.year, 7, 15),
    ].any((moment) => offsetAt(moment) == saved);
  }

  /// Whether the saved difference was picked by the user in the settings.
  bool get offsetPickedByHand {
    final saved = savedOffset;
    if (saved == null) return false;
    final last = lastAutomaticMinutes;
    if (last != null) return saved.inMinutes != last;

    // Version 2.1.0 recorded nothing. In a picked city, a difference that
    // neither the phone nor the city has in any season was picked by hand.
    final city = pickedCityZone;
    return city != null &&
        !_hasInSomeSeason(saved, _offsetAt) &&
        !_hasInSomeSeason(saved, (moment) => zoneOffset(city, moment));
  }

  /// The Arab places that still change their clocks, by country code.
  static const Map<String, String> _summerTimeZones = {
    'EG': 'Africa/Cairo',
    'LB': 'Asia/Beirut',
    'PS': 'Asia/Hebron',
    'IL': 'Asia/Jerusalem',
  };

  /// The Arab countries, and those of the country list, that keep one clock all
  /// year, by country code.
  static const Set<String> _oneClockCountries = {
    'AE', 'BH', 'DJ', 'DZ', 'IQ', 'JO', 'KM', 'KW', 'LY', 'MA', //
    'MR', 'OM', 'QA', 'SA', 'SD', 'SO', 'SY', 'TN', 'YE',
    'AF', 'AZ', 'BD', 'BF', 'BN', 'GM', 'GN', 'ID', 'IR', 'KG', 'KZ', //
    'ML', 'MV', 'MY', 'NG', 'PK', 'SN', 'TD', 'TJ', 'TM', 'TR', 'UZ',
  };

  /// For settings with no time zone recorded (version 2.1.0): whether the phone
  /// is still on the clock [saved] was taken from.
  ///
  /// It is when the phone has that difference now. It is also when the phone had
  /// it in the other season and the saved country may change its clock: the
  /// setup was before the change. Where the country's time zone is known, the
  /// phone must change as it does. A phone that changes its clock while the
  /// country doesn't has travelled, so the saved difference stays.
  bool phoneStillMatches(Duration saved) {
    final now = _now();
    if (saved == _offsetAt(now)) return true;
    if (!_hasInSomeSeason(saved, _offsetAt)) return false;

    final code = _preferences.getValue(
      key: DatabaseFieldLocationConstant.selectedCountryCode,
      defaultValue: '',
    );
    final zone = _summerTimeZones[code];
    if (zone == null) return !_oneClockCountries.contains(code);
    return SetupUserSettingUseCase.zoneOffsets(now.year, _offsetAt) ==
        SetupUserSettingUseCase.zoneOffsets(
          now.year,
          (day) => zoneOffset(zone, day),
        );
  }

  /// The UTC difference of the place around [moment], when the app knows the
  /// rules it follows. Null when only the saved number is left.
  Duration? _knownOffset(DateTime moment) {
    final saved = savedOffset;
    if (offsetPickedByHand) return null;

    final city = pickedCityZone;
    if (city != null) return zoneOffset(city, moment);

    if (saved == null) return _offsetAt(moment);
    final savedZone = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.placeZoneOffsets,
      defaultValue: '',
    );
    final followsPhone = savedZone.isEmpty
        ? phoneStillMatches(saved)
        : savedZone ==
              SetupUserSettingUseCase.zoneOffsets(_now().year, _offsetAt);
    return followsPhone ? _offsetAt(moment) : null;
  }

  /// The UTC difference to calculate [day] with: that day's own, so a clock
  /// change between now and then is followed.
  Duration offsetOn(DateTime day) =>
      _knownOffset(DateTime.utc(day.year, day.month, day.day, 12)) ??
      savedOffset ??
      _offsetAt(_now());

  /// The wall time of the place at [moment].
  DateTime wallTimeAt(DateTime moment) {
    final city = offsetPickedByHand ? null : pickedCityZone;
    if (city != null) return moment.toUtc().add(zoneOffset(city, moment));

    final phone = moment.toLocal();
    return DateTime.utc(
      phone.year,
      phone.month,
      phone.day,
      phone.hour,
      phone.minute,
      phone.second,
      phone.millisecond,
    );
  }

  /// The real moment now.
  DateTime moment() => _now();

  /// What the phone's own clock shows at [moment], wherever the place is.
  DateTime phoneTimeAt(DateTime moment) =>
      moment.toUtc().add(_offsetAt(moment));

  /// The wall time of the place now. Its date is the place's "today".
  DateTime now() => wallTimeAt(_now());

  /// The real moment a clock at the place shows [wall].
  DateTime momentOf(DateTime wall) {
    final offset = _knownOffset(
      DateTime.utc(wall.year, wall.month, wall.day, 12),
    );
    // Only a number is known: the phone's own clock is what the user goes by.
    if (offset == null) {
      return DateTime(
        wall.year,
        wall.month,
        wall.day,
        wall.hour,
        wall.minute,
        wall.second,
      );
    }
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    ).subtract(offset).toLocal();
  }

  /// How long from now until a clock at the place shows [wall].
  Duration until(DateTime wall) => momentOf(wall).difference(_now());
}
