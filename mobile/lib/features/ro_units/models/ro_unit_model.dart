import '../../jobs/models/job_model.dart';

class ROUnitModel {
  final List<JobModel> history;
  final String id;
  final String customerId;
  final String? addressId, roModelId, replacesId;
  final String status;
  final String? replacedByProductId;
  final DateTime? replacedAt;
  final String? primaryPhotoId;
  final List<String> photoIds;
  final String? siteAddress;
  final Map<String, String> components;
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
    this.replacedByProductId,
    this.replacedAt,
    this.primaryPhotoId,
    this.photoIds = const [],
    this.siteAddress,
    this.components = const {},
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

    final photos = json['photos'] as List?;
    final site = json['site'] as Map?;
    final siteText = [
      site?['label'],
      site?['lines'],
      site?['area'],
      site?['city'],
      site?['pincode'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');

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
      replacedByProductId: json['replacedByProductId']?.toString(),
      replacedAt: json['replacedAt'] != null
          ? DateTime.tryParse(json['replacedAt'].toString())
          : null,
      primaryPhotoId: photos?.firstOrNull?['id']?.toString(),
      photoIds: [
        for (final row in photos ?? const [])
          if (row is Map && row['id'] != null) row['id'].toString(),
      ],
      siteAddress: siteText.isEmpty ? null : siteText,
      components: {
        for (final row in (json['components'] as List? ?? const []))
          if (row is Map)
            row['type'].toString(): (row['identifier'] ?? row['value'])
                .toString(),
      },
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
      if (addressId != null) 'addressId': addressId,
      if (roModelId != null) 'roModelId': roModelId,
      if (category == 'RO' && color != null) 'color': color,
      if (category == 'GEYSER' && geyserType != null) 'geyserType': geyserType,
      if (category == 'SOLAR' && capacityLitres != null)
        'capacityLitres': capacityLitres,
      if (id.isEmpty) ...{
        if (replacesId != null) 'replacesId': replacesId,
        'category': category,
      } else ...{
        if (status == 'ACTIVE' || status == 'INACTIVE') 'status': status,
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
