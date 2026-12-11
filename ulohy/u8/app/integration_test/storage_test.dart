import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:weather_app/database/app_database.dart';
import 'package:weather_app/models/city.dart';
import 'package:weather_app/models/temperature_sample.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/repositories/sqlite_city_repository.dart';
import 'package:weather_app/repositories/temperature_history.dart';
import 'package:weather_app/repositories/weather_cache.dart';

void main() {
  // Inicializuje integračné testy pre prácu so skutočným natívnym SQLite pluginom.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Overuje trvalosť miest, cache a histórie po zatvorení a znovuotvorení databázy.
  testWidgets('SQLite persists cities, cache and history; deletion cascades', (tester) async {
    final path = p.join(await getDatabasesPath(), 'weather_test_${DateTime.now().microsecondsSinceEpoch}.db');
    var db = await openAppDatabase(databasePath: path);
    // Po teste zatvorí a odstráni samostatný testovací súbor, nie databázu aplikácie.
    addTearDown(() async { if (db.isOpen) await db.close(); await deleteDatabase(path); });
    var cities = SqliteCityRepository(db);
    final initial = await cities.getAll();
    expect(initial.length, 3);
    final city = await cities.add(const City(name: 'Test', region: '', latitude: 48, longitude: 18));
    await cities.saveOrder([city, ...initial]);
    final now = DateTime.now();
    final data = WeatherData.fromJson({'current': {'time': '2026-12-01T12:00', 'temperature_2m': 4.5}});
    await SqliteWeatherCache(db).save(city.id!, CachedWeather(data, now));
    await SqliteTemperatureHistory(db).record(city.id!, TemperatureSample(now, 4.5));
    await db.close();
    db = await openAppDatabase(databasePath: path);
    cities = SqliteCityRepository(db);
    expect((await cities.getAll()).first.id, city.id);
    expect((await SqliteWeatherCache(db).loadAll())[city.id]!.weather.temperature, 4.5);
    expect((await SqliteTemperatureHistory(db).load(city.id!)).single.celsius, 4.5);
    // Po vymazaní mesta musia cudzie kľúče odstrániť aj jeho cache a históriu.
    await cities.remove(city);
    expect((await SqliteWeatherCache(db).loadAll()).containsKey(city.id), isFalse);
    expect(await SqliteTemperatureHistory(db).load(city.id!), isEmpty);
  });

  // Overuje migráciu pôvodnej databázy na novú schému bez straty uloženého mesta.
  testWidgets('migration from database v1 preserves user cities', (tester) async {
    final path = p.join(await getDatabasesPath(), 'weather_migration_${DateTime.now().microsecondsSinceEpoch}.db');
    var db = await openDatabase(path, version: 1, onCreate: (db, _) async {
      await db.execute('''CREATE TABLE cities (id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, region TEXT NOT NULL, latitude REAL NOT NULL, longitude REAL NOT NULL, position INTEGER NOT NULL)''');
      await db.insert('cities', {...defaultCities.first.toMap(), 'position': 0});
    });
    // Po teste zatvorí a odstráni samostatný testovací súbor, nie databázu aplikácie.
    addTearDown(() async { if (db.isOpen) await db.close(); await deleteDatabase(path); });
    await db.close();
    db = await openAppDatabase(databasePath: path);
    expect(await db.getVersion(), 3);
    expect((await SqliteCityRepository(db).getAll()).single.name, 'Trnava');
    expect(await SqliteWeatherCache(db).loadAll(), isEmpty);
    expect(await SqliteTemperatureHistory(db).load(1), isEmpty);
  });
}
