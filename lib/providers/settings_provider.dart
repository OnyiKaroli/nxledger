import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

class SettingsNotifier extends StateNotifier<SettingsState> {
  final SharedPreferences _prefs;

  SettingsNotifier(this._prefs)
      : super(SettingsState(
          isDarkMode: _prefs.getBool('isDarkMode') ?? false,
          currency: _prefs.getString('currency') ?? 'KSh',
          currencyName: _prefs.getString('currencyName') ?? 'Kenyan Shilling',
        ));

  void toggleDarkMode(bool value) {
    state = state.copyWith(isDarkMode: value);
    _prefs.setBool('isDarkMode', value);
  }

  void setCurrency(String symbol, String name) {
    state = state.copyWith(currency: symbol, currencyName: name);
    _prefs.setString('currency', symbol);
    _prefs.setString('currencyName', name);
  }
}

class SettingsState {
  final bool isDarkMode;
  final String currency;
  final String currencyName;

  SettingsState({
    required this.isDarkMode,
    required this.currency,
    required this.currencyName,
  });

  SettingsState copyWith({
    bool? isDarkMode,
    String? currency,
    String? currencyName,
  }) {
    return SettingsState(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      currency: currency ?? this.currency,
      currencyName: currencyName ?? this.currencyName,
    );
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsNotifier(prefs);
});
