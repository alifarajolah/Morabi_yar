import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_service.dart';

/// ردیابی زمان آخرین استفاده از برنامه.
///
/// - با هر بار ورود به صفحه و هر بار Resume شدن اپ، زمان آخرین فعالیت ثبت می‌شود.
/// - اگر بیش از ۲۴ ساعت از آخرین فعالیت گذشته باشد، کاربر لاگ‌اوت می‌شود تا دوباره رمز/اثر انگشت بخواهد.
///
/// این پیاده‌سازی برای نسخه‌های مختلف Flutter سازگار نگه داشته شده است؛
/// بنابراین فقط از callbackهای قدیمی و رایج (مثل didChangeAppLifecycleState) استفاده می‌کند.
mixin LastActiveMixin<T extends StatefulWidget> on State<T> {
  late final WidgetsBindingObserver _observer = _LastActiveObserver(_onLifecycle);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_observer);
    _touch();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_observer);
    super.dispose();
  }

  void _onLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _touch();
    }
  }

  Future<void> _touch() async {
    final auth = AuthService.instance;
    final logged = await auth.isLoggedIn();
    if (!logged) return;

    final needs = await auth.needsReAuth();
    if (needs) {
      await auth.logout();
      if (mounted) {
        // بازگشت به گیت احراز هویت
        context.go('/');
      }
      return;
    }

    await auth.touchLastActive();
  }
}

class _LastActiveObserver extends WidgetsBindingObserver {
  _LastActiveObserver(this.onLifecycle);

  final void Function(AppLifecycleState state) onLifecycle;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    onLifecycle(state);
  }
}
