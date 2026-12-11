import 'package:flutter/material.dart';

// Prepočet °C na °F iba pri zobrazení. Chýbajúcu hodnotu zobrazí pomlčkou.
String temperature(double? c, {bool fahrenheit = false}) => c == null ? '—' :
    '${(fahrenheit ? c * 9 / 5 + 32 : c).round()}°${fahrenheit ? 'F' : 'C'}';

// Preklad číselných meteorologických kódov WMO na slovenské názvy.
String description(int? code) {
  if (code == null) return 'Neznáme počasie';
  if (code == 0) return 'Jasno';
  if (code == 1) return 'Prevažne jasno';
  if (code == 2) return 'Polooblačno';
  if (code == 3) return 'Zamračené';
  if (code == 45 || code == 48) return 'Hmla';
  if (code >= 51 && code <= 57) return 'Mrholenie';
  if (code >= 61 && code <= 67) return 'Dážď';
  if (code >= 71 && code <= 77) return 'Sneženie';
  if (code >= 80 && code <= 82) return 'Prehánky';
  if (code == 85 || code == 86) return 'Snehové prehánky';
  if (code >= 95 && code <= 99) return 'Búrka';
  return 'Neznáme počasie';
}

// Výber ikony podľa kódu počasia, pri jasnom počasí aj podľa dňa alebo noci.
IconData weatherIcon(int? code, {bool isDay = true}) {
  if (code == null) return Icons.help_outline;
  if (code <= 1) return isDay ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded;
  if (code <= 3) return Icons.cloud_rounded;
  if (code == 45 || code == 48) return Icons.blur_on_rounded;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return Icons.ac_unit_rounded;
  if (code >= 95) return Icons.thunderstorm_rounded;
  return Icons.grain_rounded;
}

// Pomocné formátovanie času a dátumu. Čas z API zobrazujeme v miestnom čase mesta.
String two(int n) => n.toString().padLeft(2, '0');
String clock(DateTime time) => '${two(time.hour)}:${two(time.minute)}';
String stamp(DateTime time) => '${time.day}.${time.month}. ${clock(time)}';
String apiClock(String? iso) => iso != null && iso.length >= 16 ? iso.substring(11, 16) : '—';
// Prevod dátumu na slovenskú skratku dňa a deň v mesiaci.
String dayLabel(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  const names = ['Po', 'Ut', 'St', 'Št', 'Pi', 'So', 'Ne'];
  return '${names[d.weekday - 1]} ${d.day}.${d.month}.';
}
// Formátovanie nepovinnej číselnej hodnoty s jednotkou.
String metric(num? value, String unit) => value == null ? '—' : '${value.round()} $unit';
