import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

final pushServiceProvider = Provider(
  (ref) => PushService(ref.watch(pushRepositoryProvider)),
);

/// Firebase Cloud Messaging.
///
/// Firebase is optional: without `google-services.json` /
/// `GoogleService-Info.plist` the app runs normally, just without push.
class PushService {
  PushService(this._repo);
  final PushRepository _repo;

  static bool _firebaseReady = false;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _messageSub;
  String? _token;

  static Future<void> initFirebase() async {
    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (e) {
      debugPrint('Push disabled (Firebase not configured): $e');
    }
  }

  Future<void> register({
    required void Function(String title, String body) onMessage,
  }) async {
    if (!_firebaseReady) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      _token = await messaging.getToken();
      if (_token != null) await _repo.saveToken(_token!, platform: _platform);

      await _tokenSub?.cancel();
      _tokenSub = messaging.onTokenRefresh.listen((token) {
        _token = token;
        _repo.saveToken(token, platform: _platform);
      });

      // System notifications are shown automatically in the background;
      // in the foreground we show an in-app banner instead.
      await _messageSub?.cancel();
      _messageSub = FirebaseMessaging.onMessage.listen((message) {
        final n = message.notification;
        if (n != null) onMessage(n.title ?? '', n.body ?? '');
      });
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  Future<void> unregister() async {
    await _tokenSub?.cancel();
    await _messageSub?.cancel();
    if (_token != null) {
      try {
        await _repo.deleteToken(_token!);
      } catch (_) {}
    }
    _token = null;
  }

  String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
}
