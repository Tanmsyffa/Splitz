import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';

class SplitCalculator {
  const SplitCalculator._();

  static List<SplitResultLine> calculate({
    required List<Participant> participants,
    required List<BillItem> items,
    required double taxPercent,
    required double servicePercent,
    required int discountAmount,
  }) {
    if (participants.isEmpty) return const <SplitResultLine>[];

    final Map<String, int> subtotalByParticipant = {
      for (final p in participants) p.id: 0,
    };

    for (final item in items) {
      if (item.assignedParticipantIds.isEmpty) continue;
      final assignees = item.assignedParticipantIds
          .where(subtotalByParticipant.containsKey)
          .toList();
      if (assignees.isEmpty) continue;

      final eachShare = item.price ~/ assignees.length;
      final remainder = item.price % assignees.length;
      for (var i = 0; i < assignees.length; i++) {
        final participantId = assignees[i];
        final compensation = i == 0 ? remainder : 0;
        subtotalByParticipant[participantId] =
            subtotalByParticipant[participantId]! + eachShare + compensation;
      }
    }

    final subtotal = subtotalByParticipant.values.fold<int>(0, (a, b) => a + b);
    if (subtotal <= 0) {
      return participants
          .map(
            (p) => SplitResultLine(
              participantId: p.id,
              participantName: p.name,
              itemSubtotal: 0,
              taxShare: 0,
              serviceShare: 0,
              discountShare: 0,
              grandTotal: 0,
            ),
          )
          .toList();
    }

    final taxAmount = ((subtotal * taxPercent) / 100).round();
    final serviceAmount = ((subtotal * servicePercent) / 100).round();
    final taxShare = _proportionalAllocate(
      amount: taxAmount,
      participants: participants,
      subtotalByParticipant: subtotalByParticipant,
      subtotal: subtotal,
    );
    final serviceShare = _proportionalAllocate(
      amount: serviceAmount,
      participants: participants,
      subtotalByParticipant: subtotalByParticipant,
      subtotal: subtotal,
    );
    final discountShare = _proportionalAllocate(
      amount: discountAmount,
      participants: participants,
      subtotalByParticipant: subtotalByParticipant,
      subtotal: subtotal,
    );

    return participants.map((p) {
      final base = subtotalByParticipant[p.id] ?? 0;
      final tax = taxShare[p.id] ?? 0;
      final service = serviceShare[p.id] ?? 0;
      final discount = discountShare[p.id] ?? 0;
      final total = base + tax + service - discount;
      return SplitResultLine(
        participantId: p.id,
        participantName: p.name,
        itemSubtotal: base,
        taxShare: tax,
        serviceShare: service,
        discountShare: discount,
        grandTotal: total < 0 ? 0 : total,
      );
    }).toList();
  }

  static Map<String, int> _proportionalAllocate({
    required int amount,
    required List<Participant> participants,
    required Map<String, int> subtotalByParticipant,
    required int subtotal,
  }) {
    final result = <String, int>{};
    final remainders = <String, double>{};
    var allocated = 0;
    final eligibleParticipants = participants
        .where((p) => (subtotalByParticipant[p.id] ?? 0) > 0)
        .toList();

    for (final p in participants) {
      result[p.id] = 0;
    }

    if (eligibleParticipants.isEmpty) {
      return result;
    }

    for (final p in eligibleParticipants) {
      final base = subtotalByParticipant[p.id]!;
      final exact = (base / subtotal) * amount;
      final floored = exact.floor();
      result[p.id] = floored;
      remainders[p.id] = exact - floored;
      allocated += floored;
    }

    var remaining = amount - allocated;
    final sorted = remainders.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    var idx = 0;
    while (remaining > 0 && sorted.isNotEmpty) {
      final key = sorted[idx % sorted.length].key;
      result[key] = result[key]! + 1;
      remaining--;
      idx++;
    }

    return result;
  }
}
