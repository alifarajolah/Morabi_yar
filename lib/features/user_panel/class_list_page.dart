import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/kid.dart';
import '../../data/storage/local_db.dart';

class ClassListPage extends StatefulWidget {
  const ClassListPage({super.key});

  @override
  State<ClassListPage> createState() => _ClassListPageState();
}

class _ClassListPageState extends State<ClassListPage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('لیست کلاسی'),
        actions: [
          IconButton(
            onPressed: _addKid,
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'افزودن',
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<Box>(
          valueListenable: LocalDb.instance.listenableBox(DbBoxes.kids),
          builder: (context, box, _) {
            final kids = box.values
                .whereType<Map>()
                .map(Kid.fromJson)
                .toList()
              ..sort((a, b) => a.fullName.compareTo(b.fullName));

            if (kids.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: EmptyState(
                  title: 'لیست کلاسی خالی است',
                  subtitle: 'نام بچه‌ها را اضافه کنید تا حضور و غیاب و گزارش‌ها کامل شود.',
                  icon: Icons.groups_outlined,
                  action: FilledButton.icon(
                    onPressed: _addKid,
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن نام'),
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: kids.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final k = kids[i];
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
                      ),
                    ],
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.primary.withOpacity(0.12),
                      child: Text(
                        k.fullName.isEmpty ? '?' : k.fullName.characters.first,
                        style: TextStyle(color: cs.primary, fontWeight: FontWeight.w900),
                      ),
                    ),
                    title: Text(k.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      color: cs.secondary,
                      onPressed: () async {
                        await box.delete(k.id);
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _addKid() async {
    final ctrl = TextEditingController();

    final res = await showDialog<String?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('افزودن نام'),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(labelText: 'نام و نام خانوادگی کودک'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')),
            FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('افزودن')),
          ],
        );
      },
    );

    if (res == null || res.trim().isEmpty) return;

    final box = LocalDb.instance.box(DbBoxes.kids);
    final kid = Kid(id: const Uuid().v4(), fullName: res.trim());
    await box.put(kid.id, kid.toJson());
  }
}
