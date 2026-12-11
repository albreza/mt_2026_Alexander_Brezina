import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart' as geo;

// Rozhranie umožňuje testovať dlaždicu bez natívnej geokódovacej služby.
abstract interface class GeocodingService {
  Future<String?> placeName(double latitude, double longitude);
}

// Reverzné geokódovanie: zo súradníc získame názov obce/mesta a krajiny.
// Android poskytuje výsledok cez systémovú službu, nie cez Open-Meteo.
class PlatformGeocodingService implements GeocodingService {
  const PlatformGeocodingService();

  @override
  Future<String?> placeName(double latitude, double longitude) async {
    try {
      final places = await _lookup(latitude, longitude)
          .timeout(const Duration(seconds: 6));
      for (final place in places) {
        final locality = place.locality?.trim() ?? '';
        if (locality.isEmpty) continue;
        final country = place.country?.trim() ?? '';
        return country.isEmpty || country == locality
            ? locality
            : '$locality, $country';
      }
      // Ak služba nepozná mesto, nevymýšľame názov z GPS súradníc.
      return null;
    } catch (e) {
      // Chyba geokódovania nesmie zablokovať zobrazenie počasia.
      debugPrint('Názov miesta sa nepodarilo získať: ${e.runtimeType}');
      return null;
    }
  }

  Future<List<geo.Placemark>> _lookup(double latitude, double longitude) async {
    // Požiadame o slovenské názvy; ich dostupnosť závisí od systému.
    await geo.setLocaleIdentifier('sk_SK');
    return geo.placemarkFromCoordinates(latitude, longitude);
  }
}
