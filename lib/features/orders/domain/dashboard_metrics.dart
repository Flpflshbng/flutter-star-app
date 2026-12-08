class DashboardMetrics {
  const DashboardMetrics({
    required this.totalOrders,
    required this.openCount,
    required this.inProgressCount,
    required this.resolvedCount,
    required this.closedCount,
    required this.criticalOpenCount,
    required this.avgResolutionHours,
  });

  final int totalOrders;
  final int openCount;
  final int inProgressCount;
  final int resolvedCount;
  final int closedCount;
  final int criticalOpenCount;
  final double avgResolutionHours;

  factory DashboardMetrics.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? 0;
    }

    double parseDouble(dynamic v) {
      if (v is double) return v;
      if (v is num) return v.toDouble();
      return double.tryParse(v?.toString() ?? '') ?? 0.0;
    }

    return DashboardMetrics(
      totalOrders: parseInt(json['total_orders']),
      openCount: parseInt(json['open_count']),
      inProgressCount: parseInt(json['in_progress_count']),
      resolvedCount: parseInt(json['resolved_count']),
      closedCount: parseInt(json['closed_count']),
      criticalOpenCount: parseInt(json['critical_open_count']),
      avgResolutionHours: parseDouble(json['avg_resolution_hours']),
    );
  }
}
