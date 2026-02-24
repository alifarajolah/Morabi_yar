import 'dart:io';

import 'package:excel/excel.dart' as ex;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

// NOTE: در نسخه‌ی اولیه قابلیت ضبط/پخش صدا حذف شده است تا پروژه روی نسخه‌های مختلف Flutter بدون خطا کامپایل شود.

import '../../core/utils/jalali.dart';
import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_card.dart';
import '../../data/models/event_kid_note.dart';
import '../../data/models/finance.dart';
import '../../data/models/kid.dart';
import '../../data/models/program_event.dart';
import '../../data/storage/local_db.dart';

class ProgramDetailPage extends StatefulWidget {
  const ProgramDetailPage({super.key, required this.eventId});

  final String eventId;

  @override
  State<ProgramDetailPage> createState() => _ProgramDetailPageState();
}

class _ProgramDetailPageState extends State<ProgramDetailPage>
    with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final eventsBox = LocalDb.instance.box(DbBoxes.events);

    return ValueListenableBuilder<Box>(
      valueListenable: LocalDb.instance.listenableBox(DbBoxes.events),
      builder: (context, box, _) {
        final raw = eventsBox.get(widget.eventId);
        if (raw is! Map) {
          return Scaffold(
            appBar: AppBar(title: const Text('جزئیات برنامه')),
            body: const Center(child: Text('برنامه پیدا نشد.')),
          );
        }

        final event = ProgramEvent.fromJson(raw);

        final tabs = _tabsFor(event.type);

        return DefaultTabController(
          length: tabs.length,
          child: Scaffold(
            appBar: AppBar(
              title: Text('${programTypeLabel(event.type)}: ${event.title}'),
              actions: [
                IconButton(
                  onPressed: () => _editEvent(event),
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'ویرایش',
                ),
                IconButton(
                  onPressed: () => _deleteEvent(event),
                  icon: Icon(Icons.delete_outline, color: cs.secondary),
                  tooltip: 'حذف',
                ),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabs: tabs.map((t) => Tab(text: t)).toList(),
              ),
            ),
            body: TabBarView(
              children: _buildTabViews(event),
            ),
          ),
        );
      },
    );
  }

  List<String> _tabsFor(ProgramType type) {
    switch (type) {
      case ProgramType.parentsMeeting:
        return ['حضور و غیاب', 'نکات', 'ضبط و گزارش'];
      case ProgramType.camp:
        return ['حضور و غیاب', 'نکات', 'هزینه‌ها'];
      case ProgramType.special:
        return ['حضور و غیاب', 'نکات'];
    }
  }

  List<Widget> _buildTabViews(ProgramEvent event) {
    final views = <Widget>[
      _AttendanceTab(event: event),
      _NotesTab(event: event),
    ];

    if (event.type == ProgramType.parentsMeeting) {
      views.add(_MeetingRecordAndReportTab(event: event));
    } else if (event.type == ProgramType.camp) {
      views.add(_FinanceTab(event: event));
    }

    return views;
  }

  Future<void> _deleteEvent(ProgramEvent event) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف برنامه'),
        content: Text('«${event.title}» حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final eventsBox = LocalDb.instance.box(DbBoxes.events);
    await eventsBox.delete(event.id);

    // پاکسازی یادداشت‌های مرتبط
    final notesBox = LocalDb.instance.box(DbBoxes.eventKidNotes);
    final keysToDelete = notesBox.keys
        .whereType<String>()
        .where((k) => k.startsWith('${event.id}|'))
        .toList();
    for (final k in keysToDelete) {
      await notesBox.delete(k);
    }

    // پاکسازی هزینه‌ها
    final financeBox = LocalDb.instance.box(DbBoxes.finance);
    final financeKeys = financeBox.keys
        .whereType<String>()
        .where((k) => k.startsWith('${event.id}|'))
        .toList();
    for (final k in financeKeys) {
      await financeBox.delete(k);
    }

    if (!mounted) return;
    context.pop();
  }

  Future<void> _editEvent(ProgramEvent event) async {
    final titleCtrl = TextEditingController(text: event.title);
    final locCtrl = TextEditingController(text: event.location ?? '');
    final goalsCtrl = TextEditingController(text: event.goals ?? '');
    DateTime dt = event.dateTime;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('ویرایش برنامه'),
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'عنوان'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: locCtrl,
                      decoration: const InputDecoration(labelText: 'مکان'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: goalsCtrl,
                      decoration: const InputDecoration(labelText: 'اهداف/توضیح'),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withOpacity(0.10)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'زمان: ${formatJalaliDateTime(dt)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            onPressed: () async {
                              final now = DateTime.now();
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: dt,
                                firstDate: DateTime(now.year - 1),
                                lastDate: DateTime(now.year + 3),
                              );
                              if (picked == null) return;
                              setState(() {
                                dt = DateTime(picked.year, picked.month, picked.day,
                                    dt.hour, dt.minute);
                              });
                            },
                            icon: const Icon(Icons.date_range),
                          ),
                          IconButton(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(dt),
                              );
                              if (picked == null) return;
                              setState(() {
                                dt = DateTime(dt.year, dt.month, dt.day, picked.hour,
                                    picked.minute);
                              });
                            },
                            icon: const Icon(Icons.access_time),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('لغو'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('ذخیره'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true) return;

    final eventsBox = LocalDb.instance.box(DbBoxes.events);
    final updated = event.copyWith(
      title: titleCtrl.text.trim(),
      location: locCtrl.text.trim().isEmpty ? null : locCtrl.text.trim(),
      goals: goalsCtrl.text.trim().isEmpty ? null : goalsCtrl.text.trim(),
      dateTime: dt,
    );

    await eventsBox.put(updated.id, updated.toJson());
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab({required this.event});

  final ProgramEvent event;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SectionCard(
              title: 'اطلاعات برنامه',
              leading: Icon(Icons.info_outline, color: cs.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('زمان: ${formatJalaliDateTime(event.dateTime)}'),
                  if (event.location != null) Text('مکان: ${event.location}'),
                  if (event.goals != null) ...[
                    const SizedBox(height: 6),
                    Text('اهداف/توضیح: ${event.goals}'),
                  ]
                ],
              ),
            ),
            const SizedBox(height: 12),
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
                    return EmptyState(
                      title: 'لیست کلاسی خالی است',
                      subtitle:
                          'از پنل کاربری ← تنظیمات ترم ← لیست کلاسی، نام بچه‌ها را وارد کنید.',
                      icon: Icons.groups_outlined,
                    );
                  }

                  return ValueListenableBuilder<Box>(
                    valueListenable:
                        LocalDb.instance.listenableBox(DbBoxes.eventKidNotes),
                    builder: (context, notesBox, _) {
                      return ListView.separated(
                        itemCount: kids.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final k = kids[i];
                          final key = '${event.id}|${k.id}';
                          final raw = notesBox.get(key);
                          final note = raw is Map
                              ? EventKidNote.fromJson(raw)
                              : EventKidNote(
                                  eventId: event.id,
                                  kidId: k.id,
                                  attended: false,
                                );

                          return Container(
                            decoration: BoxDecoration(
                              color: cs.surface,
                              borderRadius: BorderRadius.circular(18),
                              border:
                                  Border.all(color: cs.primary.withOpacity(0.08)),
                            ),
                            child: CheckboxListTile(
                              value: note.attended,
                              onChanged: (v) {
                                final updated = EventKidNote(
                                  eventId: event.id,
                                  kidId: k.id,
                                  attended: v ?? false,
                                  note: note.note,
                                  request: note.request,
                                );
                                notesBox.put(key, updated.toJson());
                              },
                              title: Text(
                                k.fullName,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              subtitle:
                                  Text(note.attended ? 'حاضر' : 'غایب'),
                              controlAffinity: ListTileControlAffinity.leading,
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

class _NotesTab extends StatelessWidget {
  const _NotesTab({required this.event});

  final ProgramEvent event;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ValueListenableBuilder<Box>(
          valueListenable: LocalDb.instance.listenableBox(DbBoxes.kids),
          builder: (context, kidsBox, _) {
            final kids = kidsBox.values
                .whereType<Map>()
                .map(Kid.fromJson)
                .toList()
              ..sort((a, b) => a.fullName.compareTo(b.fullName));

            if (kids.isEmpty) {
              return EmptyState(
                title: 'لیست کلاسی خالی است',
                subtitle:
                    'برای ثبت نکات، ابتدا لیست کلاسی را تکمیل کنید.',
                icon: Icons.groups_outlined,
              );
            }

            return ValueListenableBuilder<Box>(
              valueListenable:
                  LocalDb.instance.listenableBox(DbBoxes.eventKidNotes),
              builder: (context, notesBox, _) {
                return ListView.separated(
                  itemCount: kids.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final k = kids[i];
                    final key = '${event.id}|${k.id}';
                    final raw = notesBox.get(key);
                    final note = raw is Map
                        ? EventKidNote.fromJson(raw)
                        : EventKidNote(
                            eventId: event.id,
                            kidId: k.id,
                            attended: false,
                          );

                    final subtitle = event.type == ProgramType.parentsMeeting
                        ? "حضور: ${note.attended ? 'حاضر' : 'غایب'}\nدرخواست: ${note.request ?? '-'}\nنکات: ${note.note ?? '-'}"
                        : "حضور: ${note.attended ? 'حاضر' : 'غایب'}\nنکات: ${note.note ?? '-'}";

                    return Container(
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cs.primary.withOpacity(0.08)),
                      ),
                      child: ListTile(
                        title: Text(k.fullName,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                          subtitle,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.edit_note),
                        onTap: () async {
                          final updated = await _editKidNoteDialog(
                            context: context,
                            event: event,
                            kid: k,
                            current: note,
                          );
                          if (updated != null) {
                            notesBox.put(key, updated.toJson());
                          }
                        },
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

  Future<EventKidNote?> _editKidNoteDialog({
    required BuildContext context,
    required ProgramEvent event,
    required Kid kid,
    required EventKidNote current,
  }) async {
    final noteCtrl = TextEditingController(text: current.note ?? '');
    final reqCtrl = TextEditingController(text: current.request ?? '');
    bool attended = current.attended;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('نکات برای: ${kid.fullName}'),
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: attended,
                      onChanged: (v) => setState(() => attended = v),
                      title: const Text('حاضر'),
                    ),
                    if (event.type == ProgramType.parentsMeeting) ...[
                      TextField(
                        controller: reqCtrl,
                        maxLines: 2,
                        decoration:
                            const InputDecoration(labelText: 'درخواست خانواده'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: noteCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'نکات جلسه'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('لغو'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('ذخیره'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true) return null;

    return EventKidNote(
      eventId: event.id,
      kidId: kid.id,
      attended: attended,
      note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
      request: event.type == ProgramType.parentsMeeting
          ? (reqCtrl.text.trim().isEmpty ? null : reqCtrl.text.trim())
          : null,
    );
  }
}

class _FinanceTab extends StatelessWidget {
  const _FinanceTab({required this.event});

  final ProgramEvent event;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SectionCard(
              title: 'پیگیری مالی اردو',
              leading: Icon(Icons.payments_outlined, color: cs.primary),
              trailing: FilledButton.tonalIcon(
                onPressed: () => _addFinance(context),
                icon: const Icon(Icons.add),
                label: const Text('افزودن'),
              ),
              child: Text(
                'ورودی‌های مالی به صورت دستی ثبت می‌شوند و روی گوشی ذخیره می‌شوند.',
                style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ValueListenableBuilder<Box>(
                valueListenable: LocalDb.instance.listenableBox(DbBoxes.finance),
                builder: (context, box, _) {
                  final entries = box.values
                      .whereType<Map>()
                      .map(FinanceEntry.fromJson)
                      .where((e) => e.eventId == event.id)
                      .toList()
                    ..sort((a, b) => b.at.compareTo(a.at));

                  if (entries.isEmpty) {
                    return EmptyState(
                      title: 'هزینه‌ای ثبت نشده',
                      subtitle: 'از دکمه «افزودن» استفاده کنید.',
                      icon: Icons.receipt_long,
                    );
                  }

                  final total = entries.fold<int>(0, (s, e) => s + e.amount);

                  return Column(
                    children: [
                      Container(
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
                                'جمع کل: ${toPersianDigits(total.toString())} تومان',
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView.separated(
                          itemCount: entries.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final e = entries[i];
                            final key = '${event.id}|${e.id}';
                            return Container(
                              decoration: BoxDecoration(
                                color: cs.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                    color: cs.primary.withOpacity(0.08)),
                              ),
                              child: ListTile(
                                title: Text(e.title,
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                                subtitle: Text(
                                  '${formatJalaliDateTime(e.at)} • مبلغ: ${toPersianDigits(e.amount.toString())} تومان',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  color: cs.secondary,
                                  onPressed: () => box.delete(key),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addFinance(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    DateTime at = DateTime.now();

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('افزودن هزینه'),
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'عنوان'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'مبلغ (تومان)'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text('زمان: ${formatJalaliDateTime(at)}'),
                        ),
                        IconButton(
                          onPressed: () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: at,
                              firstDate: DateTime(now.year - 1),
                              lastDate: DateTime(now.year + 3),
                            );
                            if (picked == null) return;
                            setState(() {
                              at = DateTime(picked.year, picked.month, picked.day, at.hour, at.minute);
                            });
                          },
                          icon: const Icon(Icons.date_range),
                        ),
                        IconButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(at),
                            );
                            if (picked == null) return;
                            setState(() {
                              at = DateTime(at.year, at.month, at.day, picked.hour, picked.minute);
                            });
                          },
                          icon: const Icon(Icons.access_time),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('لغو'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('ذخیره'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true) return;

    final title = titleCtrl.text.trim();
    final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
    if (title.isEmpty || amount <= 0) return;

    final entry = FinanceEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      eventId: event.id,
      title: title,
      amount: amount,
      at: at,
    );

    final box = LocalDb.instance.box(DbBoxes.finance);
    await box.put('${event.id}|${entry.id}', entry.toJson());
  }
}

class _MeetingRecordAndReportTab extends StatefulWidget {
  const _MeetingRecordAndReportTab({required this.event});

  final ProgramEvent event;

  @override
  State<_MeetingRecordAndReportTab> createState() => _MeetingRecordAndReportTabState();
}

class _MeetingRecordAndReportTabState extends State<_MeetingRecordAndReportTab> {
  // NOTE: قابلیت ضبط/پخش صدا در نسخه‌ی اولیه حذف شده است.

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SectionCard(
              title: 'ضبط جلسه',
              leading: Icon(Icons.mic_none, color: cs.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'در نسخه‌ی اولیه، قابلیت ضبط/پخش صدا غیرفعال است (برای سازگاری بیشتر با نسخه‌های مختلف Flutter/Dart).',
                    style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _startRecord,
                    icon: const Icon(Icons.info_outline),
                    label: const Text('اطلاعات'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            SectionCard(
              title: 'گزارش گیری (اکسل)',
              leading: Icon(Icons.table_view_outlined, color: cs.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'خروجی اکسل شامل حضور و غیاب + نکات و درخواست‌های خانواده (برای هر کودک) است.',
                    style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _exportThisMeeting,
                      icon: const Icon(Icons.ios_share),
                      label: const Text('خروجی اکسل این جلسه'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // NOTE: قابلیت ضبط/پخش صدا در نسخه‌ی اولیه حذف شده است.
  Future<void> _startRecord() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ضبط صدا در این نسخه غیرفعال است.')),
    );
  }

  Future<void> _stopRecord() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ضبط صدا در این نسخه غیرفعال است.')),
    );
  }

  Future<void> _togglePlay() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('پخش صدا در این نسخه غیرفعال است.')),
    );
  }

  Future<void> _exportThisMeeting() async {
    final kidsBox = LocalDb.instance.box(DbBoxes.kids);
    final notesBox = LocalDb.instance.box(DbBoxes.eventKidNotes);

    final kids = kidsBox.values
        .whereType<Map>()
        .map(Kid.fromJson)
        .toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

    if (kids.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابتدا لیست کلاسی را تکمیل کنید.')),
      );
      return;
    }

    final excel = ex.Excel.createExcel();
    final sheet = excel['جلسه'];

    sheet.appendRow([
      ex.TextCellValue('نام کودک'),
      ex.TextCellValue('حضور'),
      ex.TextCellValue('درخواست خانواده'),
      ex.TextCellValue('نکات'),
    ]);

    for (final k in kids) {
      final key = '${widget.event.id}|${k.id}';
      final raw = notesBox.get(key);
      final note = raw is Map ? EventKidNote.fromJson(raw) : null;

      sheet.appendRow([
        ex.TextCellValue(k.fullName),
        ex.TextCellValue((note?.attended ?? false) ? 'حاضر' : 'غایب'),
        ex.TextCellValue(note?.request ?? ''),
        ex.TextCellValue(note?.note ?? ''),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final safeTitle = widget.event.title.replaceAll(RegExp(r'\s+'), '_');
    final file = File('${dir.path}/گزارش_${safeTitle}.xlsx');
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'گزارش جلسه اولیا (اکسل)');
  }
}
