import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/city.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/services/weather_share_service.dart';

void main() {
  test('Zdieľaná správa rešpektuje jednotky a označí údaje z cache', () {
    final weather = WeatherData.fromJson({
      'current': {'time': '2026-12-08T10:00', 'temperature_2m': 0, 'weather_code': 3},
      'daily': {'time': ['2026-12-08', '2026-12-09'],
        'temperature_2m_min': [0, -5], 'temperature_2m_max': [5, 5],
        'precipitation_probability_max': [0, 70]},
    });
    final cached = CachedWeather(weather, DateTime(2026, 12, 8, 10));
    final text = weatherShareText(defaultCities.first, cached, fahrenheit: true, offline: true);
    expect(text, contains('Trnava'));
    expect(text, contains('32°F'));
    expect(text, contains('Posledné známe údaje'));
    expect(text, contains('23°F / 41°F'));
    expect(text, contains('Open-Meteo'));
  });
}
