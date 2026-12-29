import 'package:flutter/foundation.dart';
import 'package:islam_app/domain/sealed/high_latitude_method.dart';
import 'package:islam_app/domain/usecase/pray_country_setting_usecase.dart';
import 'package:islam_app/my_app/locator.dart';
import 'package:preferences/preferences.dart';

/// The calculation method, the Asr school and the high latitude rule follow the
/// country the user is in, except the ones the user chose by hand.
class CountryPraySettingsUseCase {
  static const _keys = [
    (
      value: DatabaseFieldPrayCalculationConstant.selectedCalculationMethod,
      byHand:
          DatabaseFieldPrayCalculationConstant.calculationMethodChosenByHand,
    ),
    (
      value: DatabaseFieldPrayCalculationConstant.selectedMadhab,
      byHand: DatabaseFieldPrayCalculationConstant.madhabChosenByHand,
    ),
    (
      value: DatabaseFieldPrayCalculationConstant.selectedHighLatitude,
      byHand: DatabaseFieldPrayCalculationConstant.highLatitudeChosenByHand,
    ),
  ];

  /// Countries older versions had no settings for, because their code was
  /// missing or wrong in the list: they got the settings of an unknown country.
  static const _unlistedBefore = {'AF', 'IT', 'KM', 'KW', 'XK'};

  static IslamPreferences get _preferences => locator<IslamPreferences>();

  /// Every version wrote the added minutes on Save, and only then.
  static bool get _savedByUser => _preferences
      .getValue(
        key: DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin,
        defaultValue: '',
      )
      .isNotEmpty;

  static String _stored(String key) =>
      _preferences.getValue(key: key, defaultValue: '');

  /// The country's values, in the order of [_keys].
  static List<String> _defaultsFor(String countryCode) {
    final country = PrayCountrySettingUsecase.setupPraySettingByCountryCode(
      countryCode,
    );
    return [
      country.calculationMethod.toString(),
      country.madhab.toString(),
      country.hightLatitudeCaluclationState.toString(),
    ];
  }

  /// «لا أحد» and «منتصف الليل» are one rule: choosing between them is not a
  /// choice.
  static String _sameRule(String value) =>
      value == const PrayHightLatitudeCaluclationState.none().toString()
      ? const PrayHightLatitudeCaluclationState.midnight().toString()
      : value;

  static const _addedMinutes = [
    DatabaseFieldPrayCalculationConstant.selectedTimeFajirMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeSunriseMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeZhurMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeAsrMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeMaghribMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeIshaMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeMidnightMin,
    DatabaseFieldPrayCalculationConstant.selectedTimeLast3thOfNightMin,
  ];

  /// The minutes the user added were for the old place: puts them back to zero
  /// and leaves a mark, so the user is told.
  static Future<void> _clearAddedMinutes() async {
    var cleared = false;
    for (final key in _addedMinutes) {
      if ((int.tryParse(_stored(key)) ?? 0) == 0) continue;
      await _preferences.setValue<String>(key: key, value: '0');
      cleared = true;
    }
    if (cleared) {
      await _preferences.setValue<bool>(
        key: DatabaseFieldPrayCalculationConstant.addedMinutesCleared,
        value: true,
      );
    }
  }

  /// Call after the first start (also after a reset) wrote the country's
  /// values: all three follow the country again.
  static Future<void> followCountry() async {
    for (final key in _keys) {
      await _preferences.remove(key.byHand);
    }
    await _preferences.setValue<String>(
      key: DatabaseFieldPrayCalculationConstant.praySettingsCountryCode,
      value: _stored(DatabaseFieldLocationConstant.selectedCountryCode),
    );
  }

  /// Call with the values about to be saved, before they are saved: the ones
  /// that differ from the stored ones were chosen by hand.
  static Future<void> rememberHandChoices({
    required String calculationMethod,
    required String madhab,
    required String highLatitude,
  }) async {
    final chosen = [calculationMethod, madhab, highLatitude];
    for (var i = 0; i < _keys.length; i++) {
      final stored = _stored(_keys[i].value);
      if (stored.isNotEmpty && _sameRule(stored) != _sameRule(chosen[i])) {
        await _preferences.setValue<bool>(key: _keys[i].byHand, value: true);
      }
    }
  }

  /// Once, on the first run after updating from a version that never changed
  /// these settings after the first start: settings the user never saved get
  /// today's values of the saved country. Returns whether any value changed.
  ///
  /// Only values that version itself gave this country are replaced. Somebody
  /// set up in another country keeps their method.
  static Future<bool> updateFromOlderVersion() async {
    final applied = _preferences.getValue<String?>(
      key: DatabaseFieldPrayCalculationConstant.praySettingsCountryCode,
      defaultValue: null,
    );
    if (applied != null || _savedByUser) return false;
    final code = _stored(
      DatabaseFieldLocationConstant.selectedCountryCode,
    ).toUpperCase();
    if (code.isEmpty) return false;

    final stored = [for (final key in _keys) _stored(key.value)];
    final older = _defaultsFor(_unlistedBefore.contains(code) ? '' : code);
    final current = _defaultsFor(code);
    final update = listEquals(stored, older) && !listEquals(stored, current);
    if (update) {
      for (var i = 0; i < _keys.length; i++) {
        await _preferences.setValue<String>(
          key: _keys[i].value,
          value: current[i],
        );
      }
    }
    await _preferences.setValue<String>(
      key: DatabaseFieldPrayCalculationConstant.praySettingsCountryCode,
      value: code,
    );
    return update;
  }

  /// The user moved from the country [from] to [countryCode].
  static Future<void> moveTo(String countryCode, {required String from}) async {
    // Without a country before, this is no move: the name only arrived now.
    if (from.isNotEmpty) await _clearAddedMinutes();

    // The country the stored values belong to. It is not [from] after a visit
    // to a country the app has no settings for.
    final applied = _preferences.getValue(
      key: DatabaseFieldPrayCalculationConstant.praySettingsCountryCode,
      defaultValue: from,
    );
    await _preferences.setValue<String>(
      key: DatabaseFieldPrayCalculationConstant.praySettingsCountryCode,
      value: applied,
    );

    // A country the app has no settings for: keep what is there.
    final code = countryCode.toUpperCase();
    if (!PrayCountrySettingUsecase.list.any((c) => c.countryCode == code)) {
      return;
    }

    final before = _defaultsFor(applied);
    final after = _defaultsFor(code);
    final savedByUser = _savedByUser;
    for (var i = 0; i < _keys.length; i++) {
      if (_preferences.getValue(key: _keys[i].byHand, defaultValue: false)) {
        continue;
      }
      final stored = _stored(_keys[i].value);
      // Saved by an older version and not the old country's value, so the user
      // picked it: keep it for good.
      if (savedByUser &&
          stored.isNotEmpty &&
          _sameRule(stored) != _sameRule(before[i])) {
        await _preferences.setValue<bool>(key: _keys[i].byHand, value: true);
        continue;
      }
      await _preferences.setValue<String>(key: _keys[i].value, value: after[i]);
    }
    await _preferences.setValue<String>(
      key: DatabaseFieldPrayCalculationConstant.praySettingsCountryCode,
      value: code,
    );
  }
}
