class InventoryItemModel {
  final String id;
  final String name;
  final String? partNumber;
  final String unitPricePaise;
  final int stockQuantity;
  final int lowStockThreshold;
  final DateTime? createdAt;
  final List<StockAdjustmentModel> adjustments;

  InventoryItemModel({
    required this.id,
    required this.name,
    this.partNumber,
    required this.unitPricePaise,
    required this.stockQuantity,
    this.lowStockThreshold = 5,
    this.createdAt,
    this.adjustments = const [],
  });

  bool get isLowStock => stockQuantity <= lowStockThreshold;

  factory InventoryItemModel.fromJson(Map<String, dynamic> json) {
    List<StockAdjustmentModel> adjs = [];
    if (json['adjustments'] is List) {
      adjs = (json['adjustments'] as List)
          .map((e) => StockAdjustmentModel.fromJson(e))
          .toList();
    }

    return InventoryItemModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      partNumber: (json['sku'] ?? json['partNumber'])?.toString(),
      unitPricePaise: json['unitPricePaise']?.toString() ?? '0',
      stockQuantity:
          int.tryParse(
            json['quantityInStock']?.toString() ??
                json['stockQuantity']?.toString() ??
                '0',
          ) ??
          0,
      lowStockThreshold:
          int.tryParse(
            json['reorderThreshold']?.toString() ??
                json['lowStockThreshold']?.toString() ??
                '5',
          ) ??
          5,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      adjustments: adjs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (partNumber != null && partNumber!.isNotEmpty) 'sku': partNumber,
      'reorderThreshold': lowStockThreshold,
      'initialStock': stockQuantity,
      'unitPricePaise': int.parse(unitPricePaise),
    };
  }
}

class StockAdjustmentModel {
  final String id;
  final int quantityDelta;
  final String reasonCode;
  final String? notes;
  final DateTime createdAt;

  StockAdjustmentModel({
    required this.id,
    required this.quantityDelta,
    required this.reasonCode,
    this.notes,
    required this.createdAt,
  });

  factory StockAdjustmentModel.fromJson(Map<String, dynamic> json) {
    return StockAdjustmentModel(
      id: json['id']?.toString() ?? '',
      quantityDelta:
          int.tryParse(
            (json['delta'] ?? json['quantityDelta'])?.toString() ?? '0',
          ) ??
          0,
      reasonCode: json['reasonCode']?.toString() ?? 'PURCHASE_RECEIPT',
      notes: json['notes']?.toString(),
      createdAt:
          DateTime.tryParse(
            (json['adjustedAt'] ?? json['createdAt'])?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }
}
