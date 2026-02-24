import 'package:flutter/material.dart';

import '../../core/utils/last_active_mixin.dart';
import 'session_attendance_page.dart';

class ClassAttendancePage extends StatefulWidget {
  const ClassAttendancePage({super.key});

  @override
  State<ClassAttendancePage> createState() => _ClassAttendancePageState();
}

class _ClassAttendancePageState extends State<ClassAttendancePage>
    with LastActiveMixin {
  String _classType = 'futsal'; // futsal / wednesday

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حضور و غیاب کلاسی')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'futsal', label: Text('فوتسال (شنبه‌ها)')),
                  ButtonSegment(value: 'wednesday', label: Text('کلاس (چهارشنبه‌ها)')),
                ],
                selected: {_classType},
                onSelectionChanged: (s) => setState(() => _classType = s.first),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  _SeasonTile(
                    title: 'تابستان',
                    sessions: 12,
                    onTap: () => _openSeason(context, 'summer', 12),
                  ),
                  _SeasonTile(
                    title: 'پاییز',
                    sessions: 10,
                    onTap: () => _openSeason(context, 'autumn', 10),
                  ),
                  _SeasonTile(
                    title: 'زمستان',
                    sessions: 7,
                    onTap: () => _openSeason(context, 'winter', 7),
                  ),
                  _SeasonTile(
                    title: 'بهار',
                    sessions: 7,
                    onTap: () => _openSeason(context, 'spring', 7),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSeason(BuildContext context, String seasonKey, int count) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SessionAttendancePage(
          classType: _classType,
          seasonKey: seasonKey,
          sessionsCount: count,
        ),
      ),
    );
  }
}

class _SeasonTile extends StatelessWidget {
  const _SeasonTile({required this.title, required this.sessions, required this.onTap});

  final String title;
  final int sessions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: cs.surface,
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
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('تعداد جلسات: $sessions'),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}
