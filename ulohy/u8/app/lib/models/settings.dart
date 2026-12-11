// Nemenný model používateľských nastavení. Interval je v sekundách; nula znamená vypnutie obnovy.
class Settings {
  const Settings({this.fahrenheit = false, this.refreshEvery = 60, this.dark = false, this.alerts = false, this.shakeRefresh = false});
  final bool fahrenheit, dark, alerts, shakeRefresh;
  final int refreshEvery;
  static const intervals = [0, 30, 60, 300];

  // Vytvorí kópiu s upravenými hodnotami, ostatné nastavenia ponechá.
  Settings copyWith({bool? fahrenheit, int? refreshEvery, bool? dark, bool? alerts, bool? shakeRefresh}) => Settings(
    fahrenheit: fahrenheit ?? this.fahrenheit,
    refreshEvery: refreshEvery ?? this.refreshEvery,
    dark: dark ?? this.dark,
    alerts: alerts ?? this.alerts,
    shakeRefresh: shakeRefresh ?? this.shakeRefresh,
  );
}
