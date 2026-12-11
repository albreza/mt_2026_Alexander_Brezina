import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_app/services/location_service.dart';
import 'package:weather_app/services/geocoding_service.dart';
import 'package:weather_app/services/weather_api.dart';
import 'package:weather_app/widgets/location_tile.dart';

class FakeLocationService implements LocationService {
  FakeLocationService(this.result);
  Future<LocationResult> result;
  int permissionRequests = 0;
  bool openedApp = false, openedLocation = false;

  @override
  Future<LocationResult> current({bool requestPermission = false}) {
    if (requestPermission) permissionRequests++;
    return result;
  }
  @override
  Future<bool> openAppSettings() async { openedApp = true; return true; }
  @override
  Future<bool> openLocationSettings() async { openedLocation = true; return true; }
}

// Falošná služba nevolá Android a umožňuje simulovať chybu aj zmenu mesta.
class FakeGeocodingService implements GeocodingService {
  FakeGeocodingService(this.lookup);
  final Future<String?> Function(double, double) lookup;
  int calls = 0;

  @override
  Future<String?> placeName(double latitude, double longitude) {
    calls++;
    return lookup(latitude, longitude);
  }
}

void main() {
  // MockClient simuluje Open-Meteo bez internetu a kontroluje súradnice.
  WeatherApi api({String latitude = '48.38', String longitude = '17.59'}) => WeatherApi(client: MockClient((request) async {
    expect(request.url.queryParameters['latitude'], latitude);
    expect(request.url.queryParameters['longitude'], longitude);
    return http.Response(jsonEncode({
      'current': {'time': '2026-12-08T10:00', 'temperature_2m': 5, 'weather_code': 3},
    }), 200);
  }));

  Future<void> mount(WidgetTester tester, FakeLocationService service, {
    GeocodingService? geocoding, int refreshToken = 0,
    String latitude = '48.38', String longitude = '17.59',
  }) async {
    final client = api(latitude: latitude, longitude: longitude);
    addTearDown(client.close);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body:
      LocationTile(location: service, api: client, fahrenheit: false,
        refreshToken: refreshToken,
        geocoding: geocoding ?? FakeGeocodingService((_, _) async => 'Trnava, Slovensko')))));
    await tester.pump();
  }

  testWidgets('Zamietnutie a opätovná žiadosť o polohu', (tester) async {
    final service = FakeLocationService(Future.value(const LocationDenied(forever: false)));
    await mount(tester, service);
    await tester.pumpAndSettle();
    expect(find.text('Prístup k polohe bol zamietnutý.'), findsOneWidget);
    expect(service.permissionRequests, 1);
    service.result = Future.value(LocationFound(latitude: 48.38, longitude: 17.59,
      accuracy: 35, time: DateTime(2026, 12, 8)));
    await tester.tap(find.text('Povoliť'));
    await tester.pumpAndSettle();
    expect(service.permissionRequests, 2);
    expect(find.text('5°C'), findsOneWidget);
  });

  testWidgets('Zablokované povolenie otvorí nastavenia', (tester) async {
    final service = FakeLocationService(Future.value(const LocationDenied(forever: true)));
    await mount(tester, service);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otvoriť nastavenia'));
    expect(service.openedApp, isTrue);
  });

  testWidgets('Vypnutá poloha ponúkne otvorenie systémových nastavení', (tester) async {
    final service = FakeLocationService(Future.value(const LocationOff()));
    await mount(tester, service);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapnúť polohu'));
    expect(service.openedLocation, isTrue);
  });

  testWidgets('Čakanie a chyba majú vlastné UI', (tester) async {
    final pending = Completer<LocationResult>();
    final service = FakeLocationService(pending.future);
    await mount(tester, service);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(const LocationFailed('Poloha nie je dostupná.'));
    await tester.pumpAndSettle();
    expect(find.text('Skúsiť znova'), findsOneWidget);
  });

  testWidgets('Názov mesta a počasie sa zobrazia nezávisle', (tester) async {
    final pending = Completer<String?>();
    final service = FakeLocationService(Future.value(LocationFound(
      latitude: 48.38, longitude: 17.59, accuracy: 35, time: DateTime(2026, 12, 8))));
    final geocoding = FakeGeocodingService((_, _) => pending.future);
    await mount(tester, service, geocoding: geocoding);
    await tester.pumpAndSettle();
    expect(find.text('5°C'), findsOneWidget);
    expect(find.textContaining('Zisťujem názov mesta'), findsOneWidget);
    pending.complete('Trnava, Slovensko');
    await tester.pumpAndSettle();
    expect(find.textContaining('Trnava, Slovensko'), findsOneWidget);
    expect(find.textContaining('48.380, 17.590'), findsOneWidget);
  });

  testWidgets('Chyba geokódovania neodstráni počasie', (tester) async {
    final service = FakeLocationService(Future.value(LocationFound(
      latitude: 48.38, longitude: 17.59, accuracy: 35, time: DateTime(2026, 12, 8))));
    await mount(tester, service, geocoding: FakeGeocodingService((_, _) async {
      throw StateError('Geokódovanie nie je dostupné');
    }));
    await tester.pumpAndSettle();
    expect(find.textContaining('Názov mesta nie je dostupný'), findsOneWidget);
    expect(find.textContaining('48.380, 17.590'), findsOneWidget);
    expect(find.text('5°C'), findsOneWidget);
  });

  testWidgets('Rovnaká poloha využije cache, nová poloha zmení názov', (tester) async {
    final service = FakeLocationService(Future.value(LocationFound(
      latitude: 48.38, longitude: 17.59, accuracy: 35, time: DateTime(2026, 12, 8))));
    final geocoding = FakeGeocodingService((lat, _) async =>
      lat == 48.38 ? 'Trnava, Slovensko' : 'Londýn, Spojené kráľovstvo');
    await mount(tester, service, geocoding: geocoding);
    await tester.pumpAndSettle();
    expect(geocoding.calls, 1);
    await mount(tester, service, geocoding: geocoding, refreshToken: 1);
    await tester.pumpAndSettle();
    expect(geocoding.calls, 1);
    service.result = Future.value(LocationFound(latitude: 51.5, longitude: -0.12,
      accuracy: 35, time: DateTime(2026, 12, 8)));
    await mount(tester, service, geocoding: geocoding, refreshToken: 2,
      latitude: '51.5', longitude: '-0.12');
    await tester.pumpAndSettle();
    expect(geocoding.calls, 2);
    expect(find.textContaining('Londýn, Spojené kráľovstvo'), findsOneWidget);
    expect(find.textContaining('Trnava, Slovensko'), findsNothing);
  });
}
