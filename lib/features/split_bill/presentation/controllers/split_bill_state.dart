import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';

class SplitBillState {
  const SplitBillState({
    required this.participants,
    required this.items,
    required this.taxPercent,
    required this.servicePercent,
    required this.discountAmount,
  });

  const SplitBillState.initial()
      : participants = const <Participant>[],
        items = const <BillItem>[],
        taxPercent = 0,
        servicePercent = 0,
        discountAmount = 0;

  final List<Participant> participants;
  final List<BillItem> items;
  final double taxPercent;
  final double servicePercent;
  final int discountAmount;

  SplitBillState copyWith({
    List<Participant>? participants,
    List<BillItem>? items,
    double? taxPercent,
    double? servicePercent,
    int? discountAmount,
  }) {
    return SplitBillState(
      participants: participants ?? this.participants,
      items: items ?? this.items,
      taxPercent: taxPercent ?? this.taxPercent,
      servicePercent: servicePercent ?? this.servicePercent,
      discountAmount: discountAmount ?? this.discountAmount,
    );
  }
}
