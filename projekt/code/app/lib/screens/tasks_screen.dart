import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.demo});
  final DemoStore demo;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

/// The dialog returns a complete, validated value rather than controllers
/// whose lifecycle could overlap with the dialog closing animation.
class _NewTaskInput {
  const _NewTaskInput(this.title, this.zone, this.assignee);
  final String title;
  final String zone;
  final String assignee;
}

class _TasksScreenState extends State<TasksScreen> {
  bool onlyOpen = true;

  Future<void> createTask() async {
    final formKey = GlobalKey<FormState>();
    String title = '';
    String zone = 'Chladené';
    String assignee = 'Martin';

    final input = await showDialog<_NewTaskInput>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pridať pracovnú úlohu'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Názov úlohy'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Zadaj názov úlohy.'
                      : null,
                  onSaved: (value) => title = (value ?? '').trim(),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: 'Chladené',
                  decoration: const InputDecoration(labelText: 'Sekcia'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Zadaj sekciu.'
                      : null,
                  onSaved: (value) => zone = (value ?? '').trim(),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: 'Martin',
                  decoration: const InputDecoration(labelText: 'Prideliť komu'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Zadaj zamestnanca.'
                      : null,
                  onSaved: (value) => assignee = (value ?? '').trim(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Zrušiť'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              formKey.currentState!.save();
              Navigator.of(dialogContext).pop(_NewTaskInput(title, zone, assignee));
            },
            child: const Text('Pridať'),
          ),
        ],
      ),
    );
    if (!mounted || input == null) return;
    widget.demo.addTask(input.title, input.zone, input.assignee);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.demo.work.where((t) => !onlyOpen || !t.done).toList();
    return Stack(children: [
      ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 86), children: [
        const ScreenHeader('Pracovné úlohy', 'Úlohy pridelené zamestnancom predajne.'),
        Row(children: [
          FilterChip(label: const Text('Iba otvorené'), selected: onlyOpen,
            onSelected: (value) => setState(() => onlyOpen = value)),
          const SizedBox(width: 8),
          Text('${tasks.length} úloh'),
        ]),
        const SizedBox(height: 8),
        if (tasks.isEmpty) const Padding(padding: EdgeInsets.all(28),
          child: Center(child: Text('Žiadne úlohy v tomto zobrazení.'))),
        for (final task in tasks) Card(child: CheckboxListTile(
          title: Text(task.title), subtitle: Text('${task.zone} · ${task.assignee}'),
          value: task.done, onChanged: (value) => widget.demo.toggleTask(task, value ?? false),
          secondary: Icon(task.done ? Icons.check_circle_outline : Icons.pending_actions_outlined),
        )),
      ]),
      if (widget.demo.manager) Positioned(right: 16, bottom: 14, child: FloatingActionButton.extended(
        heroTag: 'addTask', icon: const Icon(Icons.add_task), label: const Text('Nová úloha'),
        onPressed: createTask)),
    ]);
  }
}
