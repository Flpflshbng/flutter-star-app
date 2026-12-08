import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_star_app/core/config/supabase_config.dart';
import 'package:flutter_star_app/features/orders/domain/dashboard_metrics.dart';
import 'package:flutter_star_app/features/orders/domain/work_order.dart';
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

  Future<List<WorkOrder>> getOrders({OrderStatus? statusFilter}) async {
    var query = _client.from('work_orders').select();

    if (statusFilter != null) {
      query = query.eq('status', statusFilter.dbValue);
    }

    final rows = await query.order('created_at', ascending: false);
    return (rows as List)
        .map((row) => WorkOrder.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<void> createOrder({
    required String title,
    required String description,
    required String location,
    required OrderPriority priority,
    String? assignedTo,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('No hay sesión activa para crear una orden.');
    }

    await _client.from('work_orders').insert({
      'title': title.trim(),
      'description': description.trim(),
      'location': location.trim(),
      'priority': priority.dbValue,
      'status': OrderStatus.open.dbValue,
      'created_by': userId,
      'assigned_to': assignedTo ?? userId,
    });
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  }) async {
    await _client
        .from('work_orders')
        .update({'status': newStatus.dbValue})
        .eq('id', orderId);
  }
}

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return OrdersRepository(client);
});
