import 'package:flutter/material.dart';
import 'data/demo_data.dart';
import 'screens/store_picker_screen.dart';

void main() => runApp(const FullShelvesApp());

class FullShelvesApp extends StatefulWidget {
  const FullShelvesApp({super.key});
  @override
  State<FullShelvesApp> createState() => _FullShelvesAppState();
}

class _FullShelvesAppState extends State<FullShelvesApp> {
  final demo = DemoStore();
  @override
  void dispose() { demo.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FullShelves',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF226B51)),
      appBarTheme: const AppBarTheme(centerTitle: false),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    ),
    home: StorePickerScreen(demo: demo),
  );
}
