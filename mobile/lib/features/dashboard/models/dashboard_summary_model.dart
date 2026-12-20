class DashboardSummaryModel {
  final bool backupDue;
  final int installations, todayServices;
  final List<Map> recentVisits;
  final int todayVisits;
  final int overdueVisits;
  final int followUps;
  final int expiring;
  final int totalCustomers;
  final int totalRoUnits;
  final int totalJobs;
  final Map<String, int> jobsByStatus;
  final String totalInvoicedPaise;
  final String totalCollectedPaise;
  final String totalOutstandingPaise;
  final int activeAmcCount;
  final int remainingVisits;

  DashboardSummaryModel({
    this.todayVisits = 0,
    this.overdueVisits = 0,
    this.followUps = 0,
    this.expiring = 0,
    this.backupDue = false,
    this.installations = 0,
    this.todayServices = 0,
    this.recentVisits = const [],
    required this.totalCustomers,
    required this.totalRoUnits,
    required this.totalJobs,
    required this.jobsByStatus,
    required this.totalInvoicedPaise,
    required this.totalCollectedPaise,
    required this.totalOutstandingPaise,
    required this.activeAmcCount,
    required this.remainingVisits,
  });

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final overview = json['overview'] as Map<String, dynamic>? ?? {};
    final jobs = json['jobs'] as Map<String, dynamic>? ?? {};
    final financial = json['financial'] as Map<String, dynamic>? ?? {};
    final amc = json['amc'] as Map<String, dynamic>? ?? {};

    final rawJobsByStatus = jobs['byStatus'] as Map<String, dynamic>? ?? {};
    final jobsByStatus = rawJobsByStatus.map(
      (k, v) => MapEntry(k, int.tryParse(v.toString()) ?? 0),
    );

    return DashboardSummaryModel(
      recentVisits: (overview['recentVisits'] as List? ?? [])
          .whereType<Map>()
          .toList(),
      installations: overview['installations'] ?? 0,
      todayServices: overview['todayServices'] ?? overview['todayVisits'] ?? 0,
      backupDue: overview['backupDue'] == true,
      expiring: overview['expiring'] ?? 0,
      followUps: overview['followUps'] ?? 0,
      overdueVisits: overview['overdueVisits'] ?? 0,
      todayVisits: overview['todayVisits'] ?? 0,
      totalCustomers:
          int.tryParse(overview['totalCustomers']?.toString() ?? '0') ?? 0,
      totalRoUnits:
          int.tryParse(overview['totalRoUnits']?.toString() ?? '0') ?? 0,
      totalJobs: int.tryParse(jobs['total']?.toString() ?? '0') ?? 0,
      jobsByStatus: jobsByStatus,
      totalInvoicedPaise: financial['totalInvoicedPaise']?.toString() ?? '0',
      totalCollectedPaise: financial['totalCollectedPaise']?.toString() ?? '0',
      totalOutstandingPaise:
          financial['totalOutstandingPaise']?.toString() ?? '0',
      activeAmcCount:
          int.tryParse(amc['activeContractsCount']?.toString() ?? '0') ?? 0,
      remainingVisits:
          int.tryParse(amc['remainingVisits']?.toString() ?? '0') ?? 0,
    );
  }
}
