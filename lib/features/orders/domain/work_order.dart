enum OrderStatus {
  open('open', 'Abierta'),
  inProgress('in_progress', 'En progreso'),
  resolved('resolved', 'Resuelta'),
  closed('closed', 'Cerrada');

  const OrderStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static OrderStatus fromDb(String? value) {
    return OrderStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => OrderStatus.open,
    );
  }
}

enum OrderPriority {
  low('low', 'Baja'),
  medium('medium', 'Media'),
  high('high', 'Alta'),
  critical('critical', 'Crítica');

  const OrderPriority(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static OrderPriority fromDb(String? value) {
    return OrderPriority.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => OrderPriority.medium,
    );
  }
}

class WorkOrder {
  const WorkOrder({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.status,
    required this.priority,
    required this.createdBy,
    this.assignedTo,
    required this.createdAt,
    this.resolvedAt,
  });

  final String id;
  final String title;
  final String description;
  final String location;
  final OrderStatus status;
  final OrderPriority priority;
  final String createdBy;
  final String? assignedTo;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  factory WorkOrder.fromJson(Map<String, dynamic> json) {
    return WorkOrder(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      status: OrderStatus.fromDb(json['status']?.toString()),
      priority: OrderPriority.fromDb(json['priority']?.toString()),
      createdBy: json['created_by']?.toString() ?? '',
      assignedTo: json['assigned_to']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.tryParse(json['resolved_at'].toString())
          : null,
    );
  }
}
