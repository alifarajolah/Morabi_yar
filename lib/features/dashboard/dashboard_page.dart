import 'package:flutter/material.dart';

import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/three_d_button.dart';
import 'goals_page.dart';
import 'class_attendance_page.dart';
import 'points_page.dart';
import 'evaluation_page.dart';
import 'kid_notes_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('میزکار')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ThreeDButton(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GoalsPage()),
                ),
                title: 'اهداف',
                subtitle: 'ساخت جدول اهداف (ستون‌ها) برای ارزیابی',
                icon: Icons.flag_outlined,
              ),
              const SizedBox(height: 12),
              ThreeDButton(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ClassAttendancePage()),
                ),
                title: 'حضور و غیاب کلاسی',
                subtitle:
                    'چهار فصل (تابستان/پاییز/زمستان/بهار) + جلسات فوتسال شنبه و کلاس چهارشنبه',
                icon: Icons.fact_check_outlined,
              ),
              const SizedBox(height: 12),
              ThreeDButton(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PointsPage()),
                ),
                title: 'امتیازات، اذان و تکبیر',
                subtitle:
                    'برای جلسات چهارشنبه: امتیاز (۲/۴/۶/۸ ستاره) + اذان (ماه) + تکبیر (بلندگو)',
                icon: Icons.stars_outlined,
              ),
              const SizedBox(height: 12),
              ThreeDButton(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EvaluationPage()),
                ),
                title: 'ارزیابی',
                subtitle:
                    'بر اساس جدول اهداف، به هر کودک از ۱ تا ۱۰ امتیاز دهید و نمره نهایی را ببینید',
                icon: Icons.assessment_outlined,
              ),
              const SizedBox(height: 12),
              ThreeDButton(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const KidNotesPage()),
                ),
                title: 'پیوست / نکات مربی',
                subtitle: 'یادداشت آزاد مربی برای هر کودک (بایگانی)',
                icon: Icons.attachment_outlined,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
