import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/evaluation.dart';
import '../../data/models/kid.dart';
import '../../data/storage/local_db.dart';
import 'evaluation_detail_page.dart';

class EvaluationPage extends StatefulWidget {
  const EvaluationPage({super.key});

  @override
  State<EvaluationPage> createState() => _EvaluationPageState();
}

class _EvaluationPageState extends State<EvaluationPage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('ارزیابی')),
      body: SafeArea(
        child: ValueListenableBuilder<Box>(
          valueListenable: LocalDb.instance.listenableBox(DbBoxes.goals),
          builder: (context, goalsBox, _) {
            final List goals = (goalsBox.get('criteria') ?? <String>[]) as List;
            final criteria = goals.map((e) => e.toString()).toList();

            if (criteria.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: EmptyState(
                  title: 'جدول اهداف خالی است',
                  subtitle: 'ابتدا از میزکار ← اهداف، چند ستون اضافه کنید.',
                  icon: Icons.flag_outlined,
                ),
              );
            }

            return ValueListenableBuilder<Box>(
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
                      LocalDb.instance.listenableBox(DbBoxes.evaluations),
                  builder: (context, evBox, _) {
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: kids.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final k = kids[i];
                        final raw = evBox.get(k.id);
                        final ev = raw is Map
                            ? KidEvaluation.fromJson(raw)
                            : KidEvaluation(kidId: k.id, scores: {});

                        final avg = ev.average;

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
                              'میانگین: ${avg.toStringAsFixed(1)} از ۱۰',
                            ),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => EvaluationDetailPage(
                                  kid: k,
                                  criteria: criteria,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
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
}
