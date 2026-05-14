import 'dart:developer' as developer;
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:splitz/core/services/supabase_service.dart';

/// Background message handler - must be a top-level function
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background notifications are auto-displayed by the system tray
}

class PushNotificationService {
  static final PushNotificationService _instance =
      PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  /// Initialize push notification service
  Future<void> init() async {
    // Request permission
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // Init local notifications for foreground display
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);
    await _localNotif.initialize(initSettings);

    // Create notification channel for Android
    if (Platform.isAndroid) {
      const channel = AndroidNotificationChannel(
        'splitz_notifications',
        'Splitz Notifications',
        description: 'Notifikasi untuk friend request dan split bill',
        importance: Importance.high,
      );
      await _localNotif
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    }

    // Listen for foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Set background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Save FCM token
    await _saveToken();

    // Listen for token refresh
    _messaging.onTokenRefresh.listen((token) => _saveTokenToDb(token));
  }

  /// Handle foreground messages - show local notification
  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    _localNotif.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'splitz_notifications',
          'Splitz Notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  /// Get and save the FCM token to Supabase
  Future<void> _saveToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveTokenToDb(token);
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get FCM token',
        name: 'Splitz.PushNotificationService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> saveTokenForCurrentUser() => _saveToken();

  /// Save token to the fcm_tokens table
  Future<void> _saveTokenToDb(String token) async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      await SupabaseService.client.from('fcm_tokens').upsert({
        'user_id': userId,
        'token': token,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id,token');
    } catch (e, stackTrace) {
      developer.log(
        'Failed to save FCM token',
        name: 'Splitz.PushNotificationService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Remove token on logout
  Future<void> removeToken() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await SupabaseService.client
            .from('fcm_tokens')
            .delete()
            .eq('user_id', userId)
            .eq('token', token);
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to remove FCM token',
        name: 'Splitz.PushNotificationService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
