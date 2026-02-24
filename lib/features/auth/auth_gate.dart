import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'login_page.dart';
import '../home/home_page.dart';

class AuthGatePage extends StatelessWidget {
  const AuthGatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _check(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final canGoHome = snapshot.data!;
        if (canGoHome) {
          return const HomePage();
        }
        return const LoginPage();
      },
    );
  }

  Future<bool> _check() async {
    final auth = AuthService.instance;
    final loggedIn = await auth.isLoggedIn();
    if (!loggedIn) return false;
    final needs = await auth.needsReAuth();
    return !needs;
  }
}
