import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';
import 'features/home/home_page.dart';
import 'features/user_panel/user_panel_page.dart';
import 'features/tasks/tasks_page.dart';
import 'features/programs/programs_page.dart';
import 'features/programs/program_detail_page.dart';
import 'features/dashboard/dashboard_page.dart';

class MorabiYarApp extends StatelessWidget {
  MorabiYarApp({super.key});

  late final GoRouter _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const AuthGatePage(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/user',
        builder: (context, state) => const UserPanelPage(),
      ),
      GoRoute(
        path: '/tasks',
        builder: (context, state) => const TasksPage(),
      ),
      GoRoute(
        path: '/programs',
        builder: (context, state) => const ProgramsPage(),
      ),
      GoRoute(
        path: '/program/:id',
        builder: (context, state) => ProgramDetailPage(eventId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardPage(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
    );
  }
}
