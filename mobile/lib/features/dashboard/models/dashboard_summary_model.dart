class DashboardSummaryModel {
  final int totalCustomers;
  final int totalRoUnits;
  final int totalJobs;
  final Map<String, int> jobsByStatus;
  final String totalInvoicedPaise;
  final String totalCollectedPaise;
  final String totalOutstandingPaise;
  final int lowStockCount;
  final int activeAmcCount;
  final int remainingVisits;

  DashboardSummaryModel({
    required this.totalCustomers,
    required this.totalRoUnits,
    required this.totalJobs,
    required this.jobsByStatus,
    required this.totalInvoicedPaise,
    required this.totalCollectedPaise,
    required this.totalOutstandingPaise,
    required this.lowStockCount,
    required this.activeAmcCount,
    required this.remainingVisits,
  });

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final overview = json['overview'] as Map<String, dynamic>? ?? {};
    final jobs = json['jobs'] as Map<String, dynamic>? ?? {};
    final financial = json['financial'] as Map<String, dynamic>? ?? {};
    final inventory = json['inventory'] as Map<String, dynamic>? ?? {};
    final amc = json['amc'] as Map<String, dynamic>? ?? {};

    final rawJobsByStatus = jobs['byStatus'] as Map<String, dynamic>? ?? {};
    final jobsByStatus = rawJobsByStatus.map(
      (k, v) => MapEntry(k, int.tryParse(v.toString()) ?? 0),
    );

    return DashboardSummaryModel(
      totalCustomers: int.tryParse(overview['totalCustomers']?.toString() ?? '0') ?? 0,
      totalRoUnits: int.tryParse(overview['totalRoUnits']?.toString() ?? '0') ?? 0,
      totalJobs: int.tryParse(jobs['total']?.toString() ?? '0') ?? 0,
      jobsByStatus: jobsByStatus,
      totalInvoicedPaise: financial['totalInvoicedPaise']?.toString() ?? '0',
      totalCollectedPaise: financial['totalCollectedPaise']?.toString() ?? '0',
      totalOutstandingPaise: financial['totalOutstandingPaise']?.toString() ?? '0',
      lowStockCount: int.tryParse(inventory['lowStockCount']?.toString() ?? '0') ?? 0,
      activeAmcCount: int.tryParse(amc['activeContractsCount']?.toString() ?? '0') ?? 0,
      remainingVisits: int.tryParse(amc['remainingVisits']?.toString() ?? '0') ?? 0,
    );
  }
}

