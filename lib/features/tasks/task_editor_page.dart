import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/jalali.dart';
import '../../data/models/task.dart';
import '../../data/storage/local_db.dart';

class TaskEditorPage extends StatefulWidget {
  const TaskEditorPage({super.key, this.existing});

  final TaskItem? existing;

  @override
  State<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends State<TaskEditorPage> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  TaskCategory _category = TaskCategory.followUp;
  late DateTime _dueAt;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _titleCtrl.text = ex.title;
      _descCtrl.text = ex.description ?? '';
      _category = ex.category;
      _dueAt = ex.dueAt;
    } else {
      final now = DateTime.now();
      _dueAt = now.add(const Duration(hours: 2));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'افزودن کار' : 'ویرایش کار'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'عنوان کار',
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'توضیح (اختیاری)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TaskCategory>(
                value: _category,
                items: TaskCategory.values
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(taskCategoryLabel(c)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
                decoration: const InputDecoration(
                  labelText: 'دسته‌بندی',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cs.primary.withOpacity(0.08)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.event, color: cs.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'موعد: ${formatJalaliDateTime(_dueAt)}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.date_range),
                            label: const Text('تغییر تاریخ'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickTime,
                            icon: const Icon(Icons.access_time),
                            label: const Text('تغییر ساعت'),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('ذخیره'),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueAt,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: 'انتخاب تاریخ',
      cancelText: 'لغو',
      confirmText: 'تأیید',
    );

    if (picked == null) return;
    setState(() {
      _dueAt = DateTime(picked.year, picked.month, picked.day, _dueAt.hour, _dueAt.minute);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
      helpText: 'انتخاب ساعت',
      cancelText: 'لغو',
      confirmText: 'تأیید',
    );

    if (picked == null) return;
    setState(() {
      _dueAt = DateTime(_dueAt.year, _dueAt.month, _dueAt.day, picked.hour, picked.minute);
    });
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عنوان کار را وارد کنید.')),
      );
      return;
    }

    final Box box = LocalDb.instance.box(DbBoxes.tasks);
    final now = DateTime.now();

    final TaskItem item = widget.existing == null
        ? TaskItem(
            id: const Uuid().v4(),
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
            category: _category,
            dueAt: _dueAt,
            done: false,
            createdAt: now,
          )
        : widget.existing!.copyWith(
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
            category: _category,
            dueAt: _dueAt,
          );

    await box.put(item.id, item.toJson());
    if (!mounted) return;
    Navigator.of(context).pop(item);
  }
}
