import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/storage/secure_store.dart';

class PrefKeys {
  static const loggedIn = 'loggedIn';
  static const lastActiveMs = 'lastActiveMs';
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _secure = SecureStore.instance;
  final _localAuth = LocalAuthentication();

  String hashPassword(String plain) {
    final bytes = utf8.encode(plain);
    return sha256.convert(bytes).toString();
  }

  Future<void> ensureDefaultPassword() async {
    final current = await _secure.read(SecureKeys.passwordHash);
    if (current == null || current.isEmpty) {
      await _secure.write(SecureKeys.passwordHash, hashPassword('12345'));
    }
  }

  Future<bool> login({required String username, required String password}) async {
    await ensureDefaultPassword();

    final u = username.trim();
    if (u != 'admin' && u != 'ادمین') return false;

    final storedHash = await _secure.read(SecureKeys.passwordHash);
    if (storedHash == null) return false;

    final ok = hashPassword(password) == storedHash;
    if (ok) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PrefKeys.loggedIn, true);
      await touchLastActive();
    }
    return ok;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PrefKeys.loggedIn, false);
    await touchLastActive();
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(PrefKeys.loggedIn) ?? false;
  }

  Future<DateTime?> lastActive() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(PrefKeys.lastActiveMs);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> touchLastActive() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(PrefKeys.lastActiveMs, DateTime.now().millisecondsSinceEpoch);
  }

  /// اگر بیشتر از ۲۴ ساعت گذشته باشد، مجدد رمز/اثر انگشت لازم است.
  Future<bool> needsReAuth() async {
    final last = await lastActive();
    if (last == null) return true;
    final diff = DateTime.now().difference(last);
    return diff.inHours >= 24;
  }

  Future<bool> biometricEnabled() async {
    final v = await _secure.read(SecureKeys.biometricEnabled);
    return v == '1';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _secure.write(SecureKeys.biometricEnabled, enabled ? '1' : '0');
  }

  Future<bool> tryBiometricLogin() async {
    final enabled = await biometricEnabled();
    if (!enabled) return false;

    try {
      final can = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!can) return false;

      final ok = await _localAuth.authenticate(
        localizedReason: 'برای ورود به مربی‌یار اثر انگشت را تأیید کنید',
      );

      if (ok) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(PrefKeys.loggedIn, true);
        await touchLastActive();
      }

      return ok;
    } catch (e) {
      debugPrint('biometric error: $e');
      return false;
    }
  }

  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await ensureDefaultPassword();
    final storedHash = await _secure.read(SecureKeys.passwordHash);
    if (storedHash == null) return false;
    if (hashPassword(oldPassword) != storedHash) return false;

    await _secure.write(SecureKeys.passwordHash, hashPassword(newPassword));
    return true;
  }
}
