import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/temperature_sample.dart';
import '../utils/weather_helpers.dart';

// Widget grafu teplôt. Samotné vykreslenie deleguje na CustomPainter.
class TemperatureChart extends StatelessWidget {
  const TemperatureChart({super.key, required this.samples, required this.fahrenheit});
  final List<TemperatureSample> samples;
  final bool fahrenheit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(label: 'Graf teplôt, ${samples.length} bodov. Hodnoty sú aj v zozname pod grafom.',
      child: SizedBox(height: 220, width: double.infinity, child: CustomPaint(
        painter: _ChartPainter(samples, fahrenheit, colors.primary, colors.onSurfaceVariant, colors.outlineVariant),
      )));
  }
}

// Vykresľuje graf pomocou Canvas, bez externého balíčka pre grafy.
class _ChartPainter extends CustomPainter {
  _ChartPainter(this.samples, this.fahrenheit, this.line, this.text, this.grid);
  final List<TemperatureSample> samples;
  final bool fahrenheit;
  final Color line, text, grid;
  // Prepočet jednotky iba pre zobrazenie grafu; uložené údaje zostávajú v °C.
  double convert(double c) => fahrenheit ? c * 9 / 5 + 32 : c;

  // Pomocná metóda na kreslenie textových popisov osí.
  void label(Canvas canvas, String value, Offset offset, {double? maxWidth, bool right = false}) {
    final painter = TextPainter(text: TextSpan(text: value, style: TextStyle(color: text, fontSize: 11)),
      textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '…')..layout(maxWidth: maxWidth ?? double.infinity);
    painter.paint(canvas, right ? Offset(offset.dx - painter.width, offset.dy) : offset);
  }

  @override
  // Prevedie čas a teplotu na súradnice bodov v ploche grafu.
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.width < 100) return;
    final values = samples.map((s) => convert(s.celsius)).toList();
    var low = values.reduce((a, b) => math.min(a, b));
    var high = values.reduce((a, b) => math.max(a, b));
    // Pri malom rozdiele teplôt rozšírime rozsah osi Y, aby sa hodnoty dali rozlíšiť.
    if (high - low < 2) { final mid = (high + low) / 2; low = mid - 1; high = mid + 1; }
    // Vymedzí plochu grafu a nechá okraje na popisy osí.
    final plot = Rect.fromLTRB(48, 12, size.width - 12, size.height - 32);
    for (var i = 0; i <= 4; i++) {
      final y = plot.top + plot.height * i / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), Paint()..color = grid);
      final value = high - (high - low) * i / 4;
      label(canvas, '${value.toStringAsFixed(1)}°', Offset(plot.left - 5, y - 7), right: true, maxWidth: 43);
    }
    // Os X vychádza zo skutočných časových odstupov medzi záznamami.
    final first = samples.first.fetchedAt.millisecondsSinceEpoch;
    final last = samples.last.fetchedAt.millisecondsSinceEpoch;
    final span = math.max(1, last - first);
    final path = Path();
    final points = <Offset>[];
    for (var i = 0; i < samples.length; i++) {
      // Vodorovná poloha je pomer uplynutého času k celkovému rozsahu grafu.
      final fraction = samples.length == 1 ? 0.5 : (samples[i].fetchedAt.millisecondsSinceEpoch - first) / span;
      // Zvislá poloha sa vypočíta z teploty vzhľadom na minimum a maximum osi.
      final point = Offset(plot.left + plot.width * fraction, plot.bottom - plot.height * (values[i] - low) / (high - low));
      points.add(point);
      if (i == 0) { path.moveTo(point.dx, point.dy); } else { path.lineTo(point.dx, point.dy); }
    }
    // Spojí vypočítané body čiarou a následne vykreslí jednotlivé body.
    canvas.drawPath(path, Paint()..color = line..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeJoin = StrokeJoin.round);
    for (final p in points) { canvas.drawCircle(p, points.length > 50 ? 1.5 : 3.5, Paint()..color = line); }
    final labelWidth = plot.width / 2;
    label(canvas, stamp(samples.first.fetchedAt), Offset(plot.left, plot.bottom + 8), maxWidth: labelWidth);
    if (samples.length > 1) label(canvas, stamp(samples.last.fetchedAt), Offset(plot.right, plot.bottom + 8), right: true, maxWidth: labelWidth);
  }
  @override
  // Prekreslenie je potrebné pri zmene údajov, jednotiek alebo farieb.
  bool shouldRepaint(covariant _ChartPainter oldDelegate) => oldDelegate.samples != samples ||
    oldDelegate.fahrenheit != fahrenheit || oldDelegate.line != line || oldDelegate.grid != grid || oldDelegate.text != text;
}
