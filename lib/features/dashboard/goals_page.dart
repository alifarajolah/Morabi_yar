import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/storage/local_db.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('جدول اهداف'),
        actions: [
          IconButton(
            onPressed: _addGoal,
            icon: const Icon(Icons.add),
            tooltip: 'افزودن ستون',
          )
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<Box>(
          valueListenable: LocalDb.instance.listenableBox(DbBoxes.goals),
          builder: (context, box, _) {
            final List goals = (box.get('criteria') ?? <String>[]) as List;
            final criteria = goals.map((e) => e.toString()).toList();

            if (criteria.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: EmptyState(
                  title: 'ستون‌های اهداف تعریف نشده',
                  subtitle:
                      'چند هدف/معیار اضافه کنید تا در بخش ارزیابی از آن استفاده شود.',
                  icon: Icons.flag_outlined,
                  action: FilledButton.icon(
                    onPressed: _addGoal,
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن هدف'),
                  ),
                ),
              );
            }

            return ReorderableListView(
              padding: const EdgeInsets.all(16),
              onReorder: (oldIndex, newIndex) async {
                var ni = newIndex;
                if (ni > oldIndex) ni -= 1;
                final item = criteria.removeAt(oldIndex);
                criteria.insert(ni, item);
                await box.put('criteria', criteria);
              },
              children: [
                for (final c in criteria)
                  Container(
                    key: ValueKey(c),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: cs.surface,
                      border: Border.all(color: cs.primary.withOpacity(0.08)),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.drag_handle),
                      title: Text(c, style: const TextStyle(fontWeight: FontWeight.w800)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: cs.secondary,
                        onPressed: () async {
                          criteria.remove(c);
                          await box.put('criteria', criteria);
                        },
                      ),
                      onTap: () => _editGoal(c, criteria),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _addGoal() async {
    final ctrl = TextEditingController();
    final res = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('افزودن هدف/معیار'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'عنوان ستون'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('افزودن')),
        ],
      ),
    );

    if (res == null || res.isEmpty) return;

    final box = LocalDb.instance.box(DbBoxes.goals);
    final List goals = (box.get('criteria') ?? <String>[]) as List;
    final criteria = goals.map((e) => e.toString()).toList();
    criteria.add(res);
    await box.put('criteria', criteria);
  }

  Future<void> _editGoal(String current, List<String> criteria) async {
    final ctrl = TextEditingController(text: current);
    final res = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ویرایش ستون'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'عنوان'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('ذخیره')),
        ],
      ),
    );

    if (res == null || res.isEmpty) return;

    final box = LocalDb.instance.box(DbBoxes.goals);
    final idx = criteria.indexOf(current);
    if (idx >= 0) {
      criteria[idx] = res;
      await box.put('criteria', criteria);
    }
  }
}
