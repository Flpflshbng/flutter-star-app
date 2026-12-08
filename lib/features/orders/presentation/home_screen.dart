import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_star_app/features/auth/data/auth_repository.dart';
import 'package:flutter_star_app/features/orders/data/orders_repository.dart';
import 'package:flutter_star_app/features/orders/domain/dashboard_metrics.dart';
import 'package:flutter_star_app/features/orders/domain/work_order.dart';
import 'package:go_router/go_router.dart';

final myProfileProvider = FutureProvider.autoDispose<UserProfile?>((ref) {
  return ref.watch(authRepositoryProvider).getMyProfile();
});

final dashboardMetricsProvider =
    FutureProvider.autoDispose<DashboardMetrics>((ref) {
  return ref.watch(ordersRepositoryProvider).getDashboardMetrics();
});

class StatusFilterNotifier extends Notifier<OrderStatus?> {
  @override
  OrderStatus? build() => null;

  void setFilter(OrderStatus? value) => state = value;
}

final selectedStatusFilterProvider =
    NotifierProvider.autoDispose<StatusFilterNotifier, OrderStatus?>(
  StatusFilterNotifier.new,
);

final ordersListProvider =
    FutureProvider.autoDispose<List<WorkOrder>>((ref) async {
  final filter = ref.watch(selectedStatusFilterProvider);
  return ref.watch(ordersRepositoryProvider).getOrders(statusFilter: filter);
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _refreshAll(WidgetRef ref) {
    ref.invalidate(myProfileProvider);
    ref.invalidate(dashboardMetricsProvider);
    ref.invalidate(ordersListProvider);
  }

  Color _priorityColor(OrderPriority priority, ThemeData theme) {
    return switch (priority) {
      OrderPriority.critical => theme.colorScheme.error,
      OrderPriority.high => Colors.orange.shade800,
      OrderPriority.medium => theme.colorScheme.primary,
      OrderPriority.low => theme.colorScheme.outline,
    };
  }

  Color _statusColor(OrderStatus status, ThemeData theme) {
    return switch (status) {
      OrderStatus.open => Colors.blue.shade700,
      OrderStatus.inProgress => Colors.amber.shade800,
      OrderStatus.resolved => Colors.green.shade700,
      OrderStatus.closed => theme.colorScheme.outline,
    };
  }

  Future<void> _openCreateOrderDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    var selectedPriority = OrderPriority.medium;
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Nueva Orden en Terreno'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Título',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final t = v?.trim() ?? '';
                          if (t.length < 3) return 'Mínimo 3 caracteres';
                          if (t.length > 120) return 'Máximo 120 caracteres';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: locCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Ubicación / Sector',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v?.trim().length ?? 0) < 2
                            ? 'Ingresa la ubicación'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Descripción de la incidencia',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v?.trim().length ?? 0) < 5
                            ? 'Mínimo 5 caracteres'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<OrderPriority>(
                        initialValue: selectedPriority,
                        decoration: const InputDecoration(
                          labelText: 'Prioridad',
                          border: OutlineInputBorder(),
                        ),
                        items: OrderPriority.values
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(p.label),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedPriority = val);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    try {
                      await ref.read(ordersRepositoryProvider).createOrder(
                            title: titleCtrl.text,
                            description: descCtrl.text,
                            location: locCtrl.text,
                            priority: selectedPriority,
                          );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Error al crear: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    titleCtrl.dispose();
    descCtrl.dispose();
    locCtrl.dispose();

    if (created == true) {
      _refreshAll(ref);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(myProfileProvider);
    final metricsAsync = ref.watch(dashboardMetricsProvider);
    final ordersAsync = ref.watch(ordersListProvider);
    final selectedFilter = ref.watch(selectedStatusFilterProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Órdenes en Terreno'),
        actions: [
          IconButton(
            tooltip: 'Actualizar todo',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshAll(ref),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateOrderDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nueva orden'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                profileAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (error, _) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Error al cargar perfil: $error'),
                    ),
                  ),
                  data: (profile) {
                    if (profile == null) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Perfil no encontrado en Supabase.'),
                        ),
                      );
                    }
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            profile.isSupervisor
                                ? Icons.admin_panel_settings_outlined
                                : Icons.handyman_outlined,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        title: Text(
                          profile.fullName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          profile.isSupervisor
                              ? 'Rol: Supervisor · Acceso global (RLS activo)'
                              : 'Rol: Técnico · Órdenes asignadas o creadas (RLS activo)',
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Resumen Operativo (RPC)',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                metricsAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (error, _) => Card(
                    color: theme.colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No se pudieron cargar las métricas: $error',
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                  data: (m) => Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MetricCard(
                        label: 'Total Órdenes',
                        value: '${m.totalOrders}',
                        icon: Icons.assignment_outlined,
                      ),
                      _MetricCard(
                        label: 'Abiertas',
                        value: '${m.openCount}',
                        icon: Icons.folder_open_outlined,
                      ),
                      _MetricCard(
                        label: 'En Progreso',
                        value: '${m.inProgressCount}',
                        icon: Icons.engineering_outlined,
                      ),
                      _MetricCard(
                        label: 'Resueltas',
                        value: '${m.resolvedCount}',
                        icon: Icons.check_circle_outline,
                      ),
                      _MetricCard(
                        label: 'Cerradas',
                        value: '${m.closedCount}',
                        icon: Icons.lock_outline,
                      ),
                      _MetricCard(
                        label: 'Críticas Abiertas',
                        value: '${m.criticalOpenCount}',
                        icon: Icons.warning_amber_rounded,
                        highlightError: m.criticalOpenCount > 0,
                      ),
                      _MetricCard(
                        label: 'Prom. Resolución',
                        value: '${m.avgResolutionHours.toStringAsFixed(2)} h',
                        icon: Icons.schedule_outlined,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Órdenes de Trabajo',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ordersAsync.when(
                      data: (list) => Chip(label: Text('${list.length} visibles')),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Todas'),
                      selected: selectedFilter == null,
                      onSelected: (_) => ref
                          .read(selectedStatusFilterProvider.notifier)
                          .setFilter(null),
                    ),
                    ...OrderStatus.values.map(
                      (st) => ChoiceChip(
                        label: Text(st.label),
                        selected: selectedFilter == st,
                        onSelected: (_) => ref
                            .read(selectedStatusFilterProvider.notifier)
                            .setFilter(st),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ordersAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (error, _) => Card(
                    color: theme.colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Error al cargar órdenes: $error',
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                  data: (orders) {
                    if (orders.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No hay órdenes visibles para este filtro o rol.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: orders.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        final pColor = _priorityColor(order.priority, theme);
                        final sColor = _statusColor(order.status, theme);

                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => context.push(
                              '/orders/${order.id}',
                              extra: order,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              order.title,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              order.location,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      DropdownButton<OrderStatus>(
                                        value: order.status,
                                        items: OrderStatus.values
                                            .map(
                                              (s) => DropdownMenuItem(
                                                value: s,
                                                child: Text(s.label),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (newStatus) async {
                                          if (newStatus == null ||
                                              newStatus == order.status) {
                                            return;
                                          }
                                          try {
                                            await ref
                                                .read(ordersRepositoryProvider)
                                                .updateOrderStatus(
                                                  orderId: order.id,
                                                  newStatus: newStatus,
                                                );
                                            _refreshAll(ref);
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'No se pudo actualizar estado: $e',
                                                  ),
                                                ),
                                              );
                                            }
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(order.description),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            _Badge(
                                              label:
                                                  'Prioridad: ${order.priority.label}',
                                              color: pColor,
                                            ),
                                            _Badge(
                                              label:
                                                  'Estado: ${order.status.label}',
                                              color: sColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        'Ver bitácora →',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlightError = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlightError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 215,
      child: Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: highlightError
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: highlightError ? theme.colorScheme.error : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
