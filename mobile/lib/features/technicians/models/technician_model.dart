class TechnicianModel {
  final String membershipId;
  final String userId;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String status; // ACTIVE, INACTIVE
  final DateTime? createdAt;
  final int activeJobsCount;

  TechnicianModel({
    required this.membershipId,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    this.createdAt,
    this.activeJobsCount = 0,
  });

  bool get isActive => status == 'ACTIVE';

  factory TechnicianModel.fromJson(Map<String, dynamic> json) {
    String name = json['name']?.toString() ?? '';
    String email = json['email']?.toString() ?? '';
    String phone = json['phone']?.toString() ?? '';

    if (json['user'] is Map) {
      name = json['user']['name']?.toString() ?? name;
      email = json['user']['email']?.toString() ?? email;
      phone = json['user']['phone']?.toString() ?? phone;
    }

    return TechnicianModel(
      membershipId:
          json['membershipId']?.toString() ?? json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      name: name,
      email: email,
      phone: phone,
      role: json['role']?.toString() ?? 'TECHNICIAN',
      status: json['status']?.toString() ?? 'ACTIVE',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      activeJobsCount:
          int.tryParse(json['activeJobsCount']?.toString() ?? '0') ?? 0,
    );
  }
}
