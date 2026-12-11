import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/compass_math.dart';
import '../utils/weather_helpers.dart';

// Karta oddelene zobrazuje magnetický azimut zariadenia a geografický smer vetra.
// Smer vetra pochádza z API pre vybrané mesto, nie zo senzora telefónu.
class WindCompassCard extends StatefulWidget {
  const WindCompassCard({super.key, required this.windDirection, required this.windSpeed});
  final double? windDirection, windSpeed;

  @override
  State<WindCompassCard> createState() => _WindCompassCardState();
}

class _WindCompassCardState extends State<WindCompassCard> with WidgetsBindingObserver {
  StreamSubscription<AccelerometerEvent>? _accelerationSub;
  StreamSubscription<MagnetometerEvent>? _magneticSub;
  Vector3? _acceleration, _magnetic;
  double? _heading;
  Timer? _timeout;
  String? _error;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _start();
    }
  }

  // Oba streamy sú potrebné na výpočet azimutu. Časový limit ošetruje aj
  // emulátory alebo zariadenia, ktoré neposkytujú žiadne senzorové vzorky.
  void _start() {
    if (_active) return;
    _active = true;
    _error = null;
    _heading = null;
    _acceleration = null;
    _magnetic = null;
    _timeout = Timer(const Duration(seconds: 5), () {
      if (_active && (_acceleration == null || _magnetic == null)) _failed();
    });
    try {
      // Rovnaký interval používa aj detektor zatrasenia, aby sa stream zdieľal.
      _accelerationSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).listen((event) {
        _acceleration = (event.x, event.y, event.z);
        _update();
      }, onError: (Object error) => _failed());
      _magneticSub = magnetometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).listen((event) {
        _magnetic = (event.x, event.y, event.z);
        _update();
      }, onError: (Object error) => _failed());
    } catch (_) {
      _failed();
    }
  }

  void _update() {
    if (!mounted || !_active || _acceleration == null || _magnetic == null) return;
    _timeout?.cancel();
    final heading = magneticHeading(_acceleration!, _magnetic!);
    // Prekreslenie je potrebné iba pri viditeľnej zmene azimutu.
    final previous = _heading;
    if (heading == null && previous == null && _error != null) return;
    if (heading != null && previous != null &&
        (normalizeDegrees(heading - previous + 180) - 180).abs() < 0.5) return;
    setState(() {
      _heading = heading;
      _error = heading == null ? 'Polož zariadenie viac vodorovne.' : null;
    });
  }

  void _failed() {
    if (!mounted || !_active) return;
    _stop();
    setState(() {
      _heading = null;
      _error = 'Kompas nie je dostupný. Skontroluj senzory zariadenia.';
    });
  }

  void _stop() {
    _active = false;
    _timeout?.cancel();
    final acceleration = _accelerationSub;
    final magnetic = _magneticSub;
    _accelerationSub = null;
    _magneticSub = null;
    if (acceleration != null) unawaited(acceleration.cancel());
    if (magnetic != null) unawaited(magnetic.cancel());
  }

  // Pri odchode do pozadia a zatvorení detailu už senzory nepotrebujeme.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(_start);
    } else {
      _stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    super.dispose();
  }

  String _directionLabel(double? value) => value == null
      ? '—' : '${normalizeDegrees(value).round() % 360}° ${cardinalDirection(value)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rawWind = widget.windDirection;
    final wind = rawWind != null && rawWind.isFinite ? normalizeDegrees(rawWind) : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Kompas a smer vetra', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [
              const Text('Orientácia zariadenia', textAlign: TextAlign.center),
              AspectRatio(aspectRatio: 1, child: CustomPaint(painter: _DialPainter(
                colors: colors, rotation: -(_heading ?? 0),
                arrow: _heading == null ? null : -_heading!,
                arrowColor: colors.primary, device: true,
              ))),
              Text(_directionLabel(_heading), style: theme.textTheme.titleMedium),
              Text('Magnetický sever', style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center),
            ])),
            const SizedBox(width: 8),
            Expanded(child: Column(children: [
              const Text('Vietor v meste', textAlign: TextAlign.center),
              AspectRatio(aspectRatio: 1, child: CustomPaint(painter: _DialPainter(
                colors: colors, rotation: 0, arrow: wind,
                arrowColor: colors.tertiary, device: false,
              ))),
              Text(_directionLabel(wind), style: theme.textTheme.titleMedium),
              Text(metric(widget.windSpeed, 'km/h'), style: theme.textTheme.bodySmall),
            ])),
          ]),
          const SizedBox(height: 8),
          if (_heading == null) Text(_error ?? 'Načítavam údaje zo senzorov…',
            style: theme.textTheme.bodySmall),
          if (!_active && _error != null) TextButton(
            onPressed: () => setState(_start), child: const Text('Skúsiť znova')),
          if (wind == null) const Text('Smer vetra nie je uložený. Obnov počasie online.'),
          const SizedBox(height: 4),
          Text('Horná značka kompasu = smer zariadenia. Šípka vetra ukazuje, '
            'odkiaľ vietor fúka (geografický sever).',
            style: theme.textTheme.bodySmall),
        ]),
      ),
    );
  }
}

