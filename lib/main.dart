import 'package:flutter/material.dart';

import 'app.dart';
import 'data/storage/local_db.dart';
import 'features/auth/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await LocalDb.instance.init();
  await AuthService.instance.ensureDefaultPassword();

  runApp(MorabiYarApp());
}
