import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/kid.dart';
import '../../data/storage/local_db.dart';

class SingleSessionAttendancePage extends StatefulWidget {
  const SingleSessionAttendancePage({
    super.key,
    required this.sessionKey,
    required this.title,
  });

  final String sessionKey;
  final String title;

  @override
  State<SingleSessionAttendancePage> createState() =>
      _SingleSessionAttendancePageState();
}

class _SingleSessionAttendancePageState extends State<SingleSessionAttendancePage>
    with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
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
                  subtitle: 'ابتدا لیست کلاسی را کامل کنید.',
                  icon: Icons.groups_outlined,
                ),
              );
            }

            return ValueListenableBuilder<Box>(
              valueListenable:
                  LocalDb.instance.listenableBox(DbBoxes.attendance),
              builder: (context, attBox, _) {
                final raw = attBox.get(widget.sessionKey);
                final map = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

                final presentCount = kids.where((k) => map[k.id] == true).length;

                return Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: cs.primary.withOpacity(0.08),
                        border: Border.all(color: cs.primary.withOpacity(0.10)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.summarize_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'حاضر: $presentCount از ${kids.length}',
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: kids.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final k = kids[i];
                          final present = map[k.id] == true;

                          return Container(
                            decoration: BoxDecoration(
                              color: cs.surface,
                              borderRadius: BorderRadius.circular(18),
                              border:
                                  Border.all(color: cs.primary.withOpacity(0.08)),
                            ),
                            child: CheckboxListTile(
                              value: present,
                              onChanged: (v) async {
                                map[k.id] = v == true;
                                await attBox.put(widget.sessionKey, map);
                              },
                              title: Text(
                                k.fullName,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(present ? 'حاضر' : 'غایب'),
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
