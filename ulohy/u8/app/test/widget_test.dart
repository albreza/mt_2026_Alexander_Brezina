import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_app/models/city.dart';
import 'package:weather_app/models/settings.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/repositories/city_repository.dart';
import 'package:weather_app/services/weather_api.dart';
import 'package:weather_app/utils/weather_helpers.dart';

// Pripravená vzorová odpoveď Open-Meteo na testovanie bez skutočného internetového pripojenia.
Map<String, dynamic> fixture() => {
  'timezone': 'Europe/Bratislava',
  'current': {'time': '2026-12-01T10:15', 'temperature_2m': 5.5,
    'apparent_temperature': 3.1, 'relative_humidity_2m': 80, 'weather_code': 3,
    'wind_speed_10m': 12, 'is_day': 1},
  'hourly': {'time': ['2026-12-01T10:00', '2026-12-01T11:00', '2026-12-01T12:00'],
    'temperature_2m': [5, 6, null], 'weather_code': [3, 2, null],
    'precipitation_probability': [0, 20, null]},
  'daily': {'time': ['2026-12-01'], 'temperature_2m_min': [1],
    'temperature_2m_max': [7], 'weather_code': [3], 'precipitation_probability_max': [20],
    'sunrise': ['2026-12-01T07:20'], 'sunset': ['2026-12-01T16:00']},
};

void main() {
  // Overuje formátovanie teplôt, stavov počasia a času.
  test('converts Celsius only in the presentation layer', () {
    expect(temperature(0), '0°C');
    expect(temperature(0, fahrenheit: true), '32°F');
    expect(temperature(-40, fahrenheit: true), '-40°F');
    expect(temperature(null), '—');
    expect(description(95), 'Búrka');
    expect(apiClock('2026-12-01T07:20'), '07:20');
  });

  // Overuje, že úprava nastavení nezmení hodnoty, ktoré neboli zadané.
  test('settings copyWith preserves untouched fields', () {
    const original = Settings();
    final updated = original.copyWith(fahrenheit: true, refreshEvery: 0);
    expect(updated.fahrenheit, isTrue);
    expect(updated.refreshEvery, 0);
    expect(updated.dark, isFalse);
    expect(original.refreshEvery, 60);
  });

  // Overuje spracovanie JSON, vynechanie minulých hodín a podporu chýbajúcich hodnôt.
  test('forecast parsing skips past hours and tolerates null optional values', () {
    final data = WeatherData.fromJson(fixture());
    expect(data.temperature, 5.5);
    expect(data.hourly.length, 2);
    expect(data.hourly.first.time, '2026-12-01T11:00');
    expect(data.hourly.last.temperature, isNull);
    expect(data.daily.first.high, 7);
    expect(WeatherData.fromJson(jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>).temperature, 5.5);
    expect(() => WeatherData.fromJson({}), throwsFormatException);
  });

  // MockClient nahrádza HTTP server; test kontroluje parametre požiadavky aj parser.
  test('API builds a Celsius forecast request and parses the response', () async {
    final api = WeatherApi(client: MockClient((request) async {
      expect(request.url.host, 'api.open-meteo.com');
      expect(request.url.queryParameters['timezone'], 'auto');
      expect(request.url.queryParameters['temperature_unit'], 'celsius');
      expect(request.url.queryParameters['forecast_days'], '7');
      return http.Response(jsonEncode(fixture()), 200);
    }));
    addTearDown(api.close);
    final result = await api.currentWeather(defaultCities.first);
    expect(result.temperature, 5.5);
  });

  // Overuje správne kódovanie diakritiky a prázdny výsledok vyhľadávania.
  test('search correctly encodes accents and handles no results', () async {
    final api = WeatherApi(client: MockClient((request) async {
      expect(request.url.queryParameters['name'], 'Žilina');
      expect(request.url.queryParameters['language'], 'sk');
      return http.Response('{}', 200);
    }));
    addTearDown(api.close);
    expect(await api.search(' Žilina '), isEmpty);
  });

  // Overuje spracovanie chybového HTTP stavového kódu.
  test('API reports HTTP errors', () async {
    final api = WeatherApi(client: MockClient((_) async => http.Response('{}', 503)));
    addTearDown(api.close);
    await expectLater(api.currentWeather(defaultCities.first), throwsA(isA<ApiException>()));
  });

  // Overuje pridelenie ID, zmenu poradia aj odstránenie mesta v pamäťovom repozitári.
  test('in-memory repository adds IDs and maintains order', () async {
    final repo = InMemoryCityRepository(initial: []);
    final a = await repo.add(defaultCities.first);
    final b = await repo.add(defaultCities.last);
    expect(a.id, isNotNull);
    expect(a.id, isNot(b.id));
    await repo.saveOrder([b, a]);
    expect((await repo.getAll()).map((c) => c.id), [b.id, a.id]);
    await repo.remove(b);
    expect((await repo.getAll()).single.id, a.id);
  });
}
