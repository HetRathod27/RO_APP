import '../../../core/utils/date_formatter.dart';

class ReminderModel {
  static const categories = {
    'GENERAL': ('General', 'સામાન્ય'),
    'SERVICE': ('Service', 'સેવા'),
    'FILTER': ('Filter replacement', 'ફિલ્ટર બદલવું'),
    'AMC': ('AMC renewal', 'AMC નવીકરણ'),
    'PAYMENT': ('Payment follow-up', 'ચુકવણીની યાદ'),
    'INSTALLATION': ('Installation follow-up', 'ઇન્સ્ટોલેશન પછી સંપર્ક'),
  };
  final String category;
  final String? productId, addressId;
  static String label(String key, bool gu) {
    final pair = categories[key] ?? categories['GENERAL']!;
    return gu ? pair.$2 : pair.$1;
  }

  bool matchesDay(String filter, DateTime now) {
    if (!isPending) return false;
    final difference = DateFormatter.indiaDay(
      dueDate,
    ).compareTo(DateFormatter.indiaDay(now));
    return switch (filter) {
      'TODAY' => difference == 0,
      'OVERDUE' => difference < 0,
      'UPCOMING' => difference > 0,
      'DUE' => difference <= 0,
      _ => false,
    };
  }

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
    this.category = 'GENERAL',
    this.productId,
    this.addressId,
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
  bool get isOverdue => matchesDay('OVERDUE', DateTime.now());

  factory ReminderModel.fromJson(Map<String, dynamic> json) {
    return ReminderModel(
      id: json['id']?.toString() ?? '',
      businessId: json['businessId']?.toString() ?? '',
      category: json['category'] ?? 'GENERAL',
      productId: json['productId'],
      addressId: json['addressId'],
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
      'category': category,
      if (productId != null) 'productId': productId,
      if (addressId != null) 'addressId': addressId,
      if (description != null) 'description': description,
      'dueDate': dueDate.toUtc().toIso8601String(),
      'status': status,
      if (customerId != null) 'customerId': customerId,
      if (serviceJobId != null) 'serviceJobId': serviceJobId,
    };
  }
}
