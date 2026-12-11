// Model jednej hodiny predpovede. Nepovinné hodnoty môžu byť null.
class HourWeather {
  const HourWeather(this.time, this.temperature, this.code, this.rain);
  final String time;
  final double? temperature;
  final int? code;
  final int? rain;
}

// Model dennej predpovede s minimom, maximom, zrážkami a časmi slnka.
class DayWeather {
  const DayWeather(this.date, this.low, this.high, this.code, this.rain,
      this.sunrise, this.sunset);
  final String date;
  final double? low, high;
  final int? code, rain;
  final String? sunrise, sunset;
}

/// API aj lokálne úložisko používajú stupne Celzia. Prepočet na Fahrenheit sa robí až pri zobrazení.
class WeatherData {
  WeatherData._({required this.raw, required this.time, required this.temperature,
    required this.feelsLike, required this.humidity, required this.wind,
    required this.windDirection,
    required this.code, required this.isDay, required this.hourly,
    required this.daily, required this.timezone});
  final Map<String, dynamic> raw;
  final String time, timezone;
  final double temperature;
  final double? feelsLike, wind;
  // Smer, odkiaľ vietor fúka (stupne od geografického severu). Staršia cache ho nemusí obsahovať.
  final double? windDirection;
  final int? humidity, code;
  final bool isDay;
  final List<HourWeather> hourly;
  final List<DayWeather> daily;

  // Pomocné prevody čísel tolerujú aj chýbajúce hodnoty z API.
  static double? _double(Object? value) => (value is num) ? value.toDouble() : null;
  static int? _int(Object? value) => (value is num) ? value.toInt() : null;
  // Bezpečné čítanie hodnoty z poľa API podľa indexu.
  static Object? _at(Map<String, dynamic> map, String key, int index) {
    final list = map[key];
    return list is List && index < list.length ? list[index] : null;
  }

  // Spracuje JSON odpoveď API do dátového modelu, ktorý môže používať rozhranie.
  factory WeatherData.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>?;
    final temperature = _double(current?['temperature_2m']);
    final time = current?['time'];
    // Aktuálna teplota a čas sú povinné, bez nich sa odpoveď nepoužije.
    if (current == null || temperature == null || time is! String || time.length < 16) {
      throw const FormatException('Chýba aktuálne počasie.');
    }
    final hours = json['hourly'] as Map<String, dynamic>? ?? {};
    final days = json['daily'] as Map<String, dynamic>? ?? {};
    final hourlyTimes = hours['time'] as List? ?? [];
    final dailyTimes = days['time'] as List? ?? [];
    // Z hodinových údajov vyberieme najviac 24 hodín, ktoré už nie sú v minulosti.
    final hourly = <HourWeather>[];
    for (var i = 0; i < hourlyTimes.length; i++) {
      final t = hourlyTimes[i];
      if (t is! String || t.compareTo(time) < 0) continue;
      hourly.add(HourWeather(t, _double(_at(hours, 'temperature_2m', i)),
        _int(_at(hours, 'weather_code', i)), _int(_at(hours, 'precipitation_probability', i))));
      if (hourly.length == 24) break;
    }
    // Z denných údajov vytvoríme predpoveď najviac na sedem dní.
    final daily = <DayWeather>[];
    for (var i = 0; i < dailyTimes.length && i < 7; i++) {
      final t = dailyTimes[i];
      if (t is! String) continue;
      daily.add(DayWeather(t, _double(_at(days, 'temperature_2m_min', i)),
        _double(_at(days, 'temperature_2m_max', i)), _int(_at(days, 'weather_code', i)),
        _int(_at(days, 'precipitation_probability_max', i)),
        _at(days, 'sunrise', i) as String?, _at(days, 'sunset', i) as String?));
    }
    return WeatherData._(raw: json, time: time, temperature: temperature,
      feelsLike: _double(current['apparent_temperature']),
      humidity: _int(current['relative_humidity_2m']), wind: _double(current['wind_speed_10m']),
      windDirection: _double(current['wind_direction_10m']),
      code: _int(current['weather_code']), isDay: current['is_day'] != 0,
      hourly: List.unmodifiable(hourly), daily: List.unmodifiable(daily),
      timezone: json['timezone'] as String? ?? '');
  }

  // Zachovaný pôvodný JSON umožňuje opätovné načítanie rovnakým parserom.
  Map<String, dynamic> toJson() => raw;
}

// Predpoveď spolu s časom, kedy ju aplikácia stiahla.
class CachedWeather {
  const CachedWeather(this.weather, this.fetchedAt);
  final WeatherData weather;
  final DateTime fetchedAt;
}
