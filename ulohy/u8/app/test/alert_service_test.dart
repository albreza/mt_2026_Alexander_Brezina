import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/city.dart';
import 'package:weather_app/models/settings.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/models/weather_alert.dart';
import 'package:weather_app/services/alert_service.dart';
import 'package:weather_app/services/notification_service.dart';

class FakeNotifier implements AlertNotifier {
  final batches = <List<WeatherAlert>>[];
  bool allowed = true;
  @override
  Future<bool> requestPermission() async => allowed;
  @override
  Future<bool> show(List<WeatherAlert> alerts) async {
    if (!allowed) return false;
    batches.add(alerts);
    return true;
  }
}

DayWeather tomorrow(double? min, int? rain) =>
    DayWeather('2026-12-09', min, 5, 3, rain, null, null);

WeatherData forecast(double min, int rain) => WeatherData.fromJson({
  'current': {'time': '2026-12-08T10:00', 'temperature_2m': 2},
  'daily': {'time': ['2026-12-08', '2026-12-09'],
    'temperature_2m_min': [1, min], 'precipitation_probability_max': [10, rain]},
});

void main() {
  final city = defaultCities.first;
  // Hranice sú podľa zadania: mráz pod 0 °C, dážď od 70 % vrátane.
  test('Pravidlo pre mráz, dážď, hraničné a chýbajúce hodnoty', () {
    expect(alertFor(city, tomorrow(-0.1, 80))?.text, startsWith('Mráz'));
    expect(alertFor(city, tomorrow(0, 70))?.text, 'Dážď zajtra: 70 %');
    expect(alertFor(city, tomorrow(0, 69)), isNull);
    expect(alertFor(city, tomorrow(null, null)), isNull);
    expect(alertFor(city, tomorrow(-10, 0), fahrenheit: true)?.text, contains('14°F'));
  });

  test('Jedna spoločná notifikácia za deň aj po novej inštancii služby', () async {
    String? lastDay;
    var now = DateTime(2026, 12, 8);
    final notifier = FakeNotifier();
    AlertService makeService() => AlertService(notifier: notifier,
      readLastDay: () async => lastDay,
      writeLastDay: (day) async { lastDay = day; }, now: () => now);
    final forecasts = {city: forecast(-2, 0), defaultCities.last: forecast(2, 90)};
    final service = makeService();
    await Future.wait([
      service.check(forecasts, enabled: () => true, fahrenheit: false),
      service.check(forecasts, enabled: () => true, fahrenheit: false),
    ]);
    await makeService().check(forecasts, enabled: () => true, fahrenheit: false);
    expect(notifier.batches.length, 1);
    expect(notifier.batches.single.length, 2);
    expect(lastDay, '2026-12-08');
    now = DateTime(2026, 12, 9);
    await makeService().check(forecasts, enabled: () => true, fahrenheit: false);
    expect(notifier.batches.length, 2);
  });

  test('Vypnuté nastavenie, zamietnuté povolenie a bezpečné počasie neoznačia deň', () async {
    String? lastDay;
    final notifier = FakeNotifier()..allowed = false;
    final service = AlertService(notifier: notifier, readLastDay: () async => lastDay,
      writeLastDay: (day) async { lastDay = day; });
    await service.check({city: forecast(-1, 0)}, enabled: () => true, fahrenheit: false);
    notifier.allowed = true;
    await service.check({city: forecast(-1, 0)}, enabled: () => false, fahrenheit: false);
    await service.check({city: forecast(1, 0)}, enabled: () => true, fahrenheit: false);
    expect(lastDay, isNull);
    expect(notifier.batches, isEmpty);
  });

  test('Nastavenie notifikácií sa zachová pri zmene iných hodnôt', () {
    expect(const Settings().alerts, isFalse);
    expect(const Settings(alerts: true).copyWith(dark: true).alerts, isTrue);
  });
}
