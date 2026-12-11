import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/shake_detector.dart';
import '../weather_controller.dart';

// Widget prepája natívny stream akcelerometra s existujúcim controllerom.
// Senzor odoberáme len pri zapnutom nastavení a aplikácii v popredí.
class ShakeRefreshScope extends StatefulWidget {
  const ShakeRefreshScope({super.key, required this.controller, required this.child});
  final WeatherController controller;
  final Widget child;

  @override
  State<ShakeRefreshScope> createState() => _ShakeRefreshScopeState();
}

class _ShakeRefreshScopeState extends State<ShakeRefreshScope>
    with WidgetsBindingObserver {
  final _detector = ShakeDetector();
  final _clock = Stopwatch()..start();
  StreamSubscription<AccelerometerEvent>? _subscription;
  bool _foreground = true;
  bool _sensorFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_sync);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _sensorFailed = false;
    _sync();
  }

  void _sync() {
    if (!widget.controller.settings.shakeRefresh) _sensorFailed = false;
    final enabled = _foreground && widget.controller.settings.shakeRefresh && !_sensorFailed;
    if (!enabled) {
      _cancel();
    } else if (_subscription == null) {
      try {
        _subscription = accelerometerEventStream(
          samplingPeriod: SensorInterval.gameInterval,
        ).listen(_onSample, onError: (Object error) => _onSensorError());
      } catch (_) {
        _onSensorError();
      }
    }
  }

  void _cancel() {
    final old = _subscription;
    _subscription = null;
    if (old != null) unawaited(old.cancel());
    _detector.resetSamples();
  }

  void _onSensorError() {
    _sensorFailed = true;
    _cancel();
    // Chýbajúci senzor neblokuje ručné obnovovanie.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.settings.shakeRefresh) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
          content: Text('Akcelerometer nie je dostupný. Použi ručné obnovenie.')));
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _onSample(AccelerometerEvent event) {
    if (!mounted) return;
    final c = widget.controller;
    // Gestá ignorujeme v detailoch, dialógoch, pri úpravách a počas obnovovania.
    if (!_foreground || !c.settings.shakeRefresh ||
        ModalRoute.of(context)?.isCurrent != true ||
        c.initializing || c.editing || c.refreshing || c.startupError != null) {
      _detector.resetSamples();
      return;
    }
    if (!_detector.add(event.x, event.y, event.z, _clock.elapsed)) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(const SnackBar(content: Text('Zatrasenie rozpoznané – obnovujem počasie.')));
    // Voláme tú istú funkciu ako tlačidlo Obnoviť; cache aj chyby rieši controller.
    unawaited(c.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_sync);
    _cancel();
    _clock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
