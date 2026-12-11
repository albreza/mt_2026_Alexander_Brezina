import '../models/city.dart';

// Rozhranie dátovej vrstvy. Controller nemusí vedieť, či mestá ukladáme v pamäti alebo v SQLite.
abstract interface class CityRepository {
  Future<List<City>> getAll();
  Future<City> add(City city);
  Future<void> remove(City city);
  Future<void> saveOrder(List<City> cities);
}

// Implementácia v operačnej pamäti. Po úplnom reštarte sa zmeny stratia.
class InMemoryCityRepository implements CityRepository {
  InMemoryCityRepository({List<City> initial = defaultCities}) {
    for (final city in initial) {
      _cities.add(city.copyWith(id: _nextId++));
    }
  }
  final _cities = <City>[];
  int _nextId = 1;

  @override
  // Vráti kópiu zoznamu, aby sa interný zoznam nemenil priamo zvonka.
  Future<List<City>> getAll() async => List.of(_cities);
  @override
  // Pridelí mestu jedinečné ID v rámci tejto inštancie repozitára.
  Future<City> add(City city) async {
    final saved = city.copyWith(id: _nextId++);
    _cities.add(saved);
    return saved;
  }
  @override
  // Odstráni mesto podľa ID.
  Future<void> remove(City city) async => _cities.removeWhere((c) => c.id == city.id);
  @override
  // Nahradí interný zoznam novým poradím.
  Future<void> saveOrder(List<City> cities) async {
    _cities..clear()..addAll(cities);
  }
}
