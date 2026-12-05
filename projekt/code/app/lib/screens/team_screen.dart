import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';

class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key, required this.demo});
  final DemoStore demo;
  @override
  Widget build(BuildContext context) {
    final members = demo.team.where((m) => !m.pending).toList();
    final pending = demo.team.where((m) => m.pending).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const ScreenHeader('Tím predajne', 'Zamestnanci, roly a žiadosti o prístup.'),
      Text('Členovia tímu (${members.length})', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (members.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Zatiaľ nie sú členovia tímu.')),
      for (final member in members) Card(child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(member.name), subtitle: Text(member.role),
        trailing: StatusPill(member.role),
      )),
      const SizedBox(height: 20),
      Text('Žiadosti o prístup (${pending.length})', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (pending.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Žiadne čakajúce žiadosti.')),
      for (final member in pending) Card(child: ListTile(
        title: Text(member.name), subtitle: const Text('Čaká na schválenie'),
        trailing: demo.manager ? TextButton(onPressed: () => demo.approve(member),
          child: const Text('Schváliť')) : const Icon(Icons.lock_outline),
      )),
      const SizedBox(height: 12),
      if (!demo.manager) const Text('Schvaľovanie zamestnancov je dostupné iba vedúcemu.'),
    ]);
  }
}
