import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/brand_colors.dart';
import '../../config/spacing.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../ui/empty_state.dart';

class AdminAliasesScreen extends StatefulWidget {
  const AdminAliasesScreen({super.key});

  @override
  State<AdminAliasesScreen> createState() => _AdminAliasesScreenState();
}

class _AdminAliasesScreenState extends State<AdminAliasesScreen> {
  late Future<List<AdminAlias>> _future;

  @override
  void initState() {
    super.initState();
    _future = AdminService.instance.listAliases();
  }

  Future<void> _refresh() async {
    setState(() => _future = AdminService.instance.listAliases());
    await _future;
  }

  Future<void> _add() async {
    final addressCtrl = TextEditingController();
    final gotoCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add alias'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: addressCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Alias address',
                hintText: 'info@merishawschools.sc.ke',
              ),
            ),
            const SizedBox(height: Spacing.md),
            TextField(
              controller: gotoCtrl,
              decoration: const InputDecoration(
                labelText: 'Forward to',
                hintText: 'user@merishawschools.sc.ke',
                helperText: 'Comma separate for multiple',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (result != true) return;
    try {
      await AdminService.instance.createAlias(
        address: addressCtrl.text.trim(),
        goto: gotoCtrl.text.trim(),
      );
      _refresh();
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _delete(AdminAlias a) async {
    try {
      await AdminService.instance.deleteAlias(a.id);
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
      appBar: AppBar(title: const Text('Aliases')),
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
    return FutureBuilder<List<AdminAlias>>(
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
            title: 'Could not load aliases',
            message: '${snap.error}',
            actionLabel: 'Retry',
            onAction: _refresh,
          );
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.alternate_email,
            title: 'No aliases',
            message: 'Create an alias to forward addresses.',
            actionLabel: 'Add alias',
            onAction: _add,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
          itemBuilder: (context, i) {
            final a = list[i];
            // Split the goto field so we can show a clean "forwarded to" list.
            final targets = a.goto
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Spacing.lg,
                vertical: Spacing.xs,
              ),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.alternate_email,
                  color: Color(0xFFF59E0B),
                  size: 20,
                ),
              ),
              title: Text(
                a.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                targets.isEmpty ? '(no forwards)' : '→ ${targets.join(", ")}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: context.appMuted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!a.active)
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
                        'Off',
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
                    onPressed: () => _delete(a),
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
