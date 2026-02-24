import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../data/models/evaluation.dart';
import '../../data/models/kid.dart';
import '../../data/storage/local_db.dart';

class EvaluationDetailPage extends StatefulWidget {
  const EvaluationDetailPage({
    super.key,
    required this.kid,
    required this.criteria,
  });

  final Kid kid;
  final List<String> criteria;

  @override
  State<EvaluationDetailPage> createState() => _EvaluationDetailPageState();
}

class _EvaluationDetailPageState extends State<EvaluationDetailPage>
    with LastActiveMixin {
  late Map<String, int> _scores;

  @override
  void initState() {
    super.initState();
    final box = LocalDb.instance.box(DbBoxes.evaluations);
    final raw = box.get(widget.kid.id);
    final ev = raw is Map
        ? KidEvaluation.fromJson(raw)
        : KidEvaluation(kidId: widget.kid.id, scores: {});

    _scores = Map<String, int>.from(ev.scores);

    for (final c in widget.criteria) {
      _scores.putIfAbsent(c, () => 5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final avg = _scores.isEmpty
        ? 0
        : _scores.values.reduce((a, b) => a + b) / _scores.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('ارزیابی: ${widget.kid.fullName}'),
        actions: [
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.save),
            tooltip: 'ذخیره',
          )
        ],
      ),
      body: SafeArea(
        child: Column(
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
                      'نمره نهایی (میانگین): ${avg.toStringAsFixed(1)} از ۱۰',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: widget.criteria.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final c = widget.criteria[i];
                  final v = _scores[c] ?? 5;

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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c,
                                  style: const TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(99),
                                  color: cs.primary.withOpacity(0.10),
                                ),
                                child: Text('$v/10'),
                              ),
                            ],
                          ),
                          Slider(
                            value: v.toDouble(),
                            min: 1,
                            max: 10,
                            divisions: 9,
                            label: v.toString(),
                            onChanged: (nv) {
                              setState(() => _scores[c] = nv.round());
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('ذخیره ارزیابی'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final box = LocalDb.instance.box(DbBoxes.evaluations);
    final ev = KidEvaluation(kidId: widget.kid.id, scores: _scores);
    await box.put(widget.kid.id, ev.toJson());

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ارزیابی ذخیره شد.')),
    );
  }
}
