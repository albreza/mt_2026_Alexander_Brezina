import 'package:shared_preferences/shared_preferences.dart';
import '../models/settings.dart';

// Servisná vrstva pre malé trvalé nastavenia cez SharedPreferencesAsync.
class SettingsStore {
  final _prefs = SharedPreferencesAsync();
  // Načíta uložené hodnoty; ak chýbajú alebo interval nie je podporovaný, použije predvolené.
  Future<Settings> load() async {
    final interval = await _prefs.getInt('refresh_every') ?? 60;
    return Settings(fahrenheit: await _prefs.getBool('fahrenheit') ?? false,
      refreshEvery: Settings.intervals.contains(interval) ? interval : 60,
      dark: await _prefs.getBool('dark_mode') ?? false,
      alerts: await _prefs.getBool('weather_alerts') ?? false,
      shakeRefresh: await _prefs.getBool('shake_refresh') ?? false);
  }
  // Asynchrónne uloží jednotky, interval obnovy a tmavý režim pod samostatné kľúče.
  Future<void> save(Settings value) async {
    await _prefs.setBool('fahrenheit', value.fahrenheit);
    await _prefs.setInt('refresh_every', value.refreshEvery);
    await _prefs.setBool('dark_mode', value.dark);
    await _prefs.setBool('weather_alerts', value.alerts);
    await _prefs.setBool('shake_refresh', value.shakeRefresh);
  }

  // Uloženie dňa, aby sa upozornenie neopakovalo pri každej obnove ani po reštarte.
  Future<String?> lastAlertDay() => _prefs.getString('last_alert_day');
  Future<void> saveAlertDay(String day) => _prefs.setString('last_alert_day', day);
}
