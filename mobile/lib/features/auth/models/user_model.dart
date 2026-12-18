class UserModel {
  final String id;
  final String email;
  final String name;
  final String role;
  final String businessId;
  final String businessName;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.businessId,
    required this.businessName,
  });

  bool get isOwner => role.toUpperCase() == 'OWNER';
  bool get isTechnician => role.toUpperCase() == 'TECHNICIAN';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? json['userId']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'TECHNICIAN',
      businessId:
          (json['businessId'] ?? json['business']?['id'])?.toString() ?? '',
      businessName:
          (json['businessName'] ?? json['business']?['name'])?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role,
      'businessId': businessId,
      'businessName': businessName,
    };
  }
}
