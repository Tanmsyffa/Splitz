import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:splitz/core/services/supabase_service.dart';
import 'package:splitz/core/services/history_service.dart';
import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';
import 'package:splitz/features/dashboard/presentation/controllers/dashboard_state.dart';

final dashboardControllerProvider =
    NotifierProvider<DashboardController, DashboardState>(
      DashboardController.new,
    );

class DashboardController extends Notifier<DashboardState> {
  final _historyService = HistoryService();
  RealtimeChannel? _historyChannel;

  @override
  DashboardState build() {
    _subscribeToHistoryChanges();
    ref.onDispose(() {
      final channel = _historyChannel;
      if (channel != null) {
        SupabaseService.client.removeChannel(channel);
      }
    });
    Future.microtask(_loadHistory);
    return const DashboardState.initial();
  }

  void _subscribeToHistoryChanges() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    final channel = SupabaseService.client
        .channel('dashboard-history-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'split_bills',
          callback: (_) => refresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'split_bill_participants',
          callback: (_) => refresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          callback: (_) => refresh(),
        )
        .subscribe();
    _historyChannel = channel;
  }

  Future<void> refresh() => _loadHistory();

  Future<void> _loadHistory() async {
    state = state.copyWith(isLoadingHistory: true);
    try {
      final entries = await _historyService.loadHistory();
      final now = DateTime.now();
      final monthlyTotal = entries
          .where((entry) {
            return entry.date.month == now.month && entry.date.year == now.year;
          })
          .fold<int>(0, (sum, e) => sum + e.totalAmount);
      state = state.copyWith(
        historyEntries: entries,
        monthlyTotal: monthlyTotal,
        isLoadingHistory: false,
      );
    } catch (e, stackTrace) {
      developer.log(
        'Error loading dashboard history',
        name: 'Splitz.DashboardController',
        error: e,
        stackTrace: stackTrace,
      );
      state = state.copyWith(isLoadingHistory: false);
    }
  }

  Future<void> addHistoryEntry(BillHistoryEntry entry) async {
    try {
      await _historyService.saveEntry(entry);
    } catch (e, stackTrace) {
      developer.log(
        'Error saving history entry',
        name: 'Splitz.DashboardController',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
    await _loadHistory();
  }

  Future<void> deleteHistoryEntry(BillHistoryEntry entry) async {
    try {
      await _historyService.deleteEntry(entry.id);
      await _loadHistory();
    } catch (e, stackTrace) {
      developer.log(
        'Error deleting history entry',
        name: 'Splitz.DashboardController',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  void setMonthlyTotal(int total) {
    state = state.copyWith(monthlyTotal: total);
  }

  void setHistoryEntries(List<BillHistoryEntry> entries) {
    state = state.copyWith(historyEntries: entries);
  }

  void setLoadingHistory(bool isLoading) {
    state = state.copyWith(isLoadingHistory: isLoading);
  }
}
