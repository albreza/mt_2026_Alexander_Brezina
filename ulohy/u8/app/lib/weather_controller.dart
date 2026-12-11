import 'dart:async';
import 'package:flutter/foundation.dart';
import 'models/city.dart';
import 'models/weather.dart';
import 'models/settings.dart';
import 'services/settings_store.dart';
import 'repositories/city_repository.dart';
import 'repositories/weather_cache.dart';
import 'repositories/temperature_history.dart';
import 'models/temperature_sample.dart';
import 'services/weather_api.dart';
import 'services/alert_service.dart';

/// Spoločný zdroj stavu obrazoviek. Repozitár a API dostáva cez konštruktor, aby sa dali pri testovaní nahradiť.
class WeatherController extends ChangeNotifier {
  WeatherController({required this.repository, required this.api,
    required this.settingsStore, required this.settings, required this.cache,
    required this.onlineChanges, required this.history, this.checkOnline, this.alerts});
  final AlertService? alerts;
  final Future<bool> Function()? checkOnline;
  final TemperatureHistory history;
  final WeatherCache cache;
  final Stream<bool> onlineChanges;
  StreamSubscription<bool>? _online;
  bool _noNetwork = false;
  bool get noNetwork => _noNetwork;

  bool _pendingReconnect = false;

  // Po návrate aplikácie do popredia overí sieť a podľa potreby obnoví počasie.
  Future<void> resume() async {
    if (_disposed || initializing) return;
    final check = checkOnline;
    if (check == null) return;
    try {
      final wasDisconnected = _noNetwork;
      final online = await check();
      if (_disposed) return;
      _noNetwork = !online;
      _notify();
      if (online && (wasDisconnected || errors.isNotEmpty)) await _restoreNetwork();
    } catch (_) {
      // Zlyhanie kontroly pripojenia samo osebe neznamená, že internet nefunguje.
    }
  }

  // Ukončí úpravu miest a spustí prípadnú odloženú obnovu po návrate siete.
  void _editFinished() {
    editing = false;
    _notify();
    if (_pendingReconnect && !_noNetwork) {
      _pendingReconnect = false;
      unawaited(_restoreNetwork());
    }
  }

  // Počká na prebiehajúcu aktualizáciu a obnoví počasie po návrate pripojenia.
  Future<void> _restoreNetwork() async {
    await _activeRefresh;
    if (_disposed || _noNetwork) return;
    if (editing) { _pendingReconnect = true; return; }
    await refresh();
  }

  // Odoberá zmeny sieťového pripojenia; pri návrate siete sa pokúsi obnoviť údaje.
  void _watchNetwork() {
    _online ??= onlineChanges.distinct().listen((online) {
      final wasDisconnected = _noNetwork;
      _noNetwork = !online;
      _notify();
      if (online && (wasDisconnected || errors.isNotEmpty)) {
        unawaited(_restoreNetwork());
      }
    }, onError: (Object error) {
      // O dostupnosti servera rozhoduje výsledok HTTP požiadavky, nie iba typ pripojenia.
    });
  }

  final SettingsStore settingsStore;
  Settings settings;
  Timer? _timer;
  DateTime? _nextRefresh;
  // Vypočíta zostávajúci čas do ďalšej automatickej obnovy.
  int get secondsLeft {
    final next = _nextRefresh;
    if (next == null) return 0;
    final ms = next.difference(DateTime.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  // Zruší starý časovač a spustí nový podľa nastavení. Každú sekundu aktualizuje odpočet.
  void _schedule() {
    _timer?.cancel();
    _timer = null;
    _nextRefresh = null;
    if (_disposed || settings.refreshEvery == 0) return;
    _nextRefresh = DateTime.now().add(Duration(seconds: settings.refreshEvery));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (secondsLeft == 0 && !editing && !refreshing) {
        unawaited(refresh());
      } else {
        _notify();
      }
    });
  }

