import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// کلیدهای Box ها
class DbBoxes {
  static const settings = 'settings';
  static const kids = 'kids';
  static const tasks = 'tasks';
  static const events = 'events';
  static const eventKidNotes = 'eventKidNotes';
  static const finance = 'finance';
  static const attendance = 'attendance';
  static const points = 'points';
  static const goals = 'goals';
  static const evaluations = 'evaluations';
  static const kidNotes = 'kidNotes';
}

class SettingKeys {
  static const periodNumber = 'periodNumber';
  static const currentSeason = 'currentSeason';
}

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  bool _inited = false;

  Future<void> init() async {
    if (_inited) return;
    await Hive.initFlutter();

    await Future.wait([
      Hive.openBox(DbBoxes.settings),
      Hive.openBox(DbBoxes.kids),
      Hive.openBox(DbBoxes.tasks),
      Hive.openBox(DbBoxes.events),
      Hive.openBox(DbBoxes.eventKidNotes),
      Hive.openBox(DbBoxes.finance),
      Hive.openBox(DbBoxes.attendance),
      Hive.openBox(DbBoxes.points),
      Hive.openBox(DbBoxes.goals),
      Hive.openBox(DbBoxes.evaluations),
      Hive.openBox(DbBoxes.kidNotes),
    ]);

    // Defaults
    final settings = Hive.box(DbBoxes.settings);
    if (settings.get(SettingKeys.periodNumber) == null) {
      await settings.put(SettingKeys.periodNumber, '1');
    }
    if (settings.get(SettingKeys.currentSeason) == null) {
      await settings.put(SettingKeys.currentSeason, 'summer');
    }

    final goals = Hive.box(DbBoxes.goals);
    if (goals.get('criteria') == null) {
      await goals.put('criteria', <String>[]);
    }

    _inited = true;
  }

  Box box(String name) => Hive.box(name);

  ValueListenable<Box> listenableBox(String name) => Hive.box(name).listenable();
}
