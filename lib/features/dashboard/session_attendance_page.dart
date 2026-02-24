import 'package:flutter/material.dart';

import '../../core/utils/last_active_mixin.dart';
import 'single_session_attendance_page.dart';

class SessionAttendancePage extends StatefulWidget {
  const SessionAttendancePage({
    super.key,
    required this.classType,
    required this.seasonKey,
    required this.sessionsCount,
  });

  final String classType;
  final String seasonKey;
  final int sessionsCount;

  @override
  State<SessionAttendancePage> createState() => _SessionAttendancePageState();
}

class _SessionAttendancePageState extends State<SessionAttendancePage>
    with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${_classLabel(widget.classType)} • ${_seasonLabel(widget.seasonKey)}',
        ),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: widget.sessionsCount,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final index = i + 1;
            final sessionKey = '${widget.classType}:${widget.seasonKey}:$index';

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
                title: Text('جلسه ${index.toString()}',
                    style: const TextStyle(fontWeight: FontWeight.w900)),
                subtitle: Text('کلید: $sessionKey'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SingleSessionAttendancePage(
                      sessionKey: sessionKey,
                      title: '${_classLabel(widget.classType)} — ${_seasonLabel(widget.seasonKey)} — جلسه $index',
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _classLabel(String k) {
    return k == 'futsal' ? 'فوتسال (شنبه)' : 'کلاس (چهارشنبه)';
  }

  String _seasonLabel(String key) {
    switch (key) {
      case 'summer':
        return 'تابستان';
      case 'autumn':
        return 'پاییز';
      case 'winter':
        return 'زمستان';
      case 'spring':
        return 'بهار';
      default:
        return key;
    }
  }
}
