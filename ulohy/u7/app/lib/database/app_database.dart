import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/city.dart';

// Otvorí alebo vytvorí súbor SQLite. Voliteľná cesta umožňuje používať samostatnú databázu v testoch.
Future<Database> openAppDatabase({String? databasePath}) async {
  final path = databasePath ?? p.join(await getDatabasesPath(), 'weather.db');
  return openDatabase(path, version: 1,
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
    },
  );
}
