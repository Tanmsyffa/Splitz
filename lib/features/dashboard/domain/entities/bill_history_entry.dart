import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';

class BillHistoryEntry {
  const BillHistoryEntry({
    required this.id,
    required this.title,
    required this.totalAmount,
    required this.participantCount,
    required this.date,
    this.details = const [],
    this.allDetails = const [],
    this.items = const [],
  });

  final String id;
  final String title;
  final int totalAmount;
  final int participantCount;
  final DateTime date;
  final List<SplitResultLine> details;
  final List<SplitResultLine> allDetails;
  final List<BillItem> items;

  String get createdAtLabel {
    final d = date;
    return '${d.day}/${d.month}/${d.year}';
  }
}
