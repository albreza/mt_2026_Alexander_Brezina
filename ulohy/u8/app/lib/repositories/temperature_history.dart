import 'package:sqflite/sqflite.dart';
import '../models/temperature_sample.dart';

// Rozhranie lokálneho rozšírenia pre históriu teplôt.
abstract interface class TemperatureHistory {
  Future<List<TemperatureSample>> load(int cityId);
  Future<void> record(int cityId, TemperatureSample sample);
  Future<void> clear(int cityId);
}

// Ukladá záznamy teplôt oddelene od cache predpovede.
class SqliteTemperatureHistory implements TemperatureHistory {
  SqliteTemperatureHistory(this._db);
  final Database _db;
  static const maxSamples = 200;

  @override
  // Načíta záznamy jedného mesta chronologicky, aby sa dali vykresliť do grafu.
  Future<List<TemperatureSample>> load(int cityId) async {
    final rows = await _db.query('temperature_history', where: 'city_id = ?',
      whereArgs: [cityId], orderBy: 'fetched_at ASC');
    return rows.map((row) => TemperatureSample(
      DateTime.fromMillisecondsSinceEpoch(row['fetched_at'] as int),
      (row['celsius'] as num).toDouble())).toList();
  }

  @override
  // V jednej transakcii uloží novú teplotu a odstráni záznamy nad stanovený limit.
  Future<void> record(int cityId, TemperatureSample sample) => _db.transaction((txn) async {
    await txn.insert('temperature_history', {
      'city_id': cityId, 'fetched_at': sample.fetchedAt.millisecondsSinceEpoch,
      'celsius': sample.celsius,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    // Limit počtu záznamov platí samostatne pre každé mesto.
    await txn.rawDelete('''DELETE FROM temperature_history
      WHERE city_id = ? AND fetched_at NOT IN (
        SELECT fetched_at FROM temperature_history WHERE city_id = ?
        ORDER BY fetched_at DESC LIMIT ?
      )''', [cityId, cityId, maxSamples]);
  });

  @override
  // Vymaže iba históriu zvoleného mesta, nie samotné mesto ani jeho cache.
  Future<void> clear(int cityId) async {
    await _db.delete('temperature_history', where: 'city_id = ?', whereArgs: [cityId]);
  }
}
