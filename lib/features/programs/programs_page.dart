import 'dart:io';

import 'package:excel/excel.dart' as ex;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/jalali.dart';
import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_card.dart';
import '../../data/models/event_kid_note.dart';
import '../../data/models/kid.dart';
import '../../data/models/program_event.dart';
import '../../data/models/task.dart';
import '../../data/storage/local_db.dart';

class ProgramsPage extends StatefulWidget {
  const ProgramsPage({super.key});

  @override
  State<ProgramsPage> createState() => _ProgramsPageState();
}

class _ProgramsPageState extends State<ProgramsPage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('برنامه‌ها'),
        actions: [
          IconButton(
            onPressed: _addEvent,
            icon: const Icon(Icons.add),
            tooltip: 'افزودن برنامه',
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<Box>(
          valueListenable: LocalDb.instance.listenableBox(DbBoxes.events),
          builder: (context, box, _) {
            final events = box.values
                .whereType<Map>()
                .map(ProgramEvent.fromJson)
                .toList()
              ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

            if (events.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: EmptyState(
                  title: 'برنامه‌ای ثبت نشده',
                  subtitle: 'جلسه اولیا، اردو یا ویژه برنامه را اضافه کنید.',
                  icon: Icons.event_note,
                  action: FilledButton.icon(
                    onPressed: _addEvent,
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن برنامه'),
                  ),
                ),
              );
            }

            final meetings =
                events.where((e) => e.type == ProgramType.parentsMeeting).toList();
            final camps =
                events.where((e) => e.type == ProgramType.camp).toList();
            final specials =
                events.where((e) => e.type == ProgramType.special).toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SectionCard(
                    title: 'جلسه اولیا',
                    leading: Icon(Icons.people_alt_outlined, color: cs.primary),
                    trailing: TextButton(
                      onPressed:
                          meetings.isEmpty ? null : _exportAllParentsMeetings,
                      child: const Text('گزارش کلی (اکسل)'),
                    ),
                    child: meetings.isEmpty
                        ? Text(
                            'هنوز جلسه اولیا ثبت نشده.',
                            style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
                          )
                        : _EventList(
                            events: meetings,
                            onTap: (e) => context.push('/program/${e.id}'),
                          ),
                  ),
                  SectionCard(
                    title: 'اردو',
                    leading:
                        Icon(Icons.emoji_nature_outlined, color: cs.primary),
                    child: camps.isEmpty
                        ? Text(
                            'هنوز اردویی ثبت نشده.',
                            style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
                          )
                        : _EventList(
                            events: camps,
                            onTap: (e) => context.push('/program/${e.id}'),
                          ),
                  ),
                  SectionCard(
                    title: 'ویژه برنامه‌ها',
                    leading: Icon(Icons.star_outline, color: cs.primary),
                    child: specials.isEmpty
                        ? Text(
                            'هنوز ویژه برنامه‌ای ثبت نشده.',
                            style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
                          )
                        : _EventList(
                            events: specials,
                            onTap: (e) => context.push('/program/${e.id}'),
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _addEvent() async {
    final type = await showModalBottomSheet<ProgramType>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.people_alt_outlined),
                title: const Text('جلسه اولیا'),
                onTap: () => Navigator.pop(context, ProgramType.parentsMeeting),
              ),
              ListTile(
                leading: const Icon(Icons.emoji_nature_outlined),
                title: const Text('اردو'),
                onTap: () => Navigator.pop(context, ProgramType.camp),
              ),
              ListTile(
                leading: const Icon(Icons.star_outline),
                title: const Text('ویژه برنامه'),
                onTap: () => Navigator.pop(context, ProgramType.special),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );

    if (type == null) return;

    final created = await Navigator.of(context).push<ProgramEvent?>(
      MaterialPageRoute(builder: (_) => _EventEditorPage(type: type)),
    );

    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برنامه ذخیره شد.')),
      );
    }
  }

  /// گزارش کلی جلسه‌های اولیا (اکسل)
  Future<void> _exportAllParentsMeetings() async {
    final eventsBox = LocalDb.instance.box(DbBoxes.events);
    final kidsBox = LocalDb.instance.box(DbBoxes.kids);
    final notesBox = LocalDb.instance.box(DbBoxes.eventKidNotes);

    final meetings = eventsBox.values
        .whereType<Map>()
        .map(ProgramEvent.fromJson)
        .where((e) => e.type == ProgramType.parentsMeeting)
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    final kids = kidsBox.values
        .whereType<Map>()
        .map(Kid.fromJson)
        .toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

    if (meetings.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('هیچ جلسه اولیایی برای گزارش کلی وجود ندارد.')),
      );
      return;
    }

    if (kids.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابتدا از پنل کاربری، لیست کلاسی را تکمیل کنید.')),
      );
      return;
    }

    final excel = ex.Excel.createExcel();
    final sheet = excel['جلسات اولیا'];

    sheet.appendRow([
      ex.TextCellValue('تاریخ'),
      ex.TextCellValue('عنوان جلسه'),
      ex.TextCellValue('نام کودک'),
      ex.TextCellValue('حضور'),
      ex.TextCellValue('درخواست خانواده'),
      ex.TextCellValue('نکات'),
    ]);

    for (final m in meetings) {
      for (final k in kids) {
        final key = '${m.id}|${k.id}';
        final raw = notesBox.get(key);
        final note = raw is Map ? EventKidNote.fromJson(raw) : null;

        sheet.appendRow([
          ex.TextCellValue(formatJalaliDateTime(m.dateTime)),
          ex.TextCellValue(m.title),
          ex.TextCellValue(k.fullName),
          ex.TextCellValue((note?.attended ?? false) ? 'حاضر' : 'غایب'),
          ex.TextCellValue(note?.request ?? ''),
          ex.TextCellValue(note?.note ?? ''),
        ]);
      }
    }

    final bytes = excel.encode();
    if (bytes == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/گزارش_کلی_جلسات_اولیا.xlsx');
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'گزارش کلی جلسات اولیا (اکسل)');
  }
}

