import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_star_app/core/config/supabase_config.dart';
import 'package:flutter_star_app/features/orders/domain/dashboard_metrics.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrdersRepository {
  OrdersRepository(this._client);

  final SupabaseClient _client;

  Future<DashboardMetrics> getDashboardMetrics() async {
    final response = await _client.rpc('get_dashboard_metrics');

    if (response is List && response.isNotEmpty) {
      return DashboardMetrics.fromJson(
        Map<String, dynamic>.from(response.first as Map),
      );
    }

    if (response is Map) {
      return DashboardMetrics.fromJson(
        Map<String, dynamic>.from(response),
      );
    }

    return const DashboardMetrics(
      totalOrders: 0,
      openCount: 0,
      inProgressCount: 0,
      resolvedCount: 0,
      closedCount: 0,
      criticalOpenCount: 0,
      avgResolutionHours: 0.0,
    );
  }
}

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return OrdersRepository(client);
});
