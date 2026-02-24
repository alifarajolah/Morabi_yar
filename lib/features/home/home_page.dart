import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';

import '../../core/utils/jalali.dart';
import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/three_d_button.dart';
import '../../data/models/program_event.dart';
import '../../data/models/task.dart';
import '../../data/storage/local_db.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مربی‌یار'),
        leading: const Padding(
          padding: EdgeInsets.only(right: 12),
          child: Icon(FontAwesomeIcons.mosque),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/user'),
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'پنل کاربری',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ThreeDButton(
                onTap: () => context.push('/dashboard'),
                title: 'میزکار',
                subtitle: 'اهداف، حضور و غیاب، امتیازات، ارزیابی و پیوست‌ها',
                icon: FontAwesomeIcons.tableColumns,
              ),
              const SizedBox(height: 12),
              ThreeDButton(
                onTap: () => context.push('/programs'),
                title: 'برنامه‌ها',
                subtitle: 'جلسه اولیا، اردو و ویژه برنامه‌ها + خروجی اکسل',
                icon: FontAwesomeIcons.calendarCheck,
              ),
              const SizedBox(height: 12),
              ThreeDButton(
                onTap: () => context.push('/user'),
                title: 'پنل کاربری',
                subtitle: 'یادآوری‌ها، مدیریت کارها، تنظیمات ترم و امنیت',
                icon: FontAwesomeIcons.userShield,
              ),
              const SizedBox(height: 18),

              // دستیار هوشمند (آفلاین)
              ValueListenableBuilder<Box>(
                valueListenable: LocalDb.instance.listenableBox(DbBoxes.events),
                builder: (context, eBox, _) {
                  return ValueListenableBuilder<Box>(
                    valueListenable: LocalDb.instance.listenableBox(DbBoxes.tasks),
                    builder: (context, tBox, _) {
                      final now = DateTime.now();

                      final events = eBox.values
                          .whereType<Map>()
                          .map(ProgramEvent.fromJson)
                          .where((e) =>
                              e.dateTime.isAfter(now.subtract(const Duration(hours: 1))))
                          .toList()
                        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
                      final nextEvent = events.isNotEmpty ? events.first : null;

                      final tasks = tBox.values
                          .whereType<Map>()
                          .map(TaskItem.fromJson)
                          .where((t) => !t.done)
                          .toList()
                        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
                      final pendingCount = tasks.length;
                      final nextTask = tasks.isNotEmpty ? tasks.first : null;

                      String message =
                          'مربی‌یار با طراحی هوشمند و کاملاً آفلاین، کمک می‌کند هیچ نکته‌ای از مسجد و کلاس‌ها جا نماند.';
                      if (nextEvent != null) {
                        final d = formatDaysToEvent(nextEvent.dateTime, now);
                        message =
                            'پیشنهاد مربی‌یار: $d ${programTypeLabel(nextEvent.type)} دارید (${nextEvent.title}). قبلش لیست حضور و غیاب و نکات را آماده کنید.';
                      }
                      if (pendingCount > 0 && nextTask != null) {
                        final left = formatCountdown(nextTask.dueAt, now);
                        message +=
                            '\n\nهمچنین $pendingCount کار انجام‌نشده دارید. نزدیک‌ترین: «${nextTask.title}» (مانده: $left).';
                      }

                      return SectionCard(
                        title: 'دستیار هوشمند',
                        leading: Icon(Icons.auto_awesome, color: cs.primary),
                        child: Text(message),
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 12),

              // روزشمار (برنامه‌های آینده)
              ValueListenableBuilder<Box>(
                valueListenable: LocalDb.instance.listenableBox(DbBoxes.events),
                builder: (context, box, _) {
                  final now = DateTime.now();
                  final events = box.values
                      .whereType<Map>()
                      .map(ProgramEvent.fromJson)
                      .toList()
                    ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

                  final upcoming = events
                      .where((e) => e.dateTime.isAfter(now.subtract(const Duration(hours: 1))))
                      .take(5)
                      .toList();

                  return SectionCard(
                    title: 'روزشمار برنامه‌ها',
                    leading: Icon(FontAwesomeIcons.hourglassHalf, color: cs.primary),
                    trailing: TextButton(
                      onPressed: () => context.push('/programs'),
                      child: const Text('همه'),
                    ),
                    child: upcoming.isEmpty
                        ? EmptyState(
                            title: 'برنامه‌ای ثبت نشده',
                            subtitle: 'از بخش «برنامه‌ها» جلسه/اردو/ویژه برنامه اضافه کنید.',
                            icon: Icons.event_busy,
                            action: FilledButton.icon(
                              onPressed: () => context.push('/programs'),
                              icon: const Icon(Icons.add),
                              label: const Text('رفتن به برنامه‌ها'),
                            ),
                          )
                        : Column(
                            children: upcoming.map((e) {
                              final dayText = formatDaysToEvent(e.dateTime, now);
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: cs.primary.withOpacity(0.10),
                                  ),
                                  child: Icon(
                                    e.type == ProgramType.parentsMeeting
                                        ? FontAwesomeIcons.peopleGroup
                                        : e.type == ProgramType.camp
                                            ? FontAwesomeIcons.tents
                                            : FontAwesomeIcons.star,
                                    color: cs.primary,
                                    size: 18,
                                  ),
                                ),
                                title: Text('${programTypeLabel(e.type)}: ${e.title}'),
                                subtitle: Text('${dayText} • ${formatJalaliDateTime(e.dateTime)}'),
                                trailing: const Icon(Icons.chevron_left),
                                onTap: () => context.push('/program/${e.id}'),
                              );
                            }).toList(),
                          ),
                  );
                },
              ),

              const SizedBox(height: 12),

              // کارها (انجام شده/نشده)
              ValueListenableBuilder<Box>(
                valueListenable: LocalDb.instance.listenableBox(DbBoxes.tasks),
                builder: (context, box, _) {
                  final tasks = box.values
                      .whereType<Map>()
                      .map(TaskItem.fromJson)
                      .toList()
                    ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

                  final pending = tasks.where((t) => !t.done).toList();
                  final done = tasks.where((t) => t.done).toList();

                  return SectionCard(
                    title: 'کارها (کلاس‌ها، پیگیری‌ها و...)',
                    leading: Icon(Icons.checklist_rtl, color: cs.primary),
                    trailing: TextButton(
                      onPressed: () => context.push('/tasks'),
                      child: const Text('مدیریت'),
                    ),
                    child: Column(
                      children: [
                        if (pending.isEmpty && done.isEmpty)
                          EmptyState(
                            title: 'هنوز کاری ثبت نشده',
                            subtitle: 'از بخش «مدیریت» کار جدید اضافه کنید.',
                            icon: Icons.add_task,
                            action: FilledButton.icon(
                              onPressed: () => context.push('/tasks'),
                              icon: const Icon(Icons.add),
                              label: const Text('افزودن کار'),
                            ),
                          )
                        else ...[
                          _TaskMiniList(title: 'انجام نشده', tasks: pending),
                          const SizedBox(height: 10),
                          _TaskMiniList(title: 'انجام شده', tasks: done, doneList: true),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskMiniList extends StatelessWidget {
  const _TaskMiniList({
    required this.title,
    required this.tasks,
    this.doneList = false,
  });

  final String title;
  final List<TaskItem> tasks;
  final bool doneList;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final show = tasks.take(4).toList();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: doneList ? cs.primary.withOpacity(0.06) : cs.secondary.withOpacity(0.05),
        border: Border.all(color: cs.primary.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: cs.surface,
                ),
                child: Text(
                  toPersianDigits(tasks.length.toString()),
                  style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (tasks.isEmpty)
            Text(
              doneList ? 'هنوز کاری تکمیل نشده.' : 'همه کارها انجام شده!',
              style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
            )
          else
            Column(
              children: show.map((t) {
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    doneList ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: doneList ? cs.primary : cs.secondary,
                  ),
                  title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${taskCategoryLabel(t.category)} • ${formatJalaliDateTime(t.dueAt)}'),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
