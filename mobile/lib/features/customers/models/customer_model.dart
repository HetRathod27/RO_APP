class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final String? city;
  final String? pincode;
  final String? notes;
  final bool isArchived;
  final DateTime? createdAt;
  final int roUnitsCount;
  final int serviceJobsCount;
  final bool duplicatePhoneWarning;

  CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.city,
    this.pincode,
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
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      pincode: json['pincode']?.toString(),
      notes: json['notes']?.toString(),
      isArchived: json['isArchived'] == true,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
      roUnitsCount: roUnits,
      serviceJobsCount: jobs,
      duplicatePhoneWarning: json['duplicatePhoneWarning'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      if (address != null && address!.isNotEmpty) 'address': address,
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
    };
  }
}

