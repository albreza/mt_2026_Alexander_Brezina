import 'dart:math' as math;

// Výpočtová vrstva bez pluginov a UI: pracuje s vektormi v súradniciach zariadenia.
typedef Vector3 = (double, double, double);

Vector3 _cross(Vector3 a, Vector3 b) =>
    (a.$2 * b.$3 - a.$3 * b.$2,
     a.$3 * b.$1 - a.$1 * b.$3,
     a.$1 * b.$2 - a.$2 * b.$1);

double _length(Vector3 v) =>
    math.sqrt(v.$1 * v.$1 + v.$2 * v.$2 + v.$3 * v.$3);

Vector3? _unit(Vector3 v) {
  final n = _length(v);
  if (!n.isFinite || n < 0.0001) return null;
  return (v.$1 / n, v.$2 / n, v.$3 / n);
}

double normalizeDegrees(double degrees) => (degrees % 360 + 360) % 360;

// Akcelerometer určuje zvislý smer a magnetometer smer magnetického poľa.
// Vektorový súčin vytvorí vodorovný východ, ďalší súčin vodorovný sever.
// Tak sa zohľadní aj náklon zariadenia, nielen jeho poloha na stole.
double? magneticHeading(Vector3 acceleration, Vector3 magnetic) {
  final gravity = _unit(acceleration);
  final field = _unit(magnetic);
  if (gravity == null || field == null) return null;
  final horizontal = _cross(field, gravity);
  if (_length(horizontal) < 0.02) return null;
  final east = _unit(horizontal)!;
  final north = _cross(gravity, east);
  // Horná hrana telefónu smeruje pozdĺž osi Y. Pri zvislej polohe
  // jej vodorovný priemet môže byť príliš malý na spoľahlivý azimut.
  final projection = math.sqrt(east.$2 * east.$2 + north.$2 * north.$2);
  if (projection < 0.1) return null;
  return normalizeDegrees(math.atan2(east.$2, north.$2) * 180 / math.pi);
}

String cardinalDirection(double degrees) {
  const labels = ['S', 'SV', 'V', 'JV', 'J', 'JZ', 'Z', 'SZ'];
  return labels[(normalizeDegrees(degrees) / 45).round() % 8];
}
