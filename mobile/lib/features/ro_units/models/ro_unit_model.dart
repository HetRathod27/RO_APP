import '../../jobs/models/job_model.dart';

class ROUnitModel {
  final List<JobModel> history;
  final String id;
  final String customerId;
  final String? addressId, roModelId, replacesId;
  final String status;
  String get displayName => [
    brand,
    category,
    if (category == 'RO') model,
    if (category == 'RO') color,
    if (category == 'SOLAR' && capacityLitres != null) '$capacityLitres L',
    if (category == 'GEYSER') geyserType,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
  final String category;
  final String? color, geyserType;
  final int? capacityLitres;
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
    this.history = const [],
    required this.id,
    required this.customerId,
    required this.brand,
    this.category = 'RO',
    this.addressId,
    this.roModelId,
    this.replacesId,
    this.status = 'ACTIVE',
    this.color,
    this.geyserType,
    this.capacityLitres,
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
      history: [
        for (final row in json['serviceJobs'] as List? ?? const [])
          JobModel.fromJson(row),
      ],
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      addressId: json['addressId']?.toString(),
      roModelId: json['roModelId']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      category: json['category']?.toString() ?? 'RO',
      color: json['color']?.toString(),
      capacityLitres: json['capacityLitres'] as int?,
      geyserType: json['geyserType']?.toString(),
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
      if (id.isEmpty) ...{
        if (addressId != null) 'addressId': addressId,
        if (roModelId != null) 'roModelId': roModelId,
        if (replacesId != null) 'replacesId': replacesId,
        'category': category,
        'color': color,
        'geyserType': geyserType,
        'capacityLitres': capacityLitres,
      },
      'brand': brand,
      'model': model,
      'serialNumber': serialNumber,
      'address': address,
      'notes': notes,
      'installationDate': installationDate?.toIso8601String().split('T').first,
    };
  }
}
