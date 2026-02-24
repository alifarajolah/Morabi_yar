import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';

import '../../core/utils/jalali.dart';
import '../../core/utils/last_active_mixin.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_card.dart';
import '../../data/models/task.dart';
import '../../data/storage/local_db.dart';
import '../auth/auth_service.dart';
import 'class_list_page.dart';

class UserPanelPage extends StatefulWidget {
  const UserPanelPage({super.key});

  @override
  State<UserPanelPage> createState() => _UserPanelPageState();
}

class _UserPanelPageState extends State<UserPanelPage> with LastActiveMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('پنل کاربری'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // coach photo
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: cs.surface,
                  border: Border.all(color: cs.primary.withOpacity(0.10)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/images/coach.png',
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مربی مسجد',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'یادآوری‌ها، امنیت ورود، کارها و تنظیمات ترم',
                            style: TextStyle(color: cs.onSurface.withOpacity(0.65)),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.verified_user, color: cs.primary),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // reminders
              ValueListenableBuilder<Box>(
                valueListenable: LocalDb.instance.listenableBox(DbBoxes.tasks),
                builder: (context, box, _) {
                  final now = DateTime.now();
                  final tasks = box.values
                      .whereType<Map>()
                      .map(TaskItem.fromJson)
                      .where((t) => !t.done)
                      .toList()
                    ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

                  final upcoming = tasks.take(5).toList();

                  return SectionCard(
                    title: 'یادآوری',
                    leading: Icon(Icons.alarm, color: cs.primary),
                    trailing: TextButton(
                      onPressed: () => context.push('/tasks'),
                      child: const Text('همه کارها'),
                    ),
                    child: upcoming.isEmpty
                        ? EmptyState(
                            title: 'یادآوری فعالی ندارید',
                            subtitle: 'اگر کاری مانده، از بخش «کارها» اضافه کنید.',
                            icon: Icons.alarm_off,
                          )
                        : Column(
                            children: upcoming.map((t) {
                              final left = formatCountdown(t.dueAt, now);
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.timer_outlined, color: cs.secondary),
                                title: Text(t.title),
                                subtitle: Text(
                                  '${taskCategoryLabel(t.category)} • مانده تا پایان: $left',
                                ),
                                trailing: const Icon(Icons.chevron_left),
                                onTap: () => context.push('/tasks'),
                              );
                            }).toList(),
                          ),
                  );
                },
              ),

              const SizedBox(height: 12),

              // security
              SectionCard(
                title: 'امنیت و ورود',
                leading: Icon(Icons.security, color: cs.primary),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.password),
                      title: const Text('تغییر رمز عبور'),
                      subtitle: const Text('رمز قبلی + رمز جدید (دو بار)'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: _showChangePasswordDialog,
                    ),
                    const Divider(height: 1),
                    FutureBuilder<bool>(
                      future: AuthService.instance.biometricEnabled(),
                      builder: (context, snap) {
                        final enabled = snap.data ?? false;
                        return SwitchListTile(
                          value: enabled,
                          onChanged: (v) async {
                            await AuthService.instance.setBiometricEnabled(v);
                            if (!mounted) return;
                            setState(() {});
                          },
                          secondary: const Icon(Icons.fingerprint),
                          title: const Text('ورود با اثر انگشت'),
                          subtitle: const Text('با اثر انگشت همان گوشی وارد می‌شوید.'),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // tasks shortcut
              SectionCard(
                title: 'کارها',
                leading: Icon(Icons.task_alt, color: cs.primary),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.playlist_add_check_circle_outlined),
                  title: const Text('مدیریت کارها و دسته‌بندی‌ها'),
                  subtitle: const Text('پیگیری، اردو، جلسه اولیا، هیئت بچه‌ها، ویژه برنامه...'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => context.push('/tasks'),
                ),
              ),

              const SizedBox(height: 12),

              // term settings
              ValueListenableBuilder<Box>(
                valueListenable: LocalDb.instance.listenableBox(DbBoxes.settings),
                builder: (context, box, _) {
                  final period = (box.get(SettingKeys.periodNumber) ?? '1').toString();
                  final season = (box.get(SettingKeys.currentSeason) ?? 'summer').toString();

                  return SectionCard(
                    title: 'تنظیمات ترم',
                    leading: Icon(Icons.settings, color: cs.primary),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.repeat),
                          title: const Text('تنظیم دوره (شماره دوره)'),
                          subtitle: Text('دوره فعلی: ${toPersianDigits(period)}'),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => _editPeriodNumber(box),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.wb_sunny_outlined),
                          title: const Text('تنظیم فصل'),
                          subtitle: Text('فصل فعلی: ${_seasonLabel(season)}'),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => _editSeason(box),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.groups_outlined),
                          title: const Text('لیست کلاسی'),
                          subtitle: const Text('ثبت نام بچه‌ها به صورت لیست/جدول'),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ClassListPage()),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              // logout
              SectionCard(
                title: 'خروج',
                leading: Icon(Icons.logout, color: cs.secondary),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text('خروج از حساب'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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

  Future<void> _editPeriodNumber(Box settings) async {
    final ctrl = TextEditingController(text: (settings.get(SettingKeys.periodNumber) ?? '1').toString());

    final res = await showDialog<String?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('شماره دوره'),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'شماره دوره'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')),
            FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('ذخیره')),
          ],
        );
      },
    );

    if (res == null || res.isEmpty) return;
    await settings.put(SettingKeys.periodNumber, res);
  }

  Future<void> _editSeason(Box settings) async {
    final current = (settings.get(SettingKeys.currentSeason) ?? 'summer').toString();

    final res = await showDialog<String?>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('انتخاب فصل'),
          children: [
            _seasonTile('summer', 'تابستان', current, context),
            _seasonTile('autumn', 'پاییز', current, context),
            _seasonTile('winter', 'زمستان', current, context),
            _seasonTile('spring', 'بهار', current, context),
          ],
        );
      },
    );

    if (res == null) return;
    await settings.put(SettingKeys.currentSeason, res);
  }

  Widget _seasonTile(String value, String label, String current, BuildContext context) {
    return SimpleDialogOption(
      onPressed: () => Navigator.pop(context, value),
      child: Row(
        children: [
          Icon(current == value ? Icons.radio_button_checked : Icons.radio_button_unchecked),
          const SizedBox(width: 10),
          Text(label),
        ],
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final oldCtrl = TextEditingController();
    final new1Ctrl = TextEditingController();
    final new2Ctrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تغییر رمز عبور'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: oldCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'رمز قبلی'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: new1Ctrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'رمز جدید'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: new2Ctrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'تکرار رمز جدید'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لغو')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ثبت')),
          ],
        );
      },
    );

    if (ok != true) return;

    if (new1Ctrl.text != new2Ctrl.text || new1Ctrl.text.trim().length < 4) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رمز جدید معتبر نیست یا با تکرار آن یکسان نیست.')),
      );
      return;
    }

    final changed = await AuthService.instance.changePassword(
      oldPassword: oldCtrl.text,
      newPassword: new1Ctrl.text.trim(),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(changed ? 'رمز عبور تغییر کرد.' : 'رمز قبلی اشتباه است.')),
    );
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    context.go('/');
  }
}
