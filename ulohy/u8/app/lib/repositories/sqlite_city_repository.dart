import 'package:sqflite/sqflite.dart';
import '../models/city.dart';
import 'city_repository.dart';

// Dátová vrstva pre trvalé uloženie miest. Používa rovnaké rozhranie ako pamäťová verzia.
class SqliteCityRepository implements CityRepository {
  SqliteCityRepository(this._db);
  final Database _db;

  @override
  // Načíta mestá v používateľskom poradí a prevedie riadky na objekty City.
  Future<List<City>> getAll() async => (await _db.query('cities', orderBy: 'position, id'))
    .map(City.fromMap).toList();

  @override
  // V transakcii určí pozíciu, uloží mesto a vráti ho s databázovým ID.
  Future<City> add(City city) => _db.transaction((txn) async {
    // Použijeme MAX namiesto COUNT, lebo po odstránení mesta môžu v poradí zostať medzery.
    final rows = await txn.rawQuery('SELECT COALESCE(MAX(position), -1) + 1 AS next_position FROM cities');
    final position = rows.first['next_position'] as int;
    final id = await txn.insert('cities', {...city.toMap(), 'position': position});
    return city.copyWith(id: id);
  });

  @override
  // Odstráni mesto podľa ID; hodnotu dosadí bezpečne cez whereArgs.
  Future<void> remove(City city) async {
    await _db.delete('cities', where: 'id = ?', whereArgs: [city.id]);
  }

  @override
  // Celé poradie sa uloží v jednej transakcii. Batch zoskupí jednotlivé aktualizácie.
  Future<void> saveOrder(List<City> cities) => _db.transaction((txn) async {
    final batch = txn.batch();
    for (var i = 0; i < cities.length; i++) {
      batch.update('cities', {'position': i}, where: 'id = ?', whereArgs: [cities[i].id]);
    }
    await batch.commit(noResult: true);
  });
}
