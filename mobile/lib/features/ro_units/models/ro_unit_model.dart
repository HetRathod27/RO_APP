class ROUnitModel {
  final String id;
  final String customerId;
  final String brand;
  final String? model;
  final String? serialNumber;
  final DateTime? installationDate;
  final String? address;
  final String? notes;
  final bool isArchived;
  final String? customerName;
  final String? customerPhone;

  ROUnitModel({
    required this.id,
    required this.customerId,
    required this.brand,
    this.model,
    this.serialNumber,
    this.installationDate,
    this.address,
    this.notes,
    this.isArchived = false,
    this.customerName,
    this.customerPhone,
  });

  factory ROUnitModel.fromJson(Map<String, dynamic> json) {
    String? cName;
    String? cPhone;
    if (json['customer'] is Map) {
      cName = json['customer']['name']?.toString();
      cPhone = json['customer']['phone']?.toString();
    }

    return ROUnitModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      brand: json['brand']?.toString() ?? '',
      model: json['model']?.toString(),
      serialNumber: json['serialNumber']?.toString(),
      installationDate: json['installationDate'] != null
          ? DateTime.tryParse(json['installationDate'].toString())
          : null,
      address: json['address']?.toString(),
      notes: json['notes']?.toString(),
      isArchived: json['isArchived'] == true,
      customerName: cName,
      customerPhone: cPhone,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'brand': brand,
      if (model != null && model!.isNotEmpty) 'model': model,
      if (serialNumber != null && serialNumber!.isNotEmpty) 'serialNumber': serialNumber,
      if (installationDate != null) 'installationDate': installationDate!.toIso8601String(),
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
    };
  }
}

