import 'dart:async';
import 'package:flutter/foundation.dart';
import 'models/city.dart';
import 'models/weather.dart';
import 'repositories/city_repository.dart';
import 'services/weather_api.dart';

/// Spoločný zdroj stavu obrazoviek. Repozitár a API dostáva cez konštruktor, aby sa dali pri testovaní nahradiť.
class WeatherController extends ChangeNotifier {
  WeatherController({required this.repository, required this.api});
  // Závislosti dátovej a servisnej vrstvy; controller koordinuje ich používanie.
  final CityRepository repository;
  final WeatherApi api;
  // Stav obrazoviek: zoznam miest, predpovede a chyby podľa ID mesta.
  List<City> cities = [];
  final Map<int, CachedWeather> weather = {};
  final Map<int, String> errors = {};
  bool initializing = true, refreshing = false, editing = false;
  String? startupError, storageError;
  bool _disposed = false;
  Future<void>? _activeRefresh;

  // Oznámi zmenu poslucháčom ChangeNotifier, aby sa rozhranie prekreslilo.
  void _notify() { if (!_disposed) notifyListeners(); }
  bool contains(int id) => cities.any((city) => city.id == id);
  // Kontrola, či používateľ už má rovnaké mesto uložené.
  bool hasCity(City city) => cities.any((c) => c.samePlace(city));
  bool get offline => errors.isNotEmpty;

  // Úvodné načítanie miest a následné spustenie obnovy počasia.
  Future<void> start() async {
    initializing = true;
    startupError = null;
    _notify();
    try {
      cities = await repository.getAll();
    } catch (_) {
      startupError = 'Nepodarilo sa načítať mestá.';
    } finally {
      initializing = false;
      _notify();
    }
    if (startupError == null) await refresh();
  }

  // Spoločný vstup pre manuálnu a automatickú obnovu. _activeRefresh zabráni duplicitnej aktualizácii.
  Future<void> refresh() {
    if (_disposed || initializing || editing || startupError != null) return Future.value();
    return _activeRefresh ??= _performRefresh().whenComplete(() { _activeRefresh = null; });
  }

  // Aktualizuje zoznam miest a na konci obnoví stav načítavania aj pri chybe.
  Future<void> _performRefresh() async {
    refreshing = true;
    storageError = null;
    _notify();
    try {
      await Future.wait(cities.toList().map(_refreshCity));
    } finally {
      refreshing = false;
      _notify();
    }
  }

  // Stiahne počasie jedného mesta; pri zlyhaní ponechá predchádzajúce údaje a uloží chybový stav.
  Future<void> _refreshCity(City city) async {
    final id = city.id!;
    try {
      final fresh = await api.currentWeather(city);
      if (_disposed || !contains(id)) return;
      // Úspešnej odpovedi priradíme čas stiahnutia a uložíme ju do mapy podľa ID.
      final result = CachedWeather(fresh, DateTime.now());
      weather[id] = result;
      errors.remove(id);
    } catch (e) {
      if (_disposed || !contains(id)) return;
      errors[id] = e is ApiException ? e.message : 'Počasie sa nepodarilo obnoviť.';
    }
    _notify();
  }

  // Zabráni duplicitám, uloží mesto cez repozitár a následne vyvolá aktualizáciu počasia.
  Future<String?> add(City city) async {
    if (hasCity(city)) return 'Toto mesto už máš uložené.';
    if (editing) return 'Práve sa ukladajú zmeny. Skús to znova.';
    editing = true;
    _notify();
    try {
      final saved = await repository.add(city);
      cities = [...cities, saved];
    } catch (_) {
      return 'Mesto sa nepodarilo uložiť.';
    } finally {
      editing = false;
      _notify();
    }
    // Práve prebiehajúca obnova nemusí zahŕňať nové mesto, preto po jej skončení spustíme ďalšiu.
    await _activeRefresh;
    unawaited(refresh());
    return null;
  }

  // Odstráni mesto z UI aj repozitára. Pri chybe úložiska vráti pôvodný stav.
  Future<void> remove(City city) async {
    if (!contains(city.id!)) return;
    final before = cities;
    final previous = weather.remove(city.id);
    final previousError = errors.remove(city.id);
    editing = true;
    storageError = null;
    cities = cities.where((c) => c.id != city.id).toList();
    _notify(); // Položka Dismissible musí zo zoznamu zmiznúť hneď.
    try {
      await repository.remove(city);
    } catch (_) {
      cities = before;
      if (previous != null) weather[city.id!] = previous;
      if (previousError != null) errors[city.id!] = previousError;
      storageError = 'Mesto sa nepodarilo odstrániť.';
    } finally {
      editing = false;
      _notify();
    }
  }

  // Zmení poradie miest okamžite v UI a uloží ho cez repozitár; pri chybe obnoví pôvodné poradie.
  Future<void> move(int oldIndex, int newIndex) async {
    if (editing) return;
    // Pri presune nadol treba zohľadniť posun indexu po vybratí pôvodnej položky.
    if (newIndex > oldIndex) newIndex--;
    if (newIndex == oldIndex) return;
    final before = cities;
    final reordered = [...cities];
    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    editing = true;
    storageError = null;
    cities = reordered;
    _notify();
    try {
      await repository.saveOrder(reordered);
    } catch (_) {
      cities = before;
      storageError = 'Poradie sa nepodarilo uložiť.';
    } finally {
      editing = false;
      _notify();
    }
  }

  @override
  // Uvoľní používané zdroje a zabráni ďalšiemu oznamovaniu zmien po zániku controllera.
  void dispose() {
    _disposed = true;
    api.close();
    super.dispose();
  }
}
