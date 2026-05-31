class QuoteModel {
  final int id;
  final String status; // DRAFT, SENT, APPROVED, REJECTED
  final String? notes;
  final double totalAmount;
  final List<QuoteItemModel> items;
  final String? expiresAt;

  const QuoteModel({
    required this.id,
    required this.status,
    this.notes,
    required this.totalAmount,
    required this.items,
    this.expiresAt,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    return QuoteModel(
      id: json['id'],
      status: json['status'] ?? 'SENT',
      notes: json['notes'],
      totalAmount: double.tryParse(
        (json['total_amount'] ?? json['total'] ?? 0).toString(),
      ) ?? 0.0,
      items: (json['items'] as List? ?? [])
          .map((i) => QuoteItemModel.fromJson(i))
          .toList(),
      expiresAt: json['expires_at'],
    );
  }

  List<QuoteItemModel> get parts =>
      items.where((i) => i.itemType == 'PART').toList();

  List<QuoteItemModel> get labor =>
      items.where((i) => i.itemType == 'LABOR').toList();

  List<QuoteItemModel> get fees =>
      items.where((i) => i.itemType != 'PART' && i.itemType != 'LABOR').toList();

  double get partsTotal =>
      parts.fold(0.0, (sum, i) => sum + i.lineTotal);

  double get laborTotal =>
      labor.fold(0.0, (sum, i) => sum + i.lineTotal);
}

class QuoteItemModel {
  final int id;
  final String itemType; // PART, LABOR, or FEE
  final String description;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  const QuoteItemModel({
    required this.id,
    required this.itemType,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory QuoteItemModel.fromJson(Map<String, dynamic> json) {
    return QuoteItemModel(
      id: json['id'],
      itemType: json['item_type'] ?? json['type'] ?? 'PART',
      description: json['description'] ?? '',
      quantity: json['quantity'] ?? json['qty'] ?? 1,
      unitPrice: double.tryParse(json['unit_price'].toString()) ?? 0.0,
      lineTotal: double.tryParse(
        (json['line_total'] ?? json['total'] ?? 0).toString(),
      ) ?? 0.0,
    );
  }
}
