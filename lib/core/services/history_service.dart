import 'dart:convert';
import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/core/services/notification_service.dart';
import 'package:splitz/core/services/supabase_service.dart';
import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';

class HistoryService {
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

  /// Load split bill history visible to the current user
  /// (bills they created OR were invited to)
  Future<List<BillHistoryEntry>> loadHistory() async {
    _requireCurrentUserId();

    try {
      final response = await _client.rpc('get_my_split_bill_history');
      final rows = _asList(response);

      return rows.map((bill) {
        final row = Map<String, dynamic>.from(bill as Map);
        final detailsRaw = _asList(row['my_details']);
        final itemsRaw = _asList(row['my_items']);
        final participantSummariesRaw = _asList(row['participant_summaries']);
        final details = detailsRaw.map((e) {
          return SplitResultLine.fromJson(
            e is String
                ? jsonDecode(e) as Map<String, dynamic>
                : Map<String, dynamic>.from(e as Map),
          );
        }).toList();
        final items = itemsRaw.map((e) {
          return BillItem.fromJson(
            e is String
                ? jsonDecode(e) as Map<String, dynamic>
                : Map<String, dynamic>.from(e as Map),
          );
        }).toList();
        final participants = participantSummariesRaw.map((e) {
          final participant = e is String
              ? jsonDecode(e) as Map<String, dynamic>
              : Map<String, dynamic>.from(e as Map);
          return SplitResultLine(
            participantId: participant['participantId'] as String? ?? '',
            participantName:
                participant['participantName'] as String? ?? 'Peserta',
            itemSubtotal: 0,
            taxShare: 0,
            serviceShare: 0,
            discountShare: 0,
            grandTotal: 0,
          );
        }).toList();
        final personalTotal = details.fold<int>(
          0,
          (sum, line) => sum + line.grandTotal,
        );
        final participantCount =
            row['participant_count'] as int? ?? participants.length;

        return BillHistoryEntry(
          id: row['id'] as String,
          title: row['title'] as String,
          totalAmount: personalTotal,
          participantCount: participantCount,
          date: DateTime.parse(row['created_at'] as String),
          details: details,
          allDetails: participants,
          items: items,
        );
      }).toList();
    } catch (e, stackTrace) {
      developer.log(
        'Error loading history',
        name: 'Splitz.HistoryService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  List<dynamic> _asList(Object? value) {
    if (value == null) return [];
    if (value is List<dynamic>) return value;
    if (value is String) {
      final decoded = jsonDecode(value);
      return decoded is List<dynamic> ? decoded : [];
    }
    return [];
  }

  /// Save a new split bill entry to Supabase
  /// Also creates participant entries and sends notifications
  Future<void> saveEntry(
    BillHistoryEntry entry, {
    List<SplitResultLine>? results,
  }) async {
    final userId = _requireCurrentUserId();

    try {
      final details = results ?? entry.details;
      try {
        await _client.rpc(
          'save_split_bill_history',
          params: {
            'p_title': entry.title,
            'p_total_amount': entry.totalAmount,
            'p_items': entry.items.map((e) => e.toJson()).toList(),
            'p_details': details.map((e) => e.toJson()).toList(),
          },
        );
        return;
      } on PostgrestException catch (e) {
        if (!_isMissingSaveHistoryRpc(e)) rethrow;
      }

      // Get creator's username
      final creatorProfile = await _client
          .from('profiles')
          .select('username')
          .eq('id', userId)
          .maybeSingle();
      final creatorName = creatorProfile?['username'] as String? ?? 'Seseorang';

      // Insert the split bill
      final insertedBill = await _client
          .from('split_bills')
          .insert({
            'creator_id': userId,
            'title': entry.title,
            'total_amount': entry.totalAmount,
            'items': entry.items.map((e) => e.toJson()).toList(),
            'details': entry.details.map((e) => e.toJson()).toList(),
          })
          .select('id')
          .single();

      final billId = insertedBill['id'] as String;

      // Insert participants and send notifications
      for (final line in details) {
        // Check if participant is a real user (UUID format)
        final isRealUser = RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
          caseSensitive: false,
        ).hasMatch(line.participantId);

        if (isRealUser && line.participantId != userId) {
          // Insert as participant. This is critical for participant history.
          await _client.from('split_bill_participants').insert({
            'split_bill_id': billId,
            'user_id': line.participantId,
            'participant_name': line.participantName,
            'amount': line.grandTotal,
          });

          // Send notification. The split bill itself remains valid if this fails.
          try {
            await _notifService.createNotification(
              userId: line.participantId,
              type: 'split_invite',
              title: 'Split Bill Baru',
              body:
                  '$creatorName mengundang kamu ke split bill "${entry.title}" - ${_formatRupiah(line.grandTotal)}',
              data: {'bill_id': billId},
            );
          } catch (e, stackTrace) {
            developer.log(
              'Split bill saved but notification failed',
              name: 'Splitz.HistoryService',
              error: e,
              stackTrace: stackTrace,
            );
          }
        }
      }

      // Also add creator as participant
      final creatorLine = details
          .where((l) => l.participantId == userId)
          .firstOrNull;
      if (creatorLine != null) {
        await _client.from('split_bill_participants').insert({
          'split_bill_id': billId,
          'user_id': userId,
          'participant_name': creatorLine.participantName,
          'amount': creatorLine.grandTotal,
        });
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error saving history entry',
        name: 'Splitz.HistoryService',
        error: e,
        stackTrace: stackTrace,
      );
      // Rethrow for error handling upstream
      rethrow;
    }
  }

  bool _isMissingSaveHistoryRpc(PostgrestException error) {
    final message = error.message.toLowerCase();
    return error.code == 'PGRST202' ||
        message.contains('save_split_bill_history') &&
            message.contains('could not find');
  }

  String _formatRupiah(int amount) => rupiahFormatter.format(amount);

  /// Hide a single split bill history entry for the current user only.
  Future<void> deleteEntry(String entryId) async {
    _requireCurrentUserId();

    try {
      await _client.rpc(
        'hide_my_split_bill_history',
        params: {'p_split_bill_id': entryId},
      );
    } catch (e, stackTrace) {
      developer.log(
        'Error deleting history entry',
        name: 'Splitz.HistoryService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
