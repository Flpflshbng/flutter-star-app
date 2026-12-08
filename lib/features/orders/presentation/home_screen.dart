import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_star_app/features/auth/data/auth_repository.dart';
import 'package:flutter_star_app/features/orders/data/orders_repository.dart';
import 'package:flutter_star_app/features/orders/domain/dashboard_metrics.dart';

final myProfileProvider = FutureProvider.autoDispose<UserProfile?>((ref) {
  return ref.watch(authRepositoryProvider).getMyProfile();
});

final dashboardMetricsProvider =
    FutureProvider.autoDispose<DashboardMetrics>((ref) {
  return ref.watch(ordersRepositoryProvider).getDashboardMetrics();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(myProfileProvider);
    final metricsAsync = ref.watch(dashboardMetricsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Órdenes en Terreno'),
        actions: [
          IconButton(
            tooltip: 'Actualizar métricas',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(dashboardMetricsProvider);
              ref.invalidate(myProfileProvider);
            },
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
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
                              ? 'Rol: Supervisor · Acceso global'
                              : 'Rol: Técnico · Órdenes asignadas/propias',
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
                      padding: EdgeInsets.all(32),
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
              ],
            ),
          ),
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
