import '../../jobs/models/job_model.dart';

class CustomerModel {
  final List<Map> sites;
  final List<JobModel> history;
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

  CustomerModel({
    this.history = const [],
    this.sites = const [],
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
  });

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
      history: [
        for (final row in json['serviceJobs'] as List? ?? const [])
          JobModel.fromJson(row),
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
