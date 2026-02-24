import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/utils/jalali.dart';
import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/task.dart';
import '../../data/storage/local_db.dart';
import 'task_editor_page.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> with LastActiveMixin {
  TaskCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('کارها'),
        actions: [
          IconButton(
            onPressed: () async {
              final created = await Navigator.of(context).push<TaskItem?>(
                MaterialPageRoute(builder: (_) => const TaskEditorPage()),
              );
              if (created != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('کار ذخیره شد.')),
                );
              }
            },
            icon: const Icon(Icons.add),
            tooltip: 'افزودن کار',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('همه'),
                    selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                  const SizedBox(width: 8),
                  ...TaskCategory.values.map((c) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(taskCategoryLabel(c)),
                        selected: _filter == c,
                        onSelected: (_) => setState(() => _filter = c),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<Box>(
                valueListenable: LocalDb.instance.listenableBox(DbBoxes.tasks),
                builder: (context, box, _) {
                  final all = box.values
                      .whereType<Map>()
                      .map(TaskItem.fromJson)
                      .toList()
                    ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

                  final tasks = _filter == null
                      ? all
                      : all.where((t) => t.category == _filter).toList();

                  if (tasks.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: EmptyState(
                        title: 'چیزی برای نمایش نیست',
                        subtitle: 'با دکمه + یک کار جدید اضافه کنید.',
                        icon: Icons.task_alt,
                        action: FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const TaskEditorPage()),
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('افزودن کار'),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: tasks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final t = tasks[i];
                      return Container(
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cs.primary.withOpacity(0.08)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 18,
                              offset: const Offset(0, 10),
                            )
                          ],
                        ),
                        child: ListTile(
                          leading: IconButton(
                            icon: Icon(
                              t.done ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: t.done ? cs.primary : cs.secondary,
                            ),
                            onPressed: () {
                              box.put(t.id, t.copyWith(done: !t.done).toJson());
                            },
                          ),
                          title: Text(
                            t.title,
                            style: TextStyle(
                              decoration: t.done ? TextDecoration.lineThrough : null,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            '${taskCategoryLabel(t.category)} • موعد: ${formatJalaliDateTime(t.dueAt)}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'edit') {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => TaskEditorPage(existing: t),
                                  ),
                                );
                              } else if (v == 'delete') {
                                await box.delete(t.id);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                              PopupMenuItem(value: 'delete', child: Text('حذف')),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
