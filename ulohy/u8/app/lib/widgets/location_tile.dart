import 'dart:async';
import 'package:flutter/material.dart';
import '../models/city.dart';
import '../models/weather.dart';
import '../services/location_service.dart';
import '../services/geocoding_service.dart';
import '../services/weather_api.dart';
import '../utils/weather_helpers.dart';

// Dlaždica je mimo databázového zoznamu: súradnice používateľa sa môžu meniť.
class LocationTile extends StatefulWidget {
  const LocationTile({super.key, required this.location, required this.api,
    required this.fahrenheit, required this.refreshToken,
    this.geocoding = const PlatformGeocodingService()});
  final LocationService location;
  final WeatherApi api;
  final GeocodingService geocoding;
  final bool fahrenheit;
  final int refreshToken;

  @override
  State<LocationTile> createState() => _LocationTileState();
}

class _LocationTileState extends State<LocationTile> with WidgetsBindingObserver {
  LocationResult? _result;
  WeatherData? _weather;
  bool _loading = false;
  String? _placeName;
  bool _lookingUpName = false;
  String? _cachedPlaceKey;
  String? _cachedPlaceName;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Prvý dialóg sa vyvolá až po vykreslení obrazovky.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load(ask: true));
    });
  }

  @override
  void didUpdateWidget(covariant LocationTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_load());
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Po návrate zo systémových nastavení znovu overíme povolenie a službu.
    if (state == AppLifecycleState.resumed && mounted) unawaited(_load());
  }

  Future<void> _load({bool ask = false}) async {
    if (!mounted || _loading) return;
    final version = ++_loadVersion;
    setState(() {
      _placeName = null;
      _lookingUpName = false;
      _loading = true;
      _result = null;
      _weather = null;
    });
    try {
      final result = await widget.location.current(requestPermission: ask);
      if (!mounted) return;
      WeatherData? weather;
      if (result case LocationFound(:final latitude, :final longitude)) {
        // Do API odovzdáme iba súradnice. Mesto nemá ID a nevkladáme ho do SQLite.
        weather = await widget.api.currentWeather(City(name: 'Moja poloha',
          region: '', latitude: latitude, longitude: longitude));
      }
      if (!mounted) return;
      setState(() { _result = result; _weather = weather; });
      if (result case LocationFound(:final latitude, :final longitude)) {
        // Názov miesta získavame samostatne, aby pomalá služba nebrzdila počasie.
        unawaited(_resolvePlace(latitude, longitude, version));
      }
    } catch (_) {
      if (mounted) setState(() => _result =
        const LocationFailed('Nepodarilo sa získať počasie pre polohu.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resolvePlace(double latitude, double longitude, int version) async {
    // Malé odchýlky GPS nevyvolajú zbytočné opakované požiadavky.
    // Pamätáme si iba posledný úspešný výsledok, nie neúspešné vyhľadávanie.
    final key = '${latitude.toStringAsFixed(3)},${longitude.toStringAsFixed(3)}';
    if (_cachedPlaceKey == key && _cachedPlaceName != null) {
      setState(() => _placeName = _cachedPlaceName);
      return;
    }
    setState(() => _lookingUpName = true);
    String? name;
    try {
      name = await widget.geocoding.placeName(latitude, longitude);
    } catch (_) {
      // Aj pri zlyhaní služby ponecháme teplotu a súradnice v UI.
    }
    // Výsledok staršej požiadavky nesmie prepísať novšiu GPS polohu.
    if (!mounted || version != _loadVersion) return;
    name = name?.trim();
    if (name != null && name.isEmpty) name = null;
    if (name != null) {
      _cachedPlaceKey = key;
      _cachedPlaceName = name;
    }
    setState(() {
      _placeName = name;
      _lookingUpName = false;
    });
  }

  Future<void> _open(Future<bool> Function() action) async {
    try {
      if (await action()) return;
    } catch (_) {
      // Niektoré zariadenia nemusia podporovať otvorenie nastavení.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Otvor nastavenia zariadenia ručne.')));
    }
  }

  Widget _message(IconData icon, String text, String action, VoidCallback run) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ListTile(leading: Icon(icon), title: const Text('Moja poloha'), subtitle: Text(text)),
      Align(alignment: Alignment.centerRight,
        child: TextButton(onPressed: run, child: Text(action))),
    ]);

  @override
  Widget build(BuildContext context) {
    // Každý stav má samostatný text a akciu; chýbajúci výsledok znamená načítavanie.
    final content = switch (_result) {
      null => const ListTile(
        leading: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
        title: Text('Moja poloha'), subtitle: Text('Zisťujem aktuálnu polohu a počasie…')),
      LocationOff() => _message(Icons.location_disabled, 'Poloha je vypnutá.',
        'Zapnúť polohu', () => unawaited(_open(widget.location.openLocationSettings))),
      LocationDenied(forever: false) => _message(Icons.location_searching,
        'Prístup k polohe bol zamietnutý.', 'Povoliť', () => unawaited(_load(ask: true))),
      LocationDenied(forever: true) => _message(Icons.block,
        'Prístup k polohe je zablokovaný.', 'Otvoriť nastavenia',
        () => unawaited(_open(widget.location.openAppSettings))),
      LocationFailed(:final message) => _message(Icons.error_outline, message,
        'Skúsiť znova', () => unawaited(_load(ask: true))),
      LocationFound(:final accuracy, :final latitude, :final longitude) => ListTile(
        leading: Icon(weatherIcon(_weather?.code, isDay: _weather?.isDay ?? true)),
        title: const Text('Moja poloha', style: TextStyle(fontWeight: FontWeight.bold)),
        isThreeLine: true,
        subtitle: Text('${_placeName ?? (_lookingUpName
          ? 'Zisťujem názov mesta…' : 'Názov mesta nie je dostupný')}\n'
          '${description(_weather?.code)} • ±${accuracy.round()} m\n'
          '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}'),
        trailing: Text(temperature(_weather?.temperature, fahrenheit: widget.fahrenheit),
          style: Theme.of(context).textTheme.titleLarge),
      ),
    };
    return Card(margin: const EdgeInsets.only(bottom: 16),
      color: Theme.of(context).colorScheme.primaryContainer, child: content);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
