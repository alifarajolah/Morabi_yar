import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/kid.dart';
import '../../data/storage/local_db.dart';

class PointsPage extends StatefulWidget {
  const PointsPage({super.key});

  @override
  State<PointsPage> createState() => _PointsPageState();
}

class _PointsPageState extends State<PointsPage> with LastActiveMixin {
  String _seasonKey = 'summer';
  int _sessionIndex = 1;

  int _sessionCountForSeason(String s) {
    switch (s) {
      case 'summer':
        return 12;
      case 'autumn':
        return 10;
      case 'winter':
        return 7;
      case 'spring':
        return 7;
      default:
        return 10;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final count = _sessionCountForSeason(_seasonKey);
    if (_sessionIndex > count) _sessionIndex = 1;

    final sessionKey = 'wednesday:${_seasonKey}:${_sessionIndex}';

    return Scaffold(
      appBar: AppBar(title: const Text('امتیازات، اذان و تکبیر')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _seasonKey,
                          items: const [
                            DropdownMenuItem(value: 'summer', child: Text('تابستان')),
                            DropdownMenuItem(value: 'autumn', child: Text('پاییز')),
                            DropdownMenuItem(value: 'winter', child: Text('زمستان')),
                            DropdownMenuItem(value: 'spring', child: Text('بهار')),
                          ],
                          onChanged: (v) => setState(() => _seasonKey = v ?? _seasonKey),
                          decoration: const InputDecoration(
                            labelText: 'فصل',
                            prefixIcon: Icon(Icons.wb_sunny_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _sessionIndex,
                          items: List.generate(count, (i) => i + 1)
                              .map((i) => DropdownMenuItem(value: i, child: Text('جلسه $i')))
                              .toList(),
                          onChanged: (v) => setState(() => _sessionIndex = v ?? _sessionIndex),
                          decoration: const InputDecoration(
                            labelText: 'جلسه',
                            prefixIcon: Icon(Icons.event_note_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: cs.primary.withOpacity(0.06),
                            border: Border.all(color: cs.primary.withOpacity(0.10)),
                          ),
                          child: Text(
                            'کلید ذخیره: $sessionKey',
                            style: TextStyle(color: cs.onSurface.withOpacity(0.70)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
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
                    valueListenable: LocalDb.instance.listenableBox(DbBoxes.points),
                    builder: (context, pBox, _) {
                      final raw = pBox.get(sessionKey);
                      final map = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: kids.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final k = kids[i];
                          final row = map[k.id] is Map ? Map<String, dynamic>.from(map[k.id] as Map) : <String, dynamic>{};
                          final points = (row['points'] ?? 0) as int;
                          final azan = (row['azan'] ?? false) as bool;
                          final takbir = (row['takbir'] ?? false) as bool;

                          return Container(
                            decoration: BoxDecoration(
                              color: cs.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: cs.primary.withOpacity(0.08)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(k.fullName,
                                      style: const TextStyle(fontWeight: FontWeight.w900)),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _ToggleChip(
                                          label: 'اذان',
                                          icon: Icons.nightlight_round,
                                          value: azan,
                                          onChanged: (v) {
                                            row['azan'] = v;
                                            map[k.id] = row;
                                            pBox.put(sessionKey, map);
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _ToggleChip(
                                          label: 'تکبیر',
                                          icon: Icons.volume_up_outlined,
                                          value: takbir,
                                          onChanged: (v) {
                                            row['takbir'] = v;
                                            map[k.id] = row;
                                            pBox.put(sessionKey, map);
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Text('امتیاز:'),
                                      const SizedBox(width: 10),
                                      DropdownButton<int>(
                                        value: points,
                                        items: const [0, 2, 4, 6, 8]
                                            .map((p) => DropdownMenuItem(value: p, child: Text('$p')))
                                            .toList(),
                                        onChanged: (v) {
                                          row['points'] = v ?? 0;
                                          map[k.id] = row;
                                          pBox.put(sessionKey, map);
                                        },
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(child: _Stars(points: points)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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

class _Stars extends StatelessWidget {
  const _Stars({required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    final stars = (points ~/ 2).clamp(0, 4);
    return Row(
      children: List.generate(
        4,
        (i) => Icon(
          i < stars ? Icons.star : Icons.star_border,
          size: 18,
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: value ? cs.primary.withOpacity(0.12) : cs.surface,
          border: Border.all(color: cs.primary.withOpacity(0.10)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: value ? cs.primary : cs.onSurface.withOpacity(0.6)),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
            Icon(value ? Icons.check_circle : Icons.circle_outlined, size: 18, color: value ? cs.primary : cs.onSurface.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}
