import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/kid.dart';
import '../../data/storage/local_db.dart';

class KidNotesPage extends StatefulWidget {
  const KidNotesPage({super.key});

  @override
  State<KidNotesPage> createState() => _KidNotesPageState();
}

class _KidNotesPageState extends State<KidNotesPage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('پیوست / نکات مربی')),
      body: SafeArea(
        child: ValueListenableBuilder<Box>(
          valueListenable: LocalDb.instance.listenableBox(DbBoxes.kids),
          builder: (context, kidsBox, _) {
            final kids = kidsBox.values
                .whereType<Map>()
                .map(Kid.fromJson)
                .toList()
              ..sort((a, b) => a.fullName.compareTo(b.fullName));

            if (kids.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: EmptyState(
                  title: 'لیست کلاسی خالی است',
                  subtitle: 'ابتدا لیست کلاسی را تکمیل کنید.',
                  icon: Icons.groups_outlined,
                ),
              );
            }

            return ValueListenableBuilder<Box>(
              valueListenable:
                  LocalDb.instance.listenableBox(DbBoxes.kidNotes),
              builder: (context, notesBox, _) {
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: kids.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final k = kids[i];
                    final note = (notesBox.get(k.id) ?? '').toString();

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
                        title: Text(k.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                        subtitle: Text(
                          note.isEmpty ? 'بدون یادداشت' : note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.edit_note),
                        onTap: () => _editNote(context, k, note),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _editNote(BuildContext context, Kid kid, String current) async {
    final ctrl = TextEditingController(text: current);

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('یادداشت برای: ${kid.fullName}'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(labelText: 'یادداشت مربی'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ذخیره')),
        ],
      ),
    );

    if (ok != true) return;

    final box = LocalDb.instance.box(DbBoxes.kidNotes);
    await box.put(kid.id, ctrl.text.trim());
  }
}
