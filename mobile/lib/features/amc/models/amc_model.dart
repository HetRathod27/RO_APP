class AMCModel {
  final String id;
  final String customerId;
  final String? roUnitId;
  final DateTime startDate;
  final DateTime endDate;
  final int totalVisitsAllowed;
  final int visitsUsed;
  final String? amountPaise;
  final String status; // ACTIVE, EXPIRED, CANCELLED
  final String? notes;
  final String? customerName;
  final String? customerPhone;
  final String? unitBrand;
  final List<Map> visits;

  AMCModel({
    required this.id,
    required this.customerId,
    this.roUnitId,
    required this.startDate,
    required this.endDate,
    required this.totalVisitsAllowed,
    this.visitsUsed = 0,
    this.amountPaise,
    required this.status,
    this.notes,
    this.customerName,
    this.customerPhone,
    this.unitBrand,
    this.visits = const [],
  });

  int get remainingVisits => totalVisitsAllowed - visitsUsed;
  bool get isActive => status == 'ACTIVE';

  factory AMCModel.fromJson(Map<String, dynamic> json) {
    String? cName;
    String? cPhone;
    if (json['customer'] is Map) {
      cName = json['customer']['name']?.toString();
      cPhone = json['customer']['phone']?.toString();
    }

    String? uBrand;
    if (json['roUnit'] is Map) {
      uBrand = [
        json['roUnit']['brand'],
        json['roUnit']['model'],
        json['roUnit']['serialNumber'],
      ].whereType<String>().join(' ');
    }

    final end = DateTime.tryParse(json['endDate']?.toString() ?? '');
    final now = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    final expired =
        end != null && end.isBefore(DateTime.utc(now.year, now.month, now.day));
    return AMCModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      roUnitId: json['roUnitId']?.toString(),
      startDate:
          DateTime.tryParse(json['startDate']?.toString() ?? '') ??
          DateTime.now(),
      endDate:
          DateTime.tryParse(json['endDate']?.toString() ?? '') ??
          DateTime.now().add(const Duration(days: 365)),
      totalVisitsAllowed:
          int.tryParse(json['totalVisitsAllowed']?.toString() ?? '3') ?? 3,
      visitsUsed: int.tryParse(json['visitsUsed']?.toString() ?? '0') ?? 0,
      amountPaise: json['amountPaise']?.toString(),
      status: expired && json['status'] == 'ACTIVE'
          ? 'EXPIRED'
          : json['status']?.toString() ?? 'ACTIVE',
      notes: json['notes']?.toString(),
      customerName: cName,
      customerPhone: cPhone,
      unitBrand: uBrand,
      visits: (json['serviceJobs'] as List? ?? []).whereType<Map>().toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      if (roUnitId != null) 'roUnitId': roUnitId,
      if (amountPaise != null) 'amountPaise': int.parse(amountPaise!),
      'startDate': startDate.toIso8601String().split('T').first,
      'endDate': endDate.toIso8601String().split('T').first,
      'totalVisitsAllowed': totalVisitsAllowed,
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
    };
  }
}
