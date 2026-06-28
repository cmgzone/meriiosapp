import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/brand_colors.dart';
import '../../config/spacing.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../ui/empty_state.dart';

class AdminDomainsScreen extends StatefulWidget {
  const AdminDomainsScreen({super.key});

  @override
  State<AdminDomainsScreen> createState() => _AdminDomainsScreenState();
}

class _AdminDomainsScreenState extends State<AdminDomainsScreen> {
  late Future<List<AdminDomain>> _future;

  @override
  void initState() {
    super.initState();
    _future = AdminService.instance.listDomains();
  }

  Future<void> _refresh() async {
    setState(() => _future = AdminService.instance.listDomains());
    await _future;
  }

  Future<void> _add() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add domain'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'merishawschools.sc.ke',
            labelText: 'Domain name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    try {
      await AdminService.instance.createDomain(domain: result);
      _refresh();
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _delete(AdminDomain d) async {
    final ok = await _confirm(
      context,
      'Delete domain?',
      'This will remove ${d.name} from mailcow.',
    );
    if (ok != true) return;
    try {
      await AdminService.instance.deleteDomain(d.name);
      _refresh();
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  void _showError(Object e) {
    final s = e.toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.startsWith('Exception: ') ? s.substring(11) : s),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Domains')),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        color: context.appPrimary,
        onRefresh: _refresh,
        child: _body(),
      ),
    );
  }

  Widget _body() {
    return FutureBuilder<List<AdminDomain>>(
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
            title: 'Could not load domains',
            message: '${snap.error}',
            actionLabel: 'Retry',
            onAction: _refresh,
          );
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.domain_outlined,
            title: 'No domains',
            message: 'Add a domain to start creating mailboxes.',
            actionLabel: 'Add domain',
            onAction: _add,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
          itemBuilder: (context, i) {
            final d = list[i];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Spacing.lg,
                vertical: Spacing.xs,
              ),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.domain_outlined,
                  color: Color(0xFF6366F1),
                  size: 20,
                ),
              ),
              title: Text(
                d.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${d.mailboxes} mailboxes · ${d.aliases} aliases',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: context.appMuted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!d.active)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: BrandColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Disabled',
                        style: TextStyle(
                          fontSize: 11,
                          color: BrandColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: BrandColors.error,
                    ),
                    onPressed: () => _delete(d),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

Future<bool?> _confirm(BuildContext context, String title, String body) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton.tonal(
          style: FilledButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
}
