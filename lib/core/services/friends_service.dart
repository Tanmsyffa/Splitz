import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';
import 'package:splitz/core/services/supabase_service.dart';
import 'package:splitz/core/services/notification_service.dart';

class FriendRequest {
  final String id;
  final String senderId;
  final String receiverId;
  final String senderName;
  final String receiverName;
  final String? senderSplitzId;
  final String? receiverSplitzId;
  final String status; // 'pending', 'accepted', 'declined'
  final DateTime createdAt;

  const FriendRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.senderName,
    required this.receiverName,
    this.senderSplitzId,
    this.receiverSplitzId,
    required this.status,
    required this.createdAt,
  });
}

class FriendsService {
  final SupabaseClient _client = SupabaseService.client;
  final NotificationService _notifService = NotificationService();

  String? get _currentUserId => _client.auth.currentUser?.id;
  String _requireCurrentUserId() {
    final userId = _currentUserId;
    if (userId == null) {
      throw StateError('User tidak terautentikasi.');
    }
    return userId;
  }

  // Friend Requests

  /// Send a friend request (or re-send if previously declined)
  Future<void> sendFriendRequest(String receiverId) async {
    final userId = _requireCurrentUserId();
    if (userId == receiverId) {
      throw ArgumentError('Tidak bisa menambahkan akun sendiri.');
    }

    try {
      try {
        await _client.rpc(
          'send_friend_request',
          params: {'p_receiver_id': receiverId},
        );
        return;
      } on PostgrestException catch (e) {
        if (!_isMissingFriendRpc(e, 'send_friend_request')) rethrow;
      }

      // Check if a request already exists
      final existing = await _client
          .from('friend_requests')
          .select('id, status')
          .eq('sender_id', userId)
          .eq('receiver_id', receiverId)
          .maybeSingle();

      if (existing != null) {
        final status = existing['status'] as String;
        if (status == 'accepted') return; // Already friends
        // Re-send: update status back to pending
        await _client
            .from('friend_requests')
            .update({
              'status': 'pending',
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', existing['id']);
      } else {
        // Also check reverse direction
        final reverse = await _client
            .from('friend_requests')
            .select('id, status')
            .eq('sender_id', receiverId)
            .eq('receiver_id', userId)
            .maybeSingle();

        if (reverse != null) {
          if (reverse['status'] == 'accepted') return; // Already friends
          // Accept the reverse request instead
          await _client
              .from('friend_requests')
              .update({
                'status': 'accepted',
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', reverse['id']);
          return;
        }

        // New request
        await _client.from('friend_requests').insert({
          'sender_id': userId,
          'receiver_id': receiverId,
        });
      }

      // Get sender's username for notification
      final senderProfile = await _client
          .from('profiles')
          .select('username')
          .eq('id', userId)
          .maybeSingle();
      final senderName = senderProfile?['username'] as String? ?? 'Seseorang';

      try {
        await _notifService.createNotification(
          userId: receiverId,
          type: 'friend_request',
          title: 'Permintaan Pertemanan',
          body: '$senderName ingin menjadi teman kamu.',
          data: {'sender_id': userId},
        );
      } catch (e, stackTrace) {
        developer.log(
          'Friend request saved but notification failed',
          name: 'Splitz.FriendsService',
          error: e,
          stackTrace: stackTrace,
        );
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error sending friend request',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Accept a friend request
  Future<void> acceptRequest(String requestId) async {
    try {
      try {
        await _client.rpc(
          'accept_friend_request',
          params: {'p_request_id': requestId},
        );
        return;
      } on PostgrestException catch (e) {
        if (!_isMissingFriendRpc(e, 'accept_friend_request')) rethrow;
      }

      // Get request details first
      final request = await _client
          .from('friend_requests')
          .select('sender_id, receiver_id')
          .eq('id', requestId)
          .maybeSingle();

      await _client
          .from('friend_requests')
          .update({
            'status': 'accepted',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      // Notify sender that request was accepted
      if (request != null) {
        final senderId = request['sender_id'] as String;
        final receiverId = request['receiver_id'] as String;

        final receiverProfile = await _client
            .from('profiles')
            .select('username')
            .eq('id', receiverId)
            .maybeSingle();
        final receiverName =
            receiverProfile?['username'] as String? ?? 'Seseorang';

        try {
          await _notifService.createNotification(
            userId: senderId,
            type: 'friend_accepted',
            title: 'Pertemanan Diterima',
            body: '$receiverName menerima permintaan pertemanan kamu.',
            data: {'friend_id': receiverId},
          );
        } catch (e, stackTrace) {
          developer.log(
            'Friend request accepted but notification failed',
            name: 'Splitz.FriendsService',
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error accepting friend request',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Accept a friend request using the sender's user ID
  Future<void> acceptRequestBySender(String senderId) async {
    final userId = _requireCurrentUserId();

    try {
      try {
        await _client.rpc(
          'accept_friend_request_by_sender',
          params: {'p_sender_id': senderId},
        );
        return;
      } on PostgrestException catch (e) {
        if (!_isMissingFriendRpc(e, 'accept_friend_request_by_sender')) {
          rethrow;
        }
      }

      final request = await _client
          .from('friend_requests')
          .select('id')
          .eq('sender_id', senderId)
          .eq('receiver_id', userId)
          .eq('status', 'pending')
          .maybeSingle();

      if (request != null) {
        await acceptRequest(request['id'] as String);
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error accepting friend request by sender',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Decline a friend request
  Future<void> declineRequest(String requestId) async {
    try {
      try {
        await _client.rpc(
          'decline_friend_request',
          params: {'p_request_id': requestId},
        );
        return;
      } on PostgrestException catch (e) {
        if (!_isMissingFriendRpc(e, 'decline_friend_request')) rethrow;
      }

      await _client
          .from('friend_requests')
          .update({
            'status': 'declined',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);
    } catch (e, stackTrace) {
      developer.log(
        'Error declining friend request',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Decline a pending friend request using the sender's user ID
  Future<void> declineRequestBySender(String senderId) async {
    final userId = _requireCurrentUserId();

    try {
      try {
        await _client.rpc(
          'decline_friend_request_by_sender',
          params: {'p_sender_id': senderId},
        );
        return;
      } on PostgrestException catch (e) {
        if (!_isMissingFriendRpc(e, 'decline_friend_request_by_sender')) {
          rethrow;
        }
      }

      final request = await _client
          .from('friend_requests')
          .select('id')
          .eq('sender_id', senderId)
          .eq('receiver_id', userId)
          .eq('status', 'pending')
          .maybeSingle();

      if (request != null) {
        await declineRequest(request['id'] as String);
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error declining friend request by sender',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Load pending friend requests (received by current user)
  Future<List<FriendRequest>> loadPendingRequests() async {
    final userId = _requireCurrentUserId();

    try {
      final response = await _client
          .from('friend_requests')
          .select('id, sender_id, receiver_id, status, created_at')
          .eq('receiver_id', userId)
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      if (response.isEmpty) return [];

      final senderIds = response
          .map((e) => e['sender_id'] as String)
          .toSet()
          .toList();

      final profilesResponse = await _client
          .from('profiles')
          .select('id, username, splitz_id')
          .inFilter('id', senderIds);

      final profilesMap = {
        for (final p in profilesResponse) p['id'] as String: p,
      };

      return response.map((e) {
        final senderId = e['sender_id'] as String;
        final sender = profilesMap[senderId] ?? {};
        return FriendRequest(
          id: e['id'] as String,
          senderId: senderId,
          receiverId: e['receiver_id'] as String,
          senderName: sender['username'] as String? ?? 'Unknown',
          receiverName: '',
          senderSplitzId: sender['splitz_id'] as String?,
          status: e['status'] as String,
          createdAt: DateTime.parse(e['created_at'] as String),
        );
      }).toList();
    } catch (e, stackTrace) {
      developer.log(
        'Error loading pending friend requests',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  // Friends List

  /// Load accepted friends
  Future<List<Participant>> loadFriends() async {
    final userId = _requireCurrentUserId();

    try {
      final sentResponse = await _client
          .from('friend_requests')
          .select('receiver_id')
          .eq('sender_id', userId)
          .eq('status', 'accepted');

      final receivedResponse = await _client
          .from('friend_requests')
          .select('sender_id')
          .eq('receiver_id', userId)
          .eq('status', 'accepted');

      final friendIds = <String>{};
      for (final e in sentResponse) {
        friendIds.add(e['receiver_id'] as String);
      }
      for (final e in receivedResponse) {
        friendIds.add(e['sender_id'] as String);
      }

      if (friendIds.isEmpty) return [];

      final profilesResponse = await _client
          .from('profiles')
          .select('id, username')
          .inFilter('id', friendIds.toList());

      final friends = <Participant>[];
      for (final p in profilesResponse) {
        final id = p['id'] as String;
        final username = p['username'] as String?;
        friends.add(
          Participant(id: id, name: username ?? id, username: username),
        );
      }

      return friends;
    } catch (e, stackTrace) {
      developer.log(
        'Error loading friends',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Remove a friend (delete the accepted request)
  Future<void> removeFriend(String friendId) async {
    final userId = _requireCurrentUserId();

    try {
      // Delete request in either direction
      await _client
          .from('friend_requests')
          .delete()
          .eq('sender_id', userId)
          .eq('receiver_id', friendId);

      await _client
          .from('friend_requests')
          .delete()
          .eq('sender_id', friendId)
          .eq('receiver_id', userId);
    } catch (e, stackTrace) {
      developer.log(
        'Error removing friend',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  // Search Users

  /// Search any user by username or splitz_id (not just friends)
  Future<List<Participant>> searchUser(String query) async {
    final normalizedQuery = _normalizeSearchQuery(query);
    if (normalizedQuery.isEmpty) return [];
    final currentUserId = _currentUserId;

    try {
      final usernameResponse = await _client
          .from('profiles')
          .select('id, username, splitz_id')
          .ilike('username', '%$normalizedQuery%')
          .limit(10);
      final splitzIdResponse = await _client
          .from('profiles')
          .select('id, username, splitz_id')
          .ilike('splitz_id', '%$normalizedQuery%')
          .limit(10);
      final usersById = <String, Map<String, dynamic>>{};

      for (final row in [...usernameResponse, ...splitzIdResponse]) {
        final user = Map<String, dynamic>.from(row);
        usersById[user['id'] as String] = user;
      }

      return usersById.values
          .where((e) => e['id'] != currentUserId)
          .map((e) {
            final username = e['username'] as String?;
            final splitzId = e['splitz_id'] as String?;
            final id = e['id'] as String;
            final displayName = username ?? splitzId ?? id;
            return Participant(id: id, name: displayName, username: username);
          })
          .take(10)
          .toList();
    } catch (e, stackTrace) {
      developer.log(
        'Error searching users',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Check friendship status with a specific user
  Future<String?> getFriendshipStatus(String otherUserId) async {
    final userId = _requireCurrentUserId();

    try {
      final sent = await _client
          .from('friend_requests')
          .select('status')
          .eq('sender_id', userId)
          .eq('receiver_id', otherUserId)
          .maybeSingle();

      if (sent != null) return sent['status'] as String;

      final received = await _client
          .from('friend_requests')
          .select('status')
          .eq('sender_id', otherUserId)
          .eq('receiver_id', userId)
          .maybeSingle();

      if (received != null) return received['status'] as String;

      return null; // No relationship
    } catch (e, stackTrace) {
      developer.log(
        'Error checking friendship status',
        name: 'Splitz.FriendsService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  String _normalizeSearchQuery(String query) {
    return query.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_@.-]'), '');
  }

  bool _isMissingFriendRpc(PostgrestException error, String functionName) {
    final message = error.message.toLowerCase();
    return error.code == 'PGRST202' ||
        message.contains(functionName.toLowerCase()) &&
            message.contains('could not find');
  }
}
