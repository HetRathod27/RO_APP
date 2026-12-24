class InvoiceModel {
  final int discountPaise;
  final Map<String, dynamic> snapshot;
  int get advance => payments
      .where((p) => p.type == 'ADVANCE')
      .fold(0, (a, p) => a + int.parse(p.amountPaise));
  int get serviceIncomeAllocatedPaise => payments
      .where((p) => p.type == 'SERVICE_INCOME')
      .fold(0, (a, p) => a + int.parse(p.amountPaise));
  // Normalize only historical Sterling display names. Keep the issued snapshot intact.
  String receiptBusinessName(String accountName) {
    final issued = snapshot['businessName']?.toString().trim() ?? '';
    final name = issued.isEmpty ? accountName.trim() : issued;
    return switch (name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ')) {
      'sterling' ||
      'sterling ro' ||
      'sterling ro management' ||
      'sterling water solution' ||
      'sterling water solutions' => 'Sterling Water Solutions',
      _ => name,
    };
  }

  String setting(String key) => snapshot['settings']?[key]?.toString() ?? '';
  String get reference => snapshot['reference']?.toString() ?? '';
  int get taxPercentBps =>
      int.tryParse(snapshot['taxPercentBps']?.toString() ?? '0') ?? 0;
  Map<String, dynamic> get components =>
      Map<String, dynamic>.from(snapshot['components'] as Map? ?? const {});
  String get productLabel {
    final p = snapshot['product'];
    if (p is! Map) return '';
    final brand = (p['brand']?.toString() ?? '').trim();
    final cat = p['category']?.toString() ?? 'RO';
    final detail = switch (cat) {
      'SOLAR' =>
        p['capacityLitres'] != null
            ? 'Solar ${p['capacityLitres']} L'
            : 'Solar heater',
      'GEYSER' =>
        p['geyserType'] != null ? '${p['geyserType']} Geyser' : 'Geyser',
      _ => [
        p['model']?.toString(),
        p['color']?.toString(),
      ].where((v) => v != null && v.trim().isNotEmpty).join(' • '),
    };
    final serial = p['serialNumber']?.toString();
    return [
      if (brand.isNotEmpty) brand,
      if (detail.isNotEmpty) detail else cat,
      if (serial != null && serial.trim().isNotEmpty) 'S/N: $serial',
    ].join(' · ');
  }

  String? get paymentUri {
    final amount = balancePaise;
    if (amount <= 0 || setting('upiId').isEmpty || setting('payee').isEmpty) {
      return null;
    }
    final params = {
      'pa': setting('upiId'),
      'pn': setting('payee'),
      'am': '${amount ~/ 100}.${(amount % 100).toString().padLeft(2, '0')}',
      'cu': 'INR',
      'tn': invoiceNumber,
      'tr': invoiceNumber,
    };
    return 'upi://pay?${params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}';
  }

  final String id;
  final String customerId;
  final String? serviceJobId;
  final String invoiceNumber; // REC-XXXX-00001
  final String totalPaise;
  final String taxPaise;
  final String paidAmountPaise;
  final String status; // UNPAID, PARTIALLY_PAID, PAID
  final String? notes;
  final DateTime createdAt;
  final String? customerName;
  final String? customerPhone;
  final String? customerAddress;
  final List<InvoiceItemModel> items;
  final List<PaymentModel> payments;

  InvoiceModel({
    required this.id,
    required this.customerId,
    this.serviceJobId,
    required this.invoiceNumber,
    this.discountPaise = 0,
    this.snapshot = const {},
    required this.totalPaise,
    this.taxPaise = '0',
    this.paidAmountPaise = '0',
    required this.status,
    this.notes,
    required this.createdAt,
    this.customerName,
    this.customerPhone,
    this.customerAddress,
    this.items = const [],
    this.payments = const [],
  });

  int get subtotalPaise =>
      int.parse(totalPaise) - int.parse(taxPaise) + discountPaise;
  int get balancePaise {
    final tot = int.tryParse(totalPaise) ?? 0;
    final pd = int.tryParse(paidAmountPaise) ?? 0;
    return tot - pd;
  }

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    String? cName;
    String? cPhone;
    String? cAddress;
    if (json['customer'] is Map) {
      cName = json['customer']['name']?.toString();
      cPhone = json['customer']['phone']?.toString();
      cAddress = json['customer']['address']?.toString();
    }

    List<InvoiceItemModel> items = [];
    final rawItems = json['lineItems'] ?? json['items'];
    if (rawItems is List) {
      items = rawItems.map((e) => InvoiceItemModel.fromJson(e)).toList();
    }

    List<PaymentModel> payments = [];
    if (json['payments'] is List) {
      payments = (json['payments'] as List)
          .map((e) => PaymentModel.fromJson(e))
          .toList();
    }

    return InvoiceModel(
      snapshot: Map<String, dynamic>.from(
        json["receiptSnapshot"] as Map? ?? {},
      ),
      discountPaise: int.tryParse(json["discountPaise"].toString()) ?? 0,
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      serviceJobId: json['serviceJobId']?.toString(),
      invoiceNumber:
          json['receiptNumber']?.toString() ??
          json['invoiceNumber']?.toString() ??
          '',
      totalPaise:
          json['totalPaise']?.toString() ??
          json['totalAmountPaise']?.toString() ??
          '0',
      taxPaise:
          json['taxAmountPaise']?.toString() ??
          json['taxPaise']?.toString() ??
          '0',
      paidAmountPaise: json['paidAmountPaise']?.toString() ?? '0',
      status: json['status']?.toString() ?? 'UNPAID',
      notes: json['notes']?.toString(),
      createdAt:
          DateTime.tryParse(
            json['issueDate']?.toString() ??
                json['createdAt']?.toString() ??
                '',
          ) ??
          DateTime.now(),
      customerName: cName,
      customerPhone: cPhone,
      customerAddress: cAddress,
      items: items,
      payments: payments,
    );
  }
}

