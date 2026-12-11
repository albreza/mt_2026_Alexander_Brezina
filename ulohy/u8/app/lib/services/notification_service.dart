import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/weather_alert.dart';

// Rozhranie notifikácií umožňuje otestovať pravidlá bez systémového dialógu.
abstract interface class AlertNotifier {
  Future<bool> requestPermission();
  Future<bool> show(List<WeatherAlert> alerts);
}

class NotificationService implements AlertNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  // Inicializácia raz pri štarte, bez žiadosti o povolenie.
  Future<void> init() async {
    _ready = await _plugin.initialize(settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_weather_alert'),
      iOS: DarwinInitializationSettings(requestAlertPermission: false,
        requestBadgePermission: false, requestSoundPermission: false),
    )) ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<
      IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<bool> show(List<WeatherAlert> alerts) async {
    if (!_ready || alerts.isEmpty) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
    // Kontrolujeme aj situáciu, keď bolo povolenie neskôr odobraté v systéme.
    if (android != null && await android.areNotificationsEnabled() != true) return false;
    final body = alerts.map((a) => '${a.city}: ${a.text}').join('\n');
    // Rovnaké ID nahradí predchádzajúcu notifikáciu. Text obsahuje všetky mestá.
    await _plugin.show(id: 1, title: 'Počasie na zajtra – ${alerts.length} upozornení',
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails('weather_alerts', 'Upozornenia na počasie',
          channelDescription: 'Predpoveď mrazu alebo dažďa na zajtra',
          importance: Importance.high, priority: Priority.high,
          styleInformation: BigTextStyleInformation(body)),
        iOS: const DarwinNotificationDetails(presentBanner: true),
      ));
    return true;
  }
}
