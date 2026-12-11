import 'package:share_plus/share_plus.dart';
import '../models/city.dart';
import '../models/weather.dart';
import '../utils/weather_helpers.dart';

// Čistá funkcia pripraví text z dostupnej predpovede, vrátane času a informácie o cache.
String weatherShareText(City city, CachedWeather data, {
  required bool fahrenheit, required bool offline}) {
  final w = data.weather;
  final tomorrow = w.daily.length > 1 ? w.daily[1] : null;
  final lines = <String>[
    'Počasie – ${city.name}',
    '${temperature(w.temperature, fahrenheit: fahrenheit)} • ${description(w.code)}',
    'Pocitovo: ${temperature(w.feelsLike, fahrenheit: fahrenheit)}',
    'Vietor: ${metric(w.wind, 'km/h')} • Vlhkosť: ${metric(w.humidity, '%')}',
    if (tomorrow != null)
      'Zajtra (${dayLabel(tomorrow.date)}): ${temperature(tomorrow.low, fahrenheit: fahrenheit)} / '
      '${temperature(tomorrow.high, fahrenheit: fahrenheit)}, zrážky ${metric(tomorrow.rain, '%')}',
    '${offline ? 'Posledné známe údaje' : 'Aktualizované'}: ${stamp(data.fetchedAt)}',
    'Zdroj: Open-Meteo (open-meteo.com)',
  ];
  return lines.join('\n');
}

// Servis využíva natívny dialóg zdieľania. Príjemcu a aplikáciu vyberá používateľ.
class WeatherShareService {
  const WeatherShareService();

  Future<void> share(String text, String cityName) async {
    await SharePlus.instance.share(ShareParams(
      text: text, subject: 'Počasie – $cityName', title: 'Zdieľať počasie'));
  }
}
