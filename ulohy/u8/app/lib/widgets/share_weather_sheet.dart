import 'package:flutter/material.dart';
import '../services/weather_share_service.dart';

// Náhľad dá používateľovi možnosť skontrolovať obsah pred otvorením natívneho zdieľania.
class ShareWeatherSheet extends StatefulWidget {
  const ShareWeatherSheet({super.key, required this.text, required this.cityName});
  final String text, cityName;

  @override
  State<ShareWeatherSheet> createState() => _ShareWeatherSheetState();
}

class _ShareWeatherSheetState extends State<ShareWeatherSheet> {
  bool _sharing = false;
  String? _error;

  Future<void> _share() async {
    setState(() { _sharing = true; _error = null; });
    try {
      await const WeatherShareService().share(widget.text, widget.cityName);
    } catch (_) {
      if (mounted) setState(() => _error = 'Zdieľanie sa nepodarilo. Skús to znova.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Zdieľať počasie', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('Náhľad správy'),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: SelectableText(widget.text))),
          if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!)),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: _sharing ? null : _share,
            icon: const Icon(Icons.share_outlined),
            label: Text(_sharing ? 'Otváram zdieľanie…' : 'Otvoriť systémové zdieľanie')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Zavrieť')),
        ])));
}