// Prezentačná vrstva kreslí svetové strany a šípku. Kompas sa otáča
// podľa senzora, veterná ružica zostáva orientovaná na geografický sever.
class _DialPainter extends CustomPainter {
  const _DialPainter({required this.colors, required this.rotation,
    required this.arrow, required this.arrowColor, required this.device});
  final ColorScheme colors;
  final double rotation;
  final double? arrow;
  final Color arrowColor;
  final bool device;

  Offset _point(Offset center, double radius, double degrees) {
    final angle = degrees * math.pi / 180;
    return center + Offset(math.sin(angle) * radius, -math.cos(angle) * radius);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) * 0.39;
    final line = Paint()..color = colors.outline..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, line);
    for (var i = 0; i < 36; i++) {
      final angle = i * 10 + rotation;
      final long = i % 9 == 0;
      canvas.drawLine(_point(center, radius, angle),
        _point(center, radius * (long ? 0.87 : 0.94), angle), line);
    }
    const labels = ['S', 'V', 'J', 'Z'];
    for (var i = 0; i < labels.length; i++) {
      final p = _point(center, radius * 0.68, i * 90 + rotation);
      final text = TextPainter(text: TextSpan(text: labels[i],
        style: TextStyle(color: i == 0 ? colors.primary : colors.onSurface,
          fontSize: radius * 0.23, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr)..layout();
      text.paint(canvas, p - Offset(text.width / 2, text.height / 2));
    }
    if (arrow != null) {
      final tip = _point(center, radius * 0.49, arrow!);
      final tail = _point(center, radius * 0.32, arrow! + 180);
      final left = _point(center, radius * 0.14, arrow! - 90);
      final right = _point(center, radius * 0.14, arrow! + 90);
      final path = Path()..moveTo(tip.dx, tip.dy)..lineTo(left.dx, left.dy)
        ..lineTo(tail.dx, tail.dy)..lineTo(right.dx, right.dy)..close();
      canvas.drawPath(path, Paint()..color = arrowColor);
    }
    if (device) {
      final top = _point(center, radius * 1.15, 0);
      final marker = Path()..moveTo(top.dx, top.dy + radius * 0.15)
        ..lineTo(top.dx - radius * 0.09, top.dy)
        ..lineTo(top.dx + radius * 0.09, top.dy)..close();
      canvas.drawPath(marker, Paint()..color = colors.onSurface);
    }
  }

  @override
  bool shouldRepaint(covariant _DialPainter oldDelegate) =>
    oldDelegate.rotation != rotation || oldDelegate.arrow != arrow ||
    oldDelegate.colors != colors || oldDelegate.arrowColor != arrowColor ||
    oldDelegate.device != device;
}
