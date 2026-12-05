import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../models/weather.dart';

// Rozhranie pre čítanie a ukladanie posledných úspešných odpovedí API.
abstract interface class WeatherCache {
  Future<Map<int, CachedWeather>> loadAll();
  Future<void> save(int cityId, CachedWeather data);
}

// Implementácia cache v SQLite. Na rozdiel od histórie uchováva iba poslednú predpoveď pre mesto.
class SqliteWeatherCache implements WeatherCache {
  SqliteWeatherCache(this._db);
  final Database _db;

  @override
  // Načíta JSON a čas z databázy a vytvorí mapu podľa ID miest.
  Future<Map<int, CachedWeather>> loadAll() async {
    final rows = await _db.query('weather_cache');
    final result = <int, CachedWeather>{};
    for (final row in rows) {
      try {
        final weather = WeatherData.fromJson(jsonDecode(row['json'] as String) as Map<String, dynamic>);
        result[row['city_id'] as int] = CachedWeather(weather,
          DateTime.fromMillisecondsSinceEpoch(row['fetched_at'] as int));
      } catch (_) {
        // Poškodený alebo nekompatibilný záznam nesmie zabrániť načítaniu ostatných miest.
      }
    }
    return result;
  }

  @override
  // Uloží predpoveď a čas stiahnutia; existujúci záznam rovnakého mesta nahradí.
  Future<void> save(int cityId, CachedWeather data) async {
    await _db.insert('weather_cache', {
      'city_id': cityId, 'json': jsonEncode(data.weather.toJson()),
      'fetched_at': data.fetchedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
