class ReceiptItem {
  const ReceiptItem({
    required this.id,
    required this.name,
    required this.price,
  });

  final String id;
  final String name;
  final int price;

  ReceiptItem copyWith({
    String? id,
    String? name,
    int? price,
  }) {
    return ReceiptItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
    );
  }
}
