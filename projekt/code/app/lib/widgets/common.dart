import 'package:flutter/material.dart';
import '../data/demo_data.dart';

class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12)),
    child: const Row(children: [Icon(Icons.science_outlined, size: 18), SizedBox(width: 8),
      Expanded(child: Text('DEMO • lokálne ukážkové dáta, bez Firebase', style: TextStyle(fontSize: 12)))]),
  );
}

class ScreenHeader extends StatelessWidget {
  const ScreenHeader(this.title, this.subtitle, {super.key});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 4), Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
    const SizedBox(height: 14),
  ]);
}

class NoRecords extends StatelessWidget {
  const NoRecords(this.message, {super.key, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(30), child:
    Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 56,
      color: Theme.of(context).colorScheme.outline), const SizedBox(height: 14), Text(message,
      textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge)])));
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key, this.urgent = false});
  final String text;
  final bool urgent;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
      color: urgent ? Theme.of(context).colorScheme.errorContainer : Theme.of(context).colorScheme.secondaryContainer),
    child: Text(text, style: TextStyle(fontSize: 12, color: urgent ? Theme.of(context).colorScheme.onErrorContainer : Theme.of(context).colorScheme.onSecondaryContainer)),
  );
}

String batchDateLabel(StockBatch b) {
  final remaining = daysLeft(b.expiry);
  return remaining < 0 ? 'Po dátume o ${-remaining} d.' : remaining == 0 ? 'Dnes' : 'Za $remaining d.';
}

void showDemoSnack(BuildContext context, String message) => ScaffoldMessenger.of(context)
  .showSnackBar(SnackBar(content: Text(message)));
