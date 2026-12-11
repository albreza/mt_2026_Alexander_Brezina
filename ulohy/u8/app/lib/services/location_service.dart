import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

// Uzavretá hierarchia výsledkov: switch musí spracovať každý stav polohy.
sealed class LocationResult {
  const LocationResult();
}

class LocationFound extends LocationResult {
  const LocationFound({required this.latitude, required this.longitude,
    required this.accuracy, required this.time});
  final double latitude, longitude, accuracy;
  final DateTime time;
}

class LocationOff extends LocationResult {
  const LocationOff();
}

class LocationDenied extends LocationResult {
  const LocationDenied({required this.forever});
  final bool forever;
}

class LocationFailed extends LocationResult {
  const LocationFailed(this.message);
  final String message;
}

// Rozhranie oddeľuje natívny plugin od UI a umožňuje použiť falošnú službu v testoch.
abstract interface class LocationService {
  Future<LocationResult> current({bool requestPermission = false});
  Future<bool> openAppSettings();
  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  // Android pri checkPermission nerozlíši trvalé zamietnutie, preto si posledný
  // výsledok requestPermission pamätáme počas života služby.
  bool _deniedForever = false;

  @override
  Future<LocationResult> current({bool requestPermission = false}) async {
    try {
      // Najprv overíme systémovú službu, potom oprávnenie aplikácie.
      if (!await Geolocator.isLocationServiceEnabled()) return const LocationOff();
      var permission = await Geolocator.checkPermission();
      // Dialóg vyvolá prvé načítanie alebo tlačidlo, nie každá automatická obnova.
      if (permission == LocationPermission.denied && _deniedForever) {
        return const LocationDenied(forever: true);
      }
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _deniedForever = true;
        return const LocationDenied(forever: true);
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return const LocationDenied(forever: false);
      }
      _deniedForever = false;
      // Na Androide použijeme priamo LocationManager, aby sme obišli
      // možné oneskorenie kombinovaného poskytovateľa polohy v emulátore.
      // Dlhší časový limit dá zariadeniu viac času na získanie GPS signálu.
      final LocationSettings settings =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? AndroidSettings(
                  accuracy: LocationAccuracy.high,
                  forceLocationManager: true,
                  timeLimit: const Duration(seconds: 30),
                )
              : const LocationSettings(
                  accuracy: LocationAccuracy.medium,
                  timeLimit: Duration(seconds: 30),
                );
      final position = await Geolocator.getCurrentPosition(
        locationSettings: settings,
      );
      return LocationFound(latitude: position.latitude, longitude: position.longitude,
        accuracy: position.accuracy, time: position.timestamp);
    } catch (e) {
      // Technickú príčinu vypíšeme do konzoly, v UI zobrazíme stručnú chybu.
      debugPrint('Chyba pri získavaní polohy: ${e.runtimeType}: $e');
      return const LocationFailed('Poloha nie je dostupná. Skús to znova.');
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
