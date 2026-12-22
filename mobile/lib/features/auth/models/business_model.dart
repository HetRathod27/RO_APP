class BusinessModel {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? city;
  final String? state;
  final String? pincode;
  final String? role;
  final Map<String, int>? counts;

  BusinessModel({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.city,
    this.state,
    this.pincode,
    this.role,
    this.counts,
  });

  factory BusinessModel.fromJson(Map<String, dynamic> json) {
    Map<String, int>? counts;
    if (json['counts'] is Map) {
      counts = (json['counts'] as Map).map(
        (key, value) =>
            MapEntry(key.toString(), int.tryParse(value.toString()) ?? 0),
      );
    }
    return BusinessModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      pincode: json['pincode']?.toString(),
      role: json['role']?.toString(),
      counts: counts,
    );
  }
}
