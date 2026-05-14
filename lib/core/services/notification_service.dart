import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:splitz/core/services/supabase_service.dart';

class NotificationItem {
  final String id;
  final String type; // 'friend_request', 'split_invite', 'friend_accepted'
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;

  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      data: json['data'] as Map<String, dynamic>? ?? {},
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class NotificationService {
  final SupabaseClient _client = SupabaseService.client;

  String _requireCurrentUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('User tidak terautentikasi.');
    }
    return userId;
  }

  /// Fetch all notifications for the current user (newest first)
  Future<List<NotificationItem>> loadNotifications() async {
    final userId = _requireCurrentUserId();

    try {
      final response = await _client
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      return response.map((e) => NotificationItem.fromJson(e)).toList();
    } catch (e, stackTrace) {
      developer.log(
        'Error loading notifications',
        name: 'Splitz.NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Count unread notifications
  Future<int> countUnread() async {
    final userId = _requireCurrentUserId();

    try {
      final response = await _client
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false);

      return response.length;
    } catch (e, stackTrace) {
      developer.log(
        'Error counting unread notifications',
        name: 'Splitz.NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Mark a single notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
    } catch (e, stackTrace) {
      developer.log(
        'Error marking notification as read',
        name: 'Splitz.NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    final userId = _requireCurrentUserId();

    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (e, stackTrace) {
      developer.log(
        'Error marking all notifications as read',
        name: 'Splitz.NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Create a notification for a specific user
  Future<void> createNotification({
    required String userId,
    required String type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final payload = data ?? {};
      try {
        await _client.rpc(
          'create_app_notification',
          params: {
            'p_user_id': userId,
            'p_type': type,
            'p_title': title,
            'p_body': body,
            'p_data': payload,
          },
        );
      } on PostgrestException catch (e) {
        if (!_isMissingNotificationRpc(e)) rethrow;

        await _client.from('notifications').insert({
          'user_id': userId,
          'type': type,
          'title': title,
          'body': body,
          'data': payload,
        });
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error creating notification',
        name: 'Splitz.NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  bool _isMissingNotificationRpc(PostgrestException error) {
    final message = error.message.toLowerCase();
    return error.code == 'PGRST202' ||
        message.contains('create_app_notification') &&
            message.contains('could not find');
  }

  /// Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    final userId = _requireCurrentUserId();

    try {
      await _client
          .from('notifications')
          .delete()
          .eq('id', notificationId)
          .eq('user_id', userId);
    } catch (e, stackTrace) {
      developer.log(
        'Error deleting notification',
        name: 'Splitz.NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
