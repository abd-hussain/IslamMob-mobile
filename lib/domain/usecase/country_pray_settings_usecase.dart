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

  static IslamPreferences get _preferences => locator<IslamPreferences>();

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

  /// Call after the first start (also after a reset) wrote the country's
  /// values: all three follow the country again.
  static Future<void> followCountry() async {
    for (final key in _keys) {
      await _preferences.remove(key.byHand);
    }
    await _preferences.setValue<String>(
      key: DatabaseFieldPrayCalculationConstant.praySettingsCountryCode,
      value: _preferences.getValue(
        key: DatabaseFieldLocationConstant.selectedCountryCode,
        defaultValue: '',
      ),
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
      final stored = _preferences.getValue(
        key: _keys[i].value,
        defaultValue: '',
      );
      if (stored.isNotEmpty && stored != chosen[i]) {
        await _preferences.setValue<bool>(key: _keys[i].byHand, value: true);
      }
    }
  }

  /// The user moved from the country [from] to [countryCode].
  static Future<void> moveTo(String countryCode, {required String from}) async {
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
    for (var i = 0; i < _keys.length; i++) {
      if (_preferences.getValue(key: _keys[i].byHand, defaultValue: false)) {
        continue;
      }
      final stored = _preferences.getValue(
        key: _keys[i].value,
        defaultValue: '',
      );
      // Not the old country's value, so the user picked it: keep it for good.
      if (stored.isNotEmpty && stored != before[i]) {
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
