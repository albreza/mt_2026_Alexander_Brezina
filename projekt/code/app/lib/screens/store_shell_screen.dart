import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import 'dashboard_screen.dart';
import 'inventory_screen.dart';
import 'tasks_screen.dart';
import 'layouts_screen.dart';
import 'team_screen.dart';
import 'activity_screen.dart';
import 'scanner_preview_screen.dart';

class StoreShellScreen extends StatefulWidget {
  const StoreShellScreen({super.key, required this.demo});
  final DemoStore demo;
  @override
  State<StoreShellScreen> createState() => _StoreShellScreenState();
}

class _StoreShellScreenState extends State<StoreShellScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.demo, builder: (context, _) {
    final pages = <Widget>[
      DashboardScreen(demo: widget.demo, goTab: (i) => setState(() => tab = i)),
      InventoryScreen(demo: widget.demo), TasksScreen(demo: widget.demo),
      LayoutsScreen(demo: widget.demo), TeamScreen(demo: widget.demo),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(widget.demo.activeStore.name,
        maxLines: 1, overflow: TextOverflow.ellipsis), actions: [
        PopupMenuButton<String>(tooltip: 'Ďalšie možnosti',
          onSelected: (value) {
            if (value == 'scanner') {
              Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => const ScannerPreviewScreen()));
            } else if (value == 'activity') {
              Navigator.push(context, MaterialPageRoute<void>(
                builder: (_) => ActivityScreen(demo: widget.demo)));
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'scanner', child: Text('Ukážka skenera')),
            PopupMenuItem(value: 'activity', child: Text('História aktivít')),
          ]),
        IconButton(tooltip: 'Zmeniť predajňu', icon: const Icon(Icons.swap_horiz),
          onPressed: () => Navigator.pop(context)),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 4), child: Row(children: [
          Expanded(child: Text('Ukážková rola: ${widget.demo.manager ? 'Vedúci' : 'Zamestnanec'}',
            style: Theme.of(context).textTheme.labelMedium)),
          const Text('Vedúci'),
          Switch(value: widget.demo.manager, onChanged: widget.demo.toggleRole),
        ])),
        Expanded(child: IndexedStack(index: tab, children: pages)),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab, onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Prehľad'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Zásoby'),
          NavigationDestination(icon: Icon(Icons.task_alt_outlined), selectedIcon: Icon(Icons.task_alt), label: 'Úlohy'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'Plány'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Tím'),
        ],
      ),
    );
  });
}
