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
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String id;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  factory OrderAttachment.fromJson(Map<String, dynamic> json) {
    return OrderAttachment(
      id: json['id']?.toString() ?? '',
      fileName: json['file_name']?.toString() ?? '',
      mimeType: json['mime_type']?.toString() ?? '',
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
    );
  }
}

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
  late final Stream<List<OrderComment>> _commentsStream;
  late final Future<List<OrderAttachment>> _attachmentsFuture;
  Map<String, String> _profilesMap = const {};
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final client = ref.read(supabaseClientProvider);

    _commentsStream = client
        .from('order_comments')
        .stream(primaryKey: ['id'])
        .eq('order_id', widget.order.id)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map((row) => OrderComment.fromJson(Map<String, dynamic>.from(row)))
              .toList(),
        );

    _attachmentsFuture = client
        .from('order_attachments')
        .select('id, file_name, mime_type, size_bytes')
        .eq('order_id', widget.order.id)
        .order('created_at', ascending: true)
        .then(
          (rows) => (rows as List)
              .map(
                (r) => OrderAttachment.fromJson(Map<String, dynamic>.from(r as Map)),
              )
              .toList(),
        );

    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    try {
      final client = ref.read(supabaseClientProvider);
      final rows = await client.from('profiles').select('id, full_name');
      final map = <String, String>{};
      for (final row in (rows as List)) {
        final m = Map<String, dynamic>.from(row as Map);
        final id = m['id']?.toString() ?? '';
        final name = m['full_name']?.toString() ?? '';
        if (id.isNotEmpty && name.isNotEmpty) {
          map[id] = name;
        }
      }
      if (mounted) {
        setState(() => _profilesMap = map);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} $h:$min';
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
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
    final theme = Theme.of(context);
    final order = widget.order;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Orden'),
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
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  order.location,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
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
                                  label: Text('Prioridad: ${order.priority.label}'),
                                ),
                                Chip(
                                  label: Text(
                                    'Creada: ${_formatDate(order.createdAt)}',
                                  ),
                                ),
                                if (order.resolvedAt != null)
                                  Chip(
                                    label: Text(
                                      'Resuelta: ${_formatDate(order.resolvedAt!)}',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FutureBuilder<List<OrderAttachment>>(
                      future: _attachmentsFuture,
                      builder: (context, snapshot) {
                        final attachments = snapshot.data ?? const [];
                        if (attachments.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Evidencias Adjuntas (${attachments.length})',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...attachments.map(
                              (att) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: Icon(
                                    att.mimeType.startsWith('image/')
                                        ? Icons.image_outlined
                                        : Icons.picture_as_pdf_outlined,
                                  ),
                                  title: Text(att.fileName),
                                  subtitle: Text(
                                    '${att.mimeType} · ${_formatSize(att.sizeBytes)}',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        );
                      },
                    ),
                    Text(
                      'Bitácora en Tiempo Real',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    StreamBuilder<List<OrderComment>>(
                      stream: _commentsStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Card(
                            color: theme.colorScheme.errorContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                'Error en bitácora: ${snapshot.error}',
                                style: TextStyle(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        final comments = snapshot.data!;
                        if (comments.isEmpty) {
                          return const Card(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Aún no hay comentarios en esta orden.'),
                            ),
                          );
                        }
                        return Column(
                          children: comments.map((c) {
                            final authorName =
                                _profilesMap[c.authorId] ?? 'Usuario en terreno';
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  child: Text(
                                    authorName.characters.first.toUpperCase(),
                                  ),
                                ),
                                title: Text(
                                  authorName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(c.body),
                                ),
                                trailing: Text(
                                  _formatDate(c.createdAt),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            );
                          }).toList(),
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
