import 'dart:math' as math;

// Detektor je čistá logika bez pluginu. Používa zmenu vektora zrýchlenia medzi vzorkami.
// Dva výrazné impulzy v krátkom čase obmedzujú náhodné spustenie pri bežnom pohybe.
class ShakeDetector {
  ShakeDetector({
    this.threshold = 12.0,
    this.window = const Duration(milliseconds: 1200),
    this.cooldown = const Duration(seconds: 4),
  });

  final double threshold;
  final Duration window, cooldown;
  (double, double, double)? _previous;
  Duration? _firstImpulse, _lastTrigger;

  bool add(double x, double y, double z, Duration elapsed) {
    final previous = _previous;
    _previous = (x, y, z);
    if (previous == null) return false;
    final dx = x - previous.$1;
    final dy = y - previous.$2;
    final dz = z - previous.$3;
    final delta = math.sqrt(dx * dx + dy * dy + dz * dz);
    if (_lastTrigger != null && elapsed - _lastTrigger! < cooldown) return false;
    if (_firstImpulse != null && elapsed - _firstImpulse! > window) _firstImpulse = null;
    if (delta < threshold) return false;
    if (_firstImpulse == null) {
      _firstImpulse = elapsed;
      return false;
    }
    _firstImpulse = null;
    _lastTrigger = elapsed;
    return true;
  }

  // Pri zmene obrazovky zahodíme staré vzorky, ale ponecháme ochranný interval.
  void resetSamples() {
    _previous = null;
    _firstImpulse = null;
  }
}
