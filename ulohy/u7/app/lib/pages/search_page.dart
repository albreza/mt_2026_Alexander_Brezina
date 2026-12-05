import 'dart:async';
import 'package:flutter/material.dart';
import '../models/city.dart';
import '../services/weather_api.dart';

// Obrazovka vyhľadávania miest. Stav potrebuje kvôli vstupu, načítavaniu a výsledkom.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.api, required this.isSaved});
  final WeatherApi api;
  final bool Function(City) isSaved;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _text = TextEditingController();
  Timer? _debounce;
  int _request = 0;
  List<City> _results = [];
  bool _loading = false, _searched = false;
  String? _error;

  // Debounce: zruší predchádzajúci časovač a počká 450 ms, aby neposielal požiadavku po každom znaku.
  void _changed(String input) {
    _debounce?.cancel();
    final request = ++_request;
    final query = input.trim();
    setState(() { _results = []; _error = null; _searched = false; _loading = query.length >= 2; });
    if (query.length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(query, request));
  }

  // Asynchrónne vyhľadanie miest cez API. Číslo požiadavky zabráni prepísaniu novších výsledkov staršími.
  Future<void> _search(String query, int request) async {
    try {
      final results = await widget.api.search(query);
      // Výsledok ignorujeme, ak obrazovka zanikla alebo už používateľ zadal novší dotaz.
      if (!mounted || request != _request) return;
      setState(() { _results = results; _searched = true; _loading = false; });
    } catch (e) {
      // Výsledok ignorujeme, ak obrazovka zanikla alebo už používateľ zadal novší dotaz.
      if (!mounted || request != _request) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  // Zruší časovač a uvoľní controller textového poľa.
  void dispose() { _debounce?.cancel(); _text.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pridať mesto')),
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.all(16), child: TextField(
        controller: _text, autofocus: true, onChanged: _changed,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(labelText: 'Názov mesta', hintText: 'Napr. Žilina',
          prefixIcon: const Icon(Icons.search), suffixIcon: IconButton(
            tooltip: 'Vymazať', onPressed: () { _text.clear(); _changed(''); }, icon: const Icon(Icons.close)),
          border: const OutlineInputBorder()),
      )),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Text(_error!), TextButton(onPressed: () => _changed(_text.text), child: const Text('Skúsiť znova')),
      ])),
      if (!_loading && _error == null && _results.isEmpty)
        Padding(padding: const EdgeInsets.all(24), child: Text(_searched ? 'Nenašli sa žiadne mestá.' : 'Zadaj aspoň dva znaky.')),
      Expanded(child: ListView.separated(itemCount: _results.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final city = _results[index];
          // Už uložené mesto nie je možné vybrať znova. Výber sa vráti cez Navigator.pop.
          final saved = widget.isSaved(city);
          return ListTile(leading: const Icon(Icons.location_on_outlined),
            title: Text(city.name), subtitle: Text(city.region),
            trailing: Icon(saved ? Icons.check_circle_outline : Icons.add_circle_outline),
            enabled: !saved, onTap: saved ? null : () => Navigator.pop(context, city));
        })),
      const Padding(padding: EdgeInsets.all(12), child: Text('Vyhľadávanie: Open-Meteo / GeoNames', style: TextStyle(fontSize: 11))),
    ])),
  );
}
