import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_star_app/core/config/supabase_config.dart';
import 'package:flutter_star_app/features/orders/domain/work_order.dart';

class OrderComment {
  const OrderComment({
    required this.id,
    required this.orderId,
    required this.authorId,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String authorId;
  final String body;
  final DateTime createdAt;

  factory OrderComment.fromJson(Map<String, dynamic> json) {
    return OrderComment(
      id: json['id']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? '',
      authorId: json['author_id']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class OrderAttachment {
  const OrderAttachment({
    required this.id,
    required this.orderId,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final DateTime createdAt;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }

  factory OrderAttachment.fromJson(Map<String, dynamic> json) {
    final rawSize = json['size_bytes'];
    final parsedSize = rawSize is int
        ? rawSize
        : rawSize is num
            ? rawSize.toInt()
            : int.tryParse(rawSize?.toString() ?? '') ?? 0;

    return OrderAttachment(
      id: json['id']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? '',
      fileName: json['file_name']?.toString() ?? 'archivo',
      mimeType: json['mime_type']?.toString() ?? 'application/octet-stream',
      sizeBytes: parsedSize,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

final orderCommentsStreamProvider =
    StreamProvider.autoDispose.family<List<OrderComment>, String>((ref, orderId) {
  final client = ref.watch(supabaseClientProvider);
  return client
      .from('order_comments')
      .stream(primaryKey: ['id'])
      .eq('order_id', orderId)
      .order('created_at', ascending: true)
      .map(
        (rows) => rows
            .map((row) => OrderComment.fromJson(Map<String, dynamic>.from(row)))
            .toList(),
      );
});

final orderAttachmentsProvider =
    FutureProvider.autoDispose.family<List<OrderAttachment>, String>(
        (ref, orderId) async {
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('order_attachments')
      .select()
      .eq('order_id', orderId)
      .order('created_at', ascending: false);

  return (rows as List)
      .map(
        (row) => OrderAttachment.fromJson(Map<String, dynamic>.from(row as Map)),
      )
      .toList();
});

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.order,
  });

  final WorkOrder order;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  final _commentCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    final client = ref.read(supabaseClientProvider);
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _sending = true);
    try {
      await client.from('order_comments').insert({
        'order_id': widget.order.id,
        'author_id': userId,
        'body': text,
      });
      _commentCtrl.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo publicar el comentario: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync =
        ref.watch(orderCommentsStreamProvider(widget.order.id));
    final attachmentsAsync =
        ref.watch(orderAttachmentsProvider(widget.order.id));
    final theme = Theme.of(context);
    final order = widget.order;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Orden'),
        actions: [
          IconButton(
            tooltip: 'Actualizar evidencias',
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.invalidate(orderAttachmentsProvider(widget.order.id)),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              order.location,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(order.description),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Chip(label: Text('Estado: ${order.status.label}')),
                                Chip(
                                  label:
                                      Text('Prioridad: ${order.priority.label}'),
                                ),
                                if (order.resolvedAt != null)
                                  Chip(
                                    label: Text(
                                      'Resuelta: ${order.resolvedAt!.toLocal()}',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Evidencias Registradas',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    attachmentsAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (error, _) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text('Evidencias no disponibles: $error'),
                        ),
                      ),
                      data: (items) {
                        if (items.isEmpty) {
                          return const Card(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Text('Sin evidencias adjuntas en esta orden.'),
                            ),
                          );
                        }
                        return Column(
                          children: items
                              .map(
                                (att) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: Icon(
                                      att.mimeType.startsWith('image/')
                                          ? Icons.image_outlined
                                          : Icons.description_outlined,
                                    ),
                                    title: Text(att.fileName),
                                    subtitle: Text(
                                      '${att.mimeType} · ${att.formattedSize}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Bitácora en Tiempo Real',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    commentsAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (error, _) => Card(
                        color: theme.colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            'Error en bitácora: $error',
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ),
                      data: (comments) {
                        if (comments.isEmpty) {
                          return const Card(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Aún no hay comentarios en esta orden.'),
                            ),
                          );
                        }
                        return Column(
                          children: comments
                              .map(
                                (c) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: const Icon(Icons.chat_bubble_outline),
                                    title: Text(c.body),
                                    subtitle: Text(
                                      c.createdAt.toLocal().toString(),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentCtrl,
                        enabled: !_sending,
                        onSubmitted: (_) => _sendComment(),
                        decoration: const InputDecoration(
                          hintText: 'Escribe una nota de avance o diagnóstico...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _sending ? null : _sendComment,
                      icon: const Icon(Icons.send),
                      label: const Text('Enviar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