class InvoiceItemModel {
  final String description;
  final int quantity;
  final String unitRatePaise;
  final String totalPaise;

  InvoiceItemModel({
    required this.description,
    required this.quantity,
    required this.unitRatePaise,
    required this.totalPaise,
  });

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    return InvoiceItemModel(
      description: json['description']?.toString() ?? '',
      quantity: int.tryParse(json['quantity']?.toString() ?? '1') ?? 1,
      unitRatePaise: json['unitRatePaise']?.toString() ?? '0',
      totalPaise:
          (json['lineTotalPaise'] ?? json['totalPaise'])?.toString() ?? '0',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'description': description,
      'quantity': quantity,
      'unitRatePaise': int.tryParse(unitRatePaise) ?? 0,
    };
  }
}

class PaymentModel {
  final String type;
  final String id;
  final String amountPaise;
  final String paymentMethod; // CASH, UPI, BANK_TRANSFER, CHEQUE
  final String? referencePaymentId;
  final String? notes;
  final DateTime createdAt;

  PaymentModel({
    required this.id,
    required this.amountPaise,
    required this.paymentMethod,
    this.type = 'RECEIPT',
    this.referencePaymentId,
    this.notes,
    required this.createdAt,
  });

  bool get isRefund => (int.tryParse(amountPaise) ?? 0) < 0;
  bool get isCorrection => type == 'CORRECTION';

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      type: json['type']?.toString() ?? 'RECEIPT',
      id: json['id']?.toString() ?? '',
      amountPaise: json['amountPaise']?.toString() ?? '0',
      paymentMethod:
          (json['method'] ?? json['paymentMethod'])?.toString() ?? 'CASH',
      referencePaymentId: json['referencePaymentId']?.toString(),
      notes: json['notes']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
