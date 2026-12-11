import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/services/shake_detector.dart';

void main() {
  Duration t(int ms) => Duration(milliseconds: ms);

  test('Dva impulzy spustia obnovu, ochranný interval blokuje ďalšiu', () {
    final detector = ShakeDetector();
    expect(detector.add(0, 0, 9.81, t(0)), false);
    expect(detector.add(18, 0, 9.81, t(200)), false);
    expect(detector.add(0, 0, 9.81, t(400)), true);
    expect(detector.add(18, 0, 9.81, t(600)), false);
    expect(detector.add(0, 0, 9.81, t(800)), false);
    expect(detector.add(18, 0, 9.81, t(5000)), false);
    expect(detector.add(0, 0, 9.81, t(5200)), true);
  });

  test('Slabý pohyb a vzdialené impulzy nevyvolajú obnovu', () {
    final detector = ShakeDetector();
    expect(detector.add(0, 0, 9.81, t(0)), false);
    expect(detector.add(1, 0, 9.81, t(100)), false);
    expect(detector.add(20, 0, 9.81, t(200)), false);
    expect(detector.add(0, 0, 9.81, t(2000)), false);
    detector.resetSamples();
    expect(detector.add(20, 0, 9.81, t(2200)), false);
  });
}
