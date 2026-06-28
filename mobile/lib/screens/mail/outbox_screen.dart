import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/brand_colors.dart';
import '../../config/spacing.dart';
import '../../services/cache_service.dart';
import '../../services/outbox_service.dart';
import '../../ui/empty_state.dart';

class OutboxScreen extends StatefulWidget {
  const OutboxScreen({super.key});

  @override
  State<OutboxScreen> createState() => _OutboxScreenState();
}

class _OutboxScreenState extends State<OutboxScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  bool _retryingAll = false;
  final Set<int> _retrying = {};

  @override
  void initState() {
    super.initState();
    _future = CacheService.instance.getOutbox();
  }

  void _reload() {
    setState(() {
      _future = CacheService.instance.getOutbox();
    });
  }

  Future<void> _retryAll() async {
    setState(() => _retryingAll = true);
    try {
      await OutboxService.instance.flush();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Outbox retry finished')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Some messages could not be sent')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _retryingAll = false);
        _reload();
      }
    }
  }

  Future<void> _retryOne(Map<String, dynamic> item) async {
    final id = (item['id'] as num).toInt();
    setState(() => _retrying.add(id));
    try {
      await OutboxService.instance.retryEntry(item);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Message sent')));
      }
    } catch (e) {
      if (mounted) {
        final message = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Still in Outbox: $message')));
      }
    } finally {
      if (mounted) {
        setState(() => _retrying.remove(id));
        _reload();
      }
    }
  }

  Future<void> _deleteOne(int id) async {
    await OutboxService.instance.remove(id);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Removed from Outbox')));
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Outbox'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _reload,
          ),
          IconButton(
            icon: _retryingAll
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_outlined),
            tooltip: 'Retry all',
            onPressed: _retryingAll ? null : _retryAll,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: context.appPrimary,
              ),
            );
          }
          if (snap.hasError) {
            return EmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load Outbox',
              message: snap.error.toString().replaceFirst('Exception: ', ''),
              actionLabel: 'Retry',
              onAction: _reload,
            );
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.outbox_outlined,
              title: 'Outbox is empty',
              message: 'Unsent messages will appear here.',
              actionLabel: 'Compose',
              onAction: () => context.push('/mail/compose'),
            );
          }
          return RefreshIndicator(
            color: context.appPrimary,
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
              itemCount: items.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, indent: 72),
              itemBuilder: (context, index) => _OutboxTile(
                item: items[index],
                retrying: _retrying.contains(
                  (items[index]['id'] as num).toInt(),
                ),
                onRetry: () => _retryOne(items[index]),
                onDelete: () => _deleteOne((items[index]['id'] as num).toInt()),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/mail/compose'),
        icon: const Icon(Icons.edit_outlined, size: 20),
        label: const Text('Compose'),
      ),
    );
  }
}

class _OutboxTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool retrying;
  final VoidCallback onRetry;
  final VoidCallback onDelete;

  const _OutboxTile({
    required this.item,
    required this.retrying,
    required this.onRetry,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final to = _decodeList(item['to_addrs'] as String?);
    final cc = _decodeList(item['cc'] as String?);
    final bcc = _decodeList(item['bcc'] as String?);
    final subject = (item['subject'] as String?)?.trim();
    final body = (item['body'] as String?)?.trim();
    final error = (item['error'] as String?)?.replaceFirst('Exception: ', '');
    final createdAt = DateTime.fromMillisecondsSinceEpoch(
      (item['createdAt'] as num?)?.toInt() ?? 0,
    );

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: context.appChip,
        child: Icon(Icons.outbox_outlined, color: context.appPrimary),
      ),
      title: Text(
        subject?.isNotEmpty == true ? subject! : '(No subject)',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: FontWeight.w600, color: context.appText),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            'To: ${to.isEmpty ? '(none)' : to.join(', ')}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: context.appTextSoft),
          ),
          if (cc.isNotEmpty || bcc.isNotEmpty)
            Text(
              [
                if (cc.isNotEmpty) 'Cc: ${cc.join(', ')}',
                if (bcc.isNotEmpty) 'Bcc: ${bcc.join(', ')}',
              ].join('  '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: context.appMuted),
            ),
          if (body?.isNotEmpty == true)
            Text(
              body!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: context.appMuted),
            ),
          if (error?.isNotEmpty == true)
            Text(
              error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: BrandColors.error),
            ),
          Text(
            _formatDate(createdAt),
            style: TextStyle(fontSize: 11.5, color: context.appMutedLight),
          ),
        ],
      ),
      trailing: Wrap(
        spacing: 2,
        children: [
          IconButton(
            icon: retrying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_outlined),
            tooltip: 'Retry',
            onPressed: retrying ? null : onRetry,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }

  List<String> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    return decoded is List
        ? decoded.map((value) => value.toString()).toList()
        : [];
  }

  String _formatDate(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
  }
}
