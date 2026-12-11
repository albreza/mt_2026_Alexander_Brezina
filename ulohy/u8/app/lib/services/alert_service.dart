import '../models/city.dart';
import '../models/weather.dart';
import '../models/weather_alert.dart';
import '../utils/weather_helpers.dart';
import 'notification_service.dart';

// Čisté pravidlo z predpovede na zajtra; mráz má prednosť pred dažďom.
WeatherAlert? alertFor(City city, DayWeather tomorrow, {bool fahrenheit = false}) {
  final low = tomorrow.low;
  if (low != null && low < 0) {
    return WeatherAlert(city.name, 'Mráz zajtra: ${temperature(low, fahrenheit: fahrenheit)}');
  }
  final rain = tomorrow.rain;
  if (rain != null && rain >= 70) {
    return WeatherAlert(city.name, 'Dážď zajtra: $rain %');
  }
  return null;
}

class AlertService {
  AlertService({required this.notifier, required this.readLastDay,
    required this.writeLastDay, DateTime Function()? now}) : _now = now ?? DateTime.now;
  final AlertNotifier notifier;
  final Future<String?> Function() readLastDay;
  final Future<void> Function(String) writeLastDay;
  final DateTime Function() _now;
  bool _checking = false;
  String? _lastShownInSession;

  // Použije už úspešne stiahnutú dennú predpoveď z U7, bez ďalšej HTTP požiadavky.
  // Deň poslednej notifikácie je trvalý; zámok bráni súbežným kontrolám.
  Future<void> check(Map<City, WeatherData> forecasts, {
    required bool Function() enabled, required bool fahrenheit}) async {
    if (_checking || !enabled() || forecasts.isEmpty) return;
    _checking = true;
    try {
      final day = _now().toIso8601String().substring(0, 10);
      if (_lastShownInSession == day || await readLastDay() == day) return;
      final alerts = <WeatherAlert>[];
      for (final entry in forecasts.entries) {
        final days = entry.value.daily;
        if (days.length < 2) continue;
        final alert = alertFor(entry.key, days[1], fahrenheit: fahrenheit);
        if (alert != null) alerts.add(alert);
      }
      if (alerts.isEmpty || !enabled()) return;
      if (await notifier.show(alerts)) {
        _lastShownInSession = day;
        await writeLastDay(day);
      }
    } finally {
      _checking = false;
    }
  }
}