class _EventList extends StatelessWidget {
  const _EventList({required this.events, required this.onTap});

  final List<ProgramEvent> events;
  final void Function(ProgramEvent) onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: events.map((e) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: cs.surface,
            border: Border.all(color: cs.primary.withOpacity(0.08)),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: cs.primary.withOpacity(0.12),
              child: Icon(
                e.type == ProgramType.parentsMeeting
                    ? Icons.people_alt_outlined
                    : e.type == ProgramType.camp
                        ? Icons.emoji_nature_outlined
                        : Icons.star_outline,
                color: cs.primary,
              ),
            ),
            title:
                Text(e.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(
              '${formatJalaliDateTime(e.dateTime)}${e.location == null ? '' : ' • ${e.location}'}',
            ),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => onTap(e),
          ),
        );
      }).toList(),
    );
  }
}

class _EventEditorPage extends StatefulWidget {
  const _EventEditorPage({required this.type});

  final ProgramType type;

  @override
  State<_EventEditorPage> createState() => _EventEditorPageState();
}

class _EventEditorPageState extends State<_EventEditorPage> {
  final _titleCtrl = TextEditingController();
  final _locCtrl = TextEditingController();
  final _goalsCtrl = TextEditingController();

  late DateTime _dt;

  @override
  void initState() {
    super.initState();
    _dt = DateTime.now().add(const Duration(days: 1));
    _titleCtrl.text = widget.type == ProgramType.parentsMeeting
        ? 'جلسه اولیا'
        : widget.type == ProgramType.camp
            ? 'اردو'
            : 'ویژه برنامه';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locCtrl.dispose();
    _goalsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('افزودن ${programTypeLabel(widget.type)}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'عنوان',
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _locCtrl,
                decoration: const InputDecoration(
                  labelText: 'مکان (اختیاری)',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _goalsCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'اهداف/توضیحات (اختیاری)',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
              ),
              const SizedBox(height: 12),
              _DateTimePickerCard(
                dateTime: _dt,
                onChange: (v) => setState(() => _dt = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('ذخیره'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عنوان را وارد کنید.')),
      );
      return;
    }

    final id = const Uuid().v4();
    final now = DateTime.now();

    final event = ProgramEvent(
      id: id,
      type: widget.type,
      title: _titleCtrl.text.trim(),
      dateTime: _dt,
      location: _locCtrl.text.trim().isEmpty ? null : _locCtrl.text.trim(),
      goals: _goalsCtrl.text.trim().isEmpty ? null : _goalsCtrl.text.trim(),
      createdAt: now,
    );

    final eventsBox = LocalDb.instance.box(DbBoxes.events);
    await eventsBox.put(event.id, event.toJson());

    // افزودن یادآوری خودکار به کارها
    final tasksBox = LocalDb.instance.box(DbBoxes.tasks);
    final taskCat = event.type == ProgramType.parentsMeeting
        ? TaskCategory.parentsMeeting
        : event.type == ProgramType.camp
            ? TaskCategory.camp
            : TaskCategory.specialProgram;

    final task = TaskItem(
      id: const Uuid().v4(),
      title: 'یادآوری ${programTypeLabel(event.type)}: ${event.title}',
      category: taskCat,
      dueAt: event.dateTime,
      done: false,
      createdAt: now,
      description: event.location,
    );

    await tasksBox.put(task.id, task.toJson());

    if (!mounted) return;
    Navigator.of(context).pop(event);
  }
}

class _DateTimePickerCard extends StatelessWidget {
  const _DateTimePickerCard({required this.dateTime, required this.onChange});

  final DateTime dateTime;
  final ValueChanged<DateTime> onChange;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.primary.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'زمان: ${formatJalaliDateTime(dateTime)}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: dateTime,
                      firstDate: DateTime(now.year - 1),
                      lastDate: DateTime(now.year + 3),
                      helpText: 'انتخاب تاریخ',
                      cancelText: 'لغو',
                      confirmText: 'تأیید',
                    );
                    if (picked == null) return;
                    onChange(DateTime(
                        picked.year, picked.month, picked.day, dateTime.hour, dateTime.minute));
                  },
                  icon: const Icon(Icons.date_range),
                  label: const Text('تاریخ'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(dateTime),
                      helpText: 'انتخاب ساعت',
                      cancelText: 'لغو',
                      confirmText: 'تأیید',
                    );
                    if (picked == null) return;
                    onChange(DateTime(
                        dateTime.year, dateTime.month, dateTime.day, picked.hour, picked.minute));
                  },
                  icon: const Icon(Icons.access_time),
                  label: const Text('ساعت'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
