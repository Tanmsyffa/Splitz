class Participant {
  const Participant({
    required this.id,
    required this.name,
    this.username,
  });

  final String id;
  final String name;
  final String? username;
}

class BillItem {
  const BillItem({
    required this.id,
    required this.name,
    required this.price,
    required this.assignedParticipantIds,
  });

  final String id;
  final String name;
  final int price;
  final List<String> assignedParticipantIds;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'assignedParticipantIds': assignedParticipantIds,
      };

  factory BillItem.fromJson(Map<String, dynamic> json) => BillItem(
        id: json['id'] as String,
        name: json['name'] as String,
        price: json['price'] as int,
        assignedParticipantIds: (json['assignedParticipantIds'] as List<dynamic>).cast<String>(),
      );
}

class SplitResultLine {
  const SplitResultLine({
    required this.participantId,
    required this.participantName,
    required this.itemSubtotal,
    required this.taxShare,
    required this.serviceShare,
    required this.discountShare,
    required this.grandTotal,
  });

  final String participantId;
  final String participantName;
  final int itemSubtotal;
  final int taxShare;
  final int serviceShare;
  final int discountShare;
  final int grandTotal;

  Map<String, dynamic> toJson() => {
        'participantId': participantId,
        'participantName': participantName,
        'itemSubtotal': itemSubtotal,
        'taxShare': taxShare,
        'serviceShare': serviceShare,
        'discountShare': discountShare,
        'grandTotal': grandTotal,
      };

  factory SplitResultLine.fromJson(Map<String, dynamic> json) => SplitResultLine(
        participantId: json['participantId'] as String,
        participantName: json['participantName'] as String,
        itemSubtotal: json['itemSubtotal'] as int,
        taxShare: json['taxShare'] as int,
        serviceShare: json['serviceShare'] as int,
        discountShare: json['discountShare'] as int,
        grandTotal: json['grandTotal'] as int,
      );
}
