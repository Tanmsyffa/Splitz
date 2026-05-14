import 'package:splitz/features/dashboard/domain/entities/bill_history_entry.dart';

class DashboardState {
  const DashboardState({
    required this.monthlyTotal,
    required this.historyEntries,
    required this.isLoadingHistory,
  });

  const DashboardState.initial()
      : monthlyTotal = 0,
        historyEntries = const <BillHistoryEntry>[],
        isLoadingHistory = false;

  final int monthlyTotal;
  final List<BillHistoryEntry> historyEntries;
  final bool isLoadingHistory;

  DashboardState copyWith({
    int? monthlyTotal,
    List<BillHistoryEntry>? historyEntries,
    bool? isLoadingHistory,
  }) {
    return DashboardState(
      monthlyTotal: monthlyTotal ?? this.monthlyTotal,
      historyEntries: historyEntries ?? this.historyEntries,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
    );
  }
}
