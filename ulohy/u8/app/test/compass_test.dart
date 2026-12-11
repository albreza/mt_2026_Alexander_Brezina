import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_app/models/city.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/services/compass_math.dart';
import 'package:weather_app/services/weather_api.dart';

// Vzorové vektory simulujú orientáciu bez fyzického senzora.
void main() {
  test('magnetic heading resolves the four cardinal directions', () {
    const gravity = (0.0, 0.0, 9.81);
    expect(magneticHeading(gravity, (0.0, 30.0, -15.0)), closeTo(0, 0.001));
    expect(magneticHeading(gravity, (-30.0, 0.0, -15.0)), closeTo(90, 0.001));
    expect(magneticHeading(gravity, (0.0, -30.0, -15.0)), closeTo(180, 0.001));
    expect(magneticHeading(gravity, (30.0, 0.0, -15.0)), closeTo(270, 0.001));
    expect(cardinalDirection(315), 'SZ');
    expect(cardinalDirection(360), 'S');
  });

  test('heading compensates tilt and rejects degenerate vectors', () {
    expect(magneticHeading((0.0, 7.0, 7.0), (0.0, 20.0, -20.0)),
      closeTo(0, 0.001));
    expect(magneticHeading((0.0, 0.0, 0.0), (0.0, 30.0, 0.0)), isNull);
    expect(magneticHeading((0.0, 0.0, 9.81), (0.0, 0.0, 30.0)), isNull);
    expect(magneticHeading((0.0, 9.81, 0.0), (0.0, 0.0, 30.0)), isNull);
  });

  test('old cache is accepted and new wind direction survives JSON roundtrip', () {
    final json = <String, dynamic>{'current': <String, dynamic>{
      'time': '2026-12-01T10:15', 'temperature_2m': 5}};
    expect(WeatherData.fromJson(json).windDirection, isNull);
    (json['current'] as Map<String, dynamic>)['wind_direction_10m'] = 270;
    final data = WeatherData.fromJson(json);
    expect(data.windDirection, 270);
    expect(WeatherData.fromJson(jsonDecode(jsonEncode(data.toJson()))
      as Map<String, dynamic>).windDirection, 270);
  });

  test('API requests wind direction', () async {
    final api = WeatherApi(client: MockClient((request) async {
      expect(request.url.queryParameters['current']!.split(','),
        contains('wind_direction_10m'));
      return http.Response('{"current":{"time":"2026-12-01T10:15",'
        '"temperature_2m":5,"wind_direction_10m":90}}', 200);
    }));
    addTearDown(api.close);
    expect((await api.currentWeather(defaultCities.first)).windDirection, 90);
  });
}
