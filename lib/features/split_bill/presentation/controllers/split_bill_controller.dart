import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';
import 'package:splitz/features/split_bill/domain/services/split_calculator.dart';
import 'package:splitz/features/split_bill/presentation/controllers/split_bill_state.dart';

final splitBillControllerProvider =
    NotifierProvider<SplitBillController, SplitBillState>(
      SplitBillController.new,
    );

class SplitBillController extends Notifier<SplitBillState> {
  @override
  SplitBillState build() => const SplitBillState.initial();

  void setParticipants(List<Participant> participants) {
    state = state.copyWith(participants: participants);
  }

  void setItems(List<BillItem> items) {
    state = state.copyWith(items: items);
  }

  void setTaxPercent(double taxPercent) {
    state = state.copyWith(taxPercent: taxPercent);
  }

  void setServicePercent(double servicePercent) {
    state = state.copyWith(servicePercent: servicePercent);
  }

  void setDiscountAmount(int discountAmount) {
    state = state.copyWith(discountAmount: discountAmount);
  }

  List<SplitResultLine> calculate() {
    return SplitCalculator.calculate(
      participants: state.participants,
      items: state.items,
      taxPercent: state.taxPercent,
      servicePercent: state.servicePercent,
      discountAmount: state.discountAmount,
    );
  }
}
