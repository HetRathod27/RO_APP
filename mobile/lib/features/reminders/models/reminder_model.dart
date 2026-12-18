class ReminderModel {
  final String id;
  final String businessId;
  final String title;
  final String? description;
  final DateTime dueDate;
  final String status; // PENDING, COMPLETED, DISMISSED
  final String? customerId;
  final String? serviceJobId;
  final DateTime createdAt;
  final DateTime updatedAt;

  ReminderModel({
    required this.id,
    required this.businessId,
    required this.title,
    this.description,
    required this.dueDate,
    required this.status,
    this.customerId,
    this.serviceJobId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == 'PENDING';
  bool get isCompleted => status == 'COMPLETED';
  bool get isDismissed => status == 'DISMISSED';
  bool get isOverdue => isPending && dueDate.isBefore(DateTime.now());

  factory ReminderModel.fromJson(Map<String, dynamic> json) {
    return ReminderModel(
      id: json['id']?.toString() ?? '',
      businessId: json['businessId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      dueDate:
          DateTime.tryParse(json['dueDate']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      status: json['status']?.toString() ?? 'PENDING',
      customerId: json['customerId']?.toString(),
      serviceJobId: json['serviceJobId']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'businessId': businessId,
      'title': title,
      if (description != null) 'description': description,
      'dueDate': dueDate.toUtc().toIso8601String(),
      'status': status,
      if (customerId != null) 'customerId': customerId,
      if (serviceJobId != null) 'serviceJobId': serviceJobId,
    };
  }
}
