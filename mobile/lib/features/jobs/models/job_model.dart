class JobModel {
  final String id;
  final String customerId;
  final String kind;
  final String? category;
  final Map<String, String> components;
  final String? roUnitId;
  final String? technicianId;
  final String
  status; // SCHEDULED, ASSIGNED, IN_PROGRESS, COMPLETED, CANCELLED, RESCHEDULE_REQUIRED
  final String priority; // LOW, MEDIUM, HIGH, URGENT
  final String description;
  final DateTime scheduledAt;
  final DateTime? completedAt;
  final bool amcCovered;
  final String? amcContractId;
  final DateTime? createdAt;

  // Joined metadata
  final String? customerName;
  final String? customerPhone;
  final String? customerAddress;
  final String? siteId;
  final List<Map> installationModels;
  final String? destination;
  final String? thumbnailId;
  final String? previousVisit;
  final bool hasSchedule;
  final String? unitBrand;
  final String? unitModel;
  final String? unitColor;
  final String? unitGeyserType;
  final int? unitCapacityLitres;
  final String? unitSerialNumber;
  final String? completionNotes;
  final String? technicianName;
  final List<Map<String, dynamic>> previousVisits;
  final List<Map<String, dynamic>> activities;

  String get unitSummary => [
    unitBrand,
    category,
    if (category == 'RO') unitModel,
    if (category == 'RO') unitColor,
    if (category == 'SOLAR' && unitCapacityLitres != null)
      '$unitCapacityLitres L',
    if (category == 'GEYSER') unitGeyserType,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

  final List<JobPartUsageModel> partsUsed;
  final List<JobStatusHistoryModel> statusHistory;
  final List<JobScheduleHistoryModel> scheduleHistory;

  JobModel({
    required this.id,
    required this.customerId,
    this.kind = 'SERVICE',
    this.category,
    this.components = const {},
    this.roUnitId,
    this.technicianId,
    required this.status,
    required this.priority,
    required this.description,
    required this.scheduledAt,
    this.completedAt,
    this.amcCovered = false,
    this.amcContractId,
    this.createdAt,
    this.customerName,
    this.customerPhone,
    this.customerAddress,
    this.siteId,
    this.installationModels = const [],
    this.destination,
    this.previousVisit,
    this.thumbnailId,
    this.hasSchedule = true,
    this.unitBrand,
    this.unitModel,
    this.unitColor,
    this.unitGeyserType,
    this.unitCapacityLitres,
    this.unitSerialNumber,
    this.completionNotes,
    this.technicianName,
    this.previousVisits = const [],
    this.activities = const [],
    this.partsUsed = const [],
    this.statusHistory = const [],
    this.scheduleHistory = const [],
  });

  bool get isTerminal => status == 'COMPLETED' || status == 'CANCELLED';
  bool get isScheduled => status == 'SCHEDULED';
  bool get isAssigned => status == 'ASSIGNED';
  bool get isInProgress => status == 'IN_PROGRESS';
  bool get isCompleted => status == 'COMPLETED';
  bool get isCancelled => status == 'CANCELLED';
  bool get isRescheduleRequired => status == 'RESCHEDULE_REQUIRED';

  factory JobModel.fromJson(Map<String, dynamic> json) {
    String? cName;
    String? cPhone;
    String? cAddress;
    if (json['customer'] is Map) {
      cName = json['customer']['name']?.toString();
      cPhone = json['customer']['phone']?.toString();
      cAddress = json['customer']['address']?.toString();
    }

    final site = (json['roUnit']?['site'] ?? json['installationSite']) as Map?;
    final address = [
      site?['lines'],
      site?['area'],
      site?['city'],
      site?['pincode'],
    ].whereType<String>().where((x) => x.trim().isNotEmpty).join(', ');
    if (address.isNotEmpty) cAddress = address;
    final history = json['roUnit']?['serviceJobs'] as List?;
    final previous = history?.firstOrNull;
    final photos = json['roUnit']?['photos'] as List?;
    String? uBrand;
    String? uModel;
    if (json['roUnit'] is Map) {
      uBrand = json['roUnit']['brand']?.toString();
      uModel = json['roUnit']['model']?.toString();
    }

    String? tName;
    if ((json['assignedTechnician'] ?? json['technician']) is Map &&
        (json['assignedTechnician'] ?? json['technician'])['user'] is Map) {
      tName = (json['assignedTechnician'] ?? json['technician'])['user']['name']
          ?.toString();
    }

    List<JobPartUsageModel> parts = [];
    if ((json['partUsages'] ?? json['partsUsed']) is List) {
      parts = ((json['partUsages'] ?? json['partsUsed']) as List)
          .map((e) => JobPartUsageModel.fromJson(e))
          .toList();
    }

    List<JobStatusHistoryModel> sHistory = [];
    if (json['statusHistory'] is List) {
      sHistory = (json['statusHistory'] as List)
          .map((e) => JobStatusHistoryModel.fromJson(e))
          .toList();
    }

    List<JobScheduleHistoryModel> schHistory = [];
    if (json['scheduleHistory'] is List) {
      schHistory = (json['scheduleHistory'] as List)
          .map((e) => JobScheduleHistoryModel.fromJson(e))
          .toList();
    }

    return JobModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      kind:
          json['kind']?.toString() ??
          json['serviceType']?.toString() ??
          'SERVICE',
      category: json['roUnit']?['category']?.toString(),
      components: {
        for (final row in (json['roUnit']?['components'] as List? ?? []))
          row['type'].toString(): (row['identifier'] ?? row['value'])
              .toString(),
      },
      roUnitId: json['roUnitId']?.toString(),
      technicianId: (json['assignedTechnicianId'] ?? json['technicianId'])
          ?.toString(),
      status: json['status']?.toString() ?? 'SCHEDULED',
      priority: json['priority']?.toString() ?? 'MEDIUM',
      description:
          (json['issueDescription'] ?? json['description'])?.toString() ?? '',
      scheduledAt:
          DateTime.tryParse(
            json['scheduledAt']?.toString() ??
                json['scheduledDate']?.toString() ??
                '',
          )?.toLocal() ??
          DateTime.now(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
      amcContractId: json['amcContractId']?.toString(),
      amcCovered: json['amcCovered'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      customerName: cName,
      customerPhone: cPhone,
      customerAddress: cAddress,
      siteId:
          site?['id']?.toString() ?? json['installationAddressId']?.toString(),
      installationModels: (json['installationModels'] as List? ?? [])
          .whereType<Map>()
          .toList(),
      hasSchedule: json['scheduledAt'] != null || json['scheduledDate'] != null,
      destination: site?['latitude'] != null && site?['longitude'] != null
          ? "${site!['latitude']},${site['longitude']}"
          : cAddress,
      previousVisit:
          previous?['completionNotes'] ?? previous?['issueDescription'],
      thumbnailId: photos?.firstOrNull?['id'],
      unitBrand: uBrand,
      unitModel: uModel,
      unitColor: json['roUnit']?['color']?.toString(),
      unitGeyserType: json['roUnit']?['geyserType']?.toString(),
      unitCapacityLitres: json['roUnit']?['capacityLitres'] as int?,
      unitSerialNumber: json['roUnit']?['serialNumber']?.toString(),
      completionNotes: json['completionNotes']?.toString(),
      technicianName: tName,
      previousVisits: [
        for (final row in history ?? const [])
          if (row is Map) Map<String, dynamic>.from(row),
      ],
      activities: [
        for (final row in (json['activities'] as List? ?? const []))
          if (row is Map) Map<String, dynamic>.from(row),
      ],
      partsUsed: parts,
      statusHistory: sHistory,
      scheduleHistory: schHistory,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      if (roUnitId != null && roUnitId!.isNotEmpty) 'roUnitId': roUnitId,
      'issueDescription': description,
      'serviceType': kind,
      if (kind == 'INSTALLATION' && roUnitId == null && siteId != null)
        'installationAddressId': siteId,
      if (hasSchedule) 'scheduledAt': scheduledAt.toUtc().toIso8601String(),
      if (amcCovered) 'amcCovered': true,
      if (amcCovered) 'amcContractId': amcContractId,
    };
  }
}

class JobPartUsageModel {
  final String id;
  final String inventoryItemId;
  final String itemName;
  final int quantityUsed;

  JobPartUsageModel({
    required this.id,
    required this.inventoryItemId,
    required this.itemName,
    required this.quantityUsed,
  });

  factory JobPartUsageModel.fromJson(Map<String, dynamic> json) {
    String name = 'Part';
    if (json['inventoryItem'] is Map) {
      name = json['inventoryItem']['name']?.toString() ?? 'Part';
    }
    return JobPartUsageModel(
      id: json['id']?.toString() ?? '',
      inventoryItemId: json['inventoryItemId']?.toString() ?? '',
      itemName: name,
      quantityUsed: int.tryParse(json['quantityUsed']?.toString() ?? '1') ?? 1,
    );
  }
}

class JobStatusHistoryModel {
  final String id;
  final String previousStatus;
  final String newStatus;
  final String? reason;
  final DateTime changedAt;
  final String? actor;

  JobStatusHistoryModel({
    required this.id,
    required this.previousStatus,
    required this.newStatus,
    this.reason,
    required this.changedAt,
    this.actor,
  });

  factory JobStatusHistoryModel.fromJson(Map<String, dynamic> json) {
    return JobStatusHistoryModel(
      id: json['id']?.toString() ?? '',
      previousStatus: json['previousStatus']?.toString() ?? '',
      newStatus: json['newStatus']?.toString() ?? '',
      reason: json['reason']?.toString(),
      actor: json['changedByUser']?['name']?.toString(),
      changedAt:
          DateTime.tryParse(json['changedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class JobScheduleHistoryModel {
  final String id;
  final DateTime? previousScheduledAt;
  final DateTime newScheduledAt;
  final String reason;
  final DateTime changedAt;
  final String? actor;

  JobScheduleHistoryModel({
    required this.id,
    required this.previousScheduledAt,
    required this.newScheduledAt,
    required this.reason,
    required this.changedAt,
    this.actor,
  });

  factory JobScheduleHistoryModel.fromJson(Map<String, dynamic> json) {
    return JobScheduleHistoryModel(
      id: json['id']?.toString() ?? '',
      previousScheduledAt: DateTime.tryParse(
        json['previousScheduledAt']?.toString() ?? '',
      )?.toLocal(),
      newScheduledAt:
          DateTime.tryParse(
            json['newScheduledAt']?.toString() ?? '',
          )?.toLocal() ??
          DateTime.now(),
      reason: json['reason']?.toString() ?? '',
      actor: json['changedByUser']?['name']?.toString(),
      changedAt:
          DateTime.tryParse(json['changedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
