import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/city.dart';
import '../models/weather.dart';

// Vlastný typ chyby s textom vhodným na zobrazenie používateľovi.
class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

// Servisná vrstva pre komunikáciu s Open-Meteo. Používa HTTP klienta, ktorý sa dá nahradiť pri testovaní.
class WeatherApi {
  WeatherApi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  // Spoločná metóda GET: kontroluje stavový kód, dekóduje UTF-8 a JSON a ošetruje chyby.
  Future<Map<String, dynamic>> _get(Uri uri) async {
    try {
      // Časový limit 12 sekúnd zabráni nekonečnému čakaniu na server.
      final response = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw ApiException('Server odpovedal chybou ${response.statusCode}.');
      }
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic> || json['error'] == true) {
        throw const ApiException('Neplatná odpoveď servera.');
      }
      return json;
    } on TimeoutException {
      throw const ApiException('Server neodpovedá. Skús to znova.');
    } on http.ClientException {
      throw const ApiException('Nepodarilo sa pripojiť. Skontroluj internet.');
    } on FormatException {
      throw const ApiException('Server vrátil neplatné údaje.');
    }
  }

  // Vyhľadá najviac 15 miest podľa názvu cez geokódovacie API.
  Future<List<City>> search(String query) async {
    if (query.trim().length < 2) return [];
    final json = await _get(Uri.https('geocoding-api.open-meteo.com', '/v1/search',
        {'name': query.trim(), 'count': '15', 'language': 'sk', 'format': 'json'}));
    try {
      final results = json['results'] as List? ?? [];
      return results.map((item) => City.fromGeocoding(item as Map<String, dynamic>)).toList();
    } catch (_) {
      throw const ApiException('Výsledky vyhľadávania sa nepodarilo spracovať.');
    }
  }

  // Súradnice mesta použije na získanie aktuálneho počasia aj hodinovej a dennej predpovede.
  Future<WeatherData> currentWeather(City city) async {
    final json = await _get(Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '${city.latitude}', 'longitude': '${city.longitude}',
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m,wind_direction_10m',
      'hourly': 'temperature_2m,weather_code,precipitation_probability',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max',
      'temperature_unit': 'celsius', 'wind_speed_unit': 'kmh',
      'timezone': 'auto', 'forecast_days': '7',
    }));
    try {
      return WeatherData.fromJson(json);
    } catch (_) {
      throw const ApiException('Predpoveď neobsahuje očakávané údaje.');
    }
  }

  // Uvoľní HTTP klienta, keď už ho aplikácia nepotrebuje.
  void close() => _client.close();
}