  // Najskôr uloží nastavenia do úložiska, potom aktualizuje stav a časovač.
  Future<bool> requestAlertPermission() async {
    try {
      return await alerts?.notifier.requestPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateSettings(Settings value) async {
    try {
      await settingsStore.save(value);
      final enabledNow = !settings.alerts && value.alerts;
      settings = value;
      if (!refreshing) _schedule();
      _notify();
      if (enabledNow) unawaited(refresh());
      return true;
    } catch (_) {
      storageError = 'Nastavenia sa nepodarilo uložiť.';
      _notify();
      return false;
    }
  }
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
  // Zmena tokenu vyvolá nové načítanie dlaždice polohy.
  int locationRefreshToken = 0;

  // Oznámi zmenu poslucháčom ChangeNotifier, aby sa rozhranie prekreslilo.
  void _notify() { if (!_disposed) notifyListeners(); }
  bool contains(int id) => cities.any((city) => city.id == id);
  // Kontrola, či používateľ už má rovnaké mesto uložené.
  bool hasCity(City city) => cities.any((c) => c.samePlace(city));
  bool get offline => _noNetwork || errors.isNotEmpty;
  // Nájde najstarší čas uložených údajov z miest, ktorých sa týka problém s pripojením alebo obnovou.
  DateTime? get oldestCached {
    final dates = weather.entries.where((e) => _noNetwork || errors.containsKey(e.key)).map((e) => e.value.fetchedAt).toList()..sort();
    return dates.isEmpty ? null : dates.first;
  }

  // Úvodné načítanie miest a následné spustenie obnovy počasia.
  Future<void> start() async {
    initializing = true;
    startupError = null;
    _notify();
    try {
      cities = await repository.getAll();
      try {
        // Najskôr načítame lokálnu cache, aby sa údaje zobrazili aj bez internetu.
        final local = await cache.loadAll();
        weather..clear()..addEntries(local.entries.where((entry) => contains(entry.key)));
      } catch (_) {
        storageError = 'Nepodarilo sa načítať uložené počasie.';
      }
      _watchNetwork();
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
    locationRefreshToken++;
    storageError = null;
    _timer?.cancel();
    _nextRefresh = null;
    _notify();
    try {
      // Pri dlhom zozname miest obmedzíme počet súbežných HTTP požiadaviek.
      final snapshot = cities.toList();
      for (var start = 0; start < snapshot.length && !_disposed; start += 6) {
        await Future.wait(snapshot.skip(start).take(6).map(_refreshCity));
      }
      // Výstrahy sa kontrolujú iba z čerstvých úspešných odpovedí, nie zo starej cache.
      if (!_disposed && settings.alerts) {
        final fresh = <City, WeatherData>{
          for (final city in snapshot)
            if (contains(city.id!) && !errors.containsKey(city.id) && weather[city.id] != null)
              city: weather[city.id]!.weather,
        };
        unawaited(_checkAlerts(fresh));
      }
    } finally {
      refreshing = false;
      _schedule();
      _notify();
    }
  }

  // Kontrola notifikácií beží nezávisle od obnovy zoznamu a jej chyba sa neprenesie do UI.
  Future<void> _checkAlerts(Map<City, WeatherData> fresh) async {
    try {
      await alerts?.check(fresh, enabled: () => !_disposed && settings.alerts,
        fahrenheit: settings.fahrenheit);
    } catch (e) {
      debugPrint('Kontrola upozornení zlyhala: $e');
    }
  }

  // Stiahne počasie jedného mesta; pri zlyhaní ponechá predchádzajúce údaje a uloží chybový stav.
  Future<void> _refreshCity(City city) async {
    final id = city.id!;
    if (_disposed || !contains(id)) return;
    try {
      final fresh = await api.currentWeather(city);
      if (_disposed || !contains(id)) return;
      // Úspešnej odpovedi priradíme čas stiahnutia a uložíme ju do mapy podľa ID.
      final result = CachedWeather(fresh, DateTime.now());
      weather[id] = result;
      errors.remove(id);
      _notify();
      // Úspešne stiahnuté údaje ponecháme v pamäti aj pri chybe zápisu na disk.
      try {
        await cache.save(id, result);
      } catch (_) {
        if (contains(id)) storageError = 'Počasie sa nepodarilo uložiť do cache.';
      }
      if (!_disposed && contains(id)) {
        try {
          // Každé úspešné stiahnutie vytvorí lokálny historický záznam aktuálnej teploty.
          await history.record(id, TemperatureSample(result.fetchedAt, fresh.temperature));
        } catch (_) {
          if (contains(id)) storageError = 'Záznam teploty sa nepodarilo uložiť.';
        }
      }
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
      storageError = null;
    } catch (_) {
      return 'Mesto sa nepodarilo uložiť.';
    } finally {
      _editFinished();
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
      _editFinished();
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
      _editFinished();
    }
  }

  @override
  // Uvoľní používané zdroje a zabráni ďalšiemu oznamovaniu zmien po zániku controllera.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_online?.cancel());
    api.close();
    super.dispose();
  }
}
