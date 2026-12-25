import '../../jobs/models/job_model.dart';

class CustomerModel {
  final List<Map> sites;
  final List<JobModel> history;
  final List<Map> invoices;
  final List<Map> amcContracts;
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final String? city;
  final String? pincode;
  final String? referenceSource;
  final String? referrerName;
  final String? referenceNotes;
  final String? notes;
  final bool isArchived;
  final DateTime? createdAt;
  final int roUnitsCount;
  final int serviceJobsCount;
  final bool duplicatePhoneWarning;
  final String? duplicateWarningText;

  CustomerModel({
    this.history = const [],
    this.sites = const [],
    this.invoices = const [],
    this.amcContracts = const [],
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.city,
    this.pincode,
    this.referenceSource,
    this.referrerName,
    this.referenceNotes,
    this.notes,
    this.isArchived = false,
    this.createdAt,
    this.roUnitsCount = 0,
    this.serviceJobsCount = 0,
    this.duplicatePhoneWarning = false,
    this.duplicateWarningText,
  });

  int get outstandingPaise => invoices.fold<int>(0, (sum, inv) {
    final total = int.tryParse(inv['totalPaise']?.toString() ?? '0') ?? 0;
    final paid = int.tryParse(inv['paidAmountPaise']?.toString() ?? '0') ?? 0;
    final diff = total - paid;
    return sum + (diff > 0 ? diff : 0);
  });

  int get activeAmcCount =>
      amcContracts.where((c) => c['status']?.toString() == 'ACTIVE').length;

  DateTime? get lastServiceDate {
    DateTime? latest;
    for (final visit in history) {
      if (!visit.isCompleted || visit.kind != 'SERVICE') continue;
      final date =
          visit.completedAt ?? (visit.hasSchedule ? visit.scheduledAt : null);
      if (date != null && (latest == null || date.isAfter(latest))) {
        latest = date;
      }
    }
    return latest;
  }

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    int roUnits = 0;
    if (json['_count'] is Map && json['_count']['roUnits'] != null) {
      roUnits = int.tryParse(json['_count']['roUnits'].toString()) ?? 0;
    } else if (json['roUnits'] is List) {
      roUnits = (json['roUnits'] as List).length;
    }

    int jobs = 0;
    if (json['_count'] is Map && json['_count']['serviceJobs'] != null) {
      jobs = int.tryParse(json['_count']['serviceJobs'].toString()) ?? 0;
    } else if (json['serviceJobs'] is List) {
      jobs = (json['serviceJobs'] as List).length;
    }

    return CustomerModel(
      sites: (json['addresses'] as List? ?? []).whereType<Map>().toList(),
      invoices: (json['invoices'] as List? ?? []).whereType<Map>().toList(),
      amcContracts: (json['amcContracts'] as List? ?? [])
          .whereType<Map>()
          .toList(),
      history: [
        for (final row in json['serviceJobs'] as List? ?? const [])
          // Nearby uses the terminal update timestamp when no separate completion date exists.
          JobModel.fromJson({
            ...row as Map<String, dynamic>,
            if (row['status'] == 'COMPLETED' && row['completedAt'] == null)
              'completedAt': row['updatedAt'],
          }),
      ],
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      pincode: json['pincode']?.toString(),
      referenceSource: json['referenceSource']?.toString(),
      referrerName: json['referrerName']?.toString(),
      referenceNotes: json['referenceNotes']?.toString(),
      notes: json['notes']?.toString(),
      isArchived: json['isArchived'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      roUnitsCount: roUnits,
      serviceJobsCount: jobs,
      duplicatePhoneWarning:
          json['duplicatePhoneWarning'] == true ||
          json['duplicateWarning'] is String,
      duplicateWarningText: json['duplicateWarning']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'city': city,
      'pincode': pincode,
      'email': email,
      'address': address,
      'referenceSource': referenceSource,
      'referrerName': referrerName,
      'referenceNotes': referenceNotes,
      'notes': notes,
    };
  }
}
