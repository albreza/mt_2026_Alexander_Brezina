import 'package:flutter/material.dart';

class ScannerPreviewScreen extends StatelessWidget {
  const ScannerPreviewScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Skenovanie produktu')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child:
      Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.qr_code_scanner, size: 90, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 16),
        Text('Skenovanie čiarového kódu', style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center),
        const SizedBox(height: 12),
        const Text('Toto je zatiaľ návrh obrazovky. Skutočná kamera a čítanie EAN sa pripoja po kontrolnom bode 8. decembra.',
          textAlign: TextAlign.center),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Späť na predajňu')),
      ]))),
  );
}
