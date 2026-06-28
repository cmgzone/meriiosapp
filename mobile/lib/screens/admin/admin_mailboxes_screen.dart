import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/spacing.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../ui/empty_state.dart';
import '../../ui/sender_avatar.dart';

class AdminMailboxesScreen extends StatefulWidget {
  const AdminMailboxesScreen({super.key});

  @override
  State<AdminMailboxesScreen> createState() => _AdminMailboxesScreenState();
}

class _AdminMailboxesScreenState extends State<AdminMailboxesScreen> {
  late Future<List<AdminMailbox>> _future;

  @override
  void initState() {
    super.initState();
    _future = AdminService.instance.listMailboxes();
  }

  Future<void> _refresh() async {
    setState(() => _future = AdminService.instance.listMailboxes());
    await _future;
  }

  Future<void> _add() async {
    final formKey = GlobalKey<FormState>();
    String localPart = '';
    String domain = '';
    String name = '';
    String password = '';
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add mailbox'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Local part',
                          hintText: 'jane',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Required' : null,
                        onChanged: (v) => localPart = v,
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Domain',
                          hintText: 'merishawschools.sc.ke',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Required' : null,
                        onChanged: (v) => domain = v,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    hintText: 'Jane Doe',
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (v) => name = v,
                ),
                const SizedBox(height: Spacing.md),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Password'),
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 chars' : null,
                  onChanged: (v) => password = v,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (result != true) return;
    try {
      await AdminService.instance.createMailbox(
        localPart: localPart,
        domain: domain,
        name: name,
        password: password,
      );
      _refresh();
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _resetPassword(AdminMailbox m) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Reset password',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: context.appMuted),
            ),
            const SizedBox(height: Spacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result.length < 6) return;
    try {
      await AdminService.instance.updateMailboxPassword(m.username, result);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Password updated')));
      }
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _delete(AdminMailbox m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete mailbox?'),
        content: Text(
          'Permanently delete ${m.username}? This cannot be undone.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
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
    if (ok != true) return;
    try {
      await AdminService.instance.deleteMailbox(m.username);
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

  String _fmtSize(int bytes) {
    if (bytes <= 0) return '0 MB';
    const mb = 1024 * 1024;
    if (bytes < mb) return '< 1 MB';
    return '${(bytes / mb).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mailboxes')),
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
    return FutureBuilder<List<AdminMailbox>>(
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
            title: 'Could not load mailboxes',
            message: '${snap.error}',
            actionLabel: 'Retry',
            onAction: _refresh,
          );
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.mark_email_unread_outlined,
            title: 'No mailboxes',
            message: 'Create a mailbox to get started.',
            actionLabel: 'Add mailbox',
            onAction: _add,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
          itemBuilder: (context, i) {
            final m = list[i];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Spacing.lg,
                vertical: Spacing.xs,
              ),
              leading: SenderAvatar(name: m.username, radius: 20),
              title: Text(
                m.username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${m.name.isEmpty ? "(no name)" : m.name} · ${_fmtSize(m.used)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: context.appMuted),
              ),
              trailing: PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: context.appMuted),
                onSelected: (v) {
                  if (v == 'password') _resetPassword(m);
                  if (v == 'delete') _delete(m);
                  if (v == 'toggle') {
                    AdminService.instance
                        .setMailboxActive(m.username, !m.active)
                        .then((_) => _refresh());
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'password',
                    child: Text('Reset password'),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(m.active ? 'Disable' : 'Enable'),
                  ),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
