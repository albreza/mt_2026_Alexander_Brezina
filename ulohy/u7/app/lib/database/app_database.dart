import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/city.dart';

// Otvorí alebo vytvorí súbor SQLite. Voliteľná cesta umožňuje používať samostatnú databázu v testoch.
Future<Database> openAppDatabase({String? databasePath}) async {
  final path = databasePath ?? p.join(await getDatabasesPath(), 'weather.db');
  return openDatabase(path, version: 3,
    // Zapne kontrolu cudzích kľúčov, vrátane kaskádového mazania závislých údajov.
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    // Pri vytvorení novej databázy vytvorí tabuľky a vloží predvolené mestá.
    onCreate: (db, version) async {
      await db.execute('''CREATE TABLE cities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, region TEXT NOT NULL,
        latitude REAL NOT NULL, longitude REAL NOT NULL,
        position INTEGER NOT NULL
      )''');
      // Predvolené mestá vloží naraz a uloží ich počiatočné poradie.
      final batch = db.batch();
      for (var i = 0; i < defaultCities.length; i++) {
        batch.insert('cities', {...defaultCities[i].toMap(), 'position': i});
      }
      await batch.commit(noResult: true);
      await _createCache(db);
      await _createHistory(db);
    },
    // Migrácia doplní chýbajúce tabuľky pri zvýšení verzie bez vymazania existujúcich miest.
    onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) await _createCache(db);
      if (oldVersion < 3) await _createHistory(db);
    },
  );
}

// Cache uchováva jeden JSON záznam pre každé mesto a čas jeho stiahnutia v milisekundách.
Future<void> _createCache(Database db) => db.execute('''CREATE TABLE weather_cache (
  city_id INTEGER PRIMARY KEY REFERENCES cities(id) ON DELETE CASCADE,
  json TEXT NOT NULL, fetched_at INTEGER NOT NULL
)''');

// História uchováva viac teplôt pre jedno mesto. Kombinácia ID mesta a času tvorí primárny kľúč.
Future<void> _createHistory(Database db) => db.execute('''CREATE TABLE temperature_history (
  city_id INTEGER NOT NULL REFERENCES cities(id) ON DELETE CASCADE,
  fetched_at INTEGER NOT NULL, celsius REAL NOT NULL,
  PRIMARY KEY(city_id, fetched_at)
)''');
