import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/brand_colors.dart';
import '../../config/spacing.dart';
import '../../models/folder.dart';
import '../../models/message.dart';
import '../../services/auth_service.dart';
import '../../services/cache_service.dart';
import '../../services/mail_service.dart';
import '../../services/outbox_service.dart';
import '../../ui/brand_mark.dart';
import '../../ui/empty_state.dart';
import '../../ui/message_tile.dart';
import '../../ui/sender_avatar.dart';

enum SortOption { dateDesc, dateAsc, senderAsc, unreadFirst }

class MessageListScreen extends StatefulWidget {
  final String folder;
  const MessageListScreen({super.key, this.folder = 'INBOX'});

  @override
  State<MessageListScreen> createState() => _MessageListScreenState();
}

class _MessageListScreenState extends State<MessageListScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late Future<List<MailFolder>> _foldersFuture;
  String _folder = 'INBOX';
  final _search = TextEditingController();
  String _searchTerm = '';
  final _scrollController = ScrollController();
  final List<MessageSummary> _items = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loadingMore = false;
  bool _initialLoading = true;
  bool _refreshing = false;
  String? _error;

  // Bulk selection state
  final Set<int> _selectedUids = {};
  bool _selectMode = false;

  // Sort
  SortOption _sort = SortOption.dateDesc;

  @override
  void initState() {
    super.initState();
    _folder = widget.folder;
    _foldersFuture = MailService.instance.listFolders();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant MessageListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.folder != widget.folder) {
      _folder = widget.folder;
      _exitSelectMode();
      _refresh();
    }
  }

  Future<void> _refresh() async {
    _page = 1;
    _hasMore = true;
    _items.clear();
    _searchTerm = _search.text.trim();
    if (mounted) setState(() => _refreshing = true);
    try {
      final res = await MailService.instance.listMessages(
        folder: _folder,
        page: 1,
        search: _searchTerm.isEmpty ? null : _searchTerm,
      );
      _items.addAll(res.messages);
      _hasMore = res.messages.length >= 25;
      _error = null;
      // Cache for offline access.
      CacheService.instance
          .cacheMessages(_folder, res.messages)
          .catchError((_) {});
      unawaited(_cacheRecentBodies(res.messages));
    } catch (e) {
      _error = e.toString();
      // Fall back to cached messages if available.
      final cached = await CacheService.instance.getCachedMessages(_folder);
      if (cached.isNotEmpty) {
        _items.addAll(cached);
        _error = null;
      }
    } finally {
      _initialLoading = false;
      _refreshing = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      _page += 1;
      final res = await MailService.instance.listMessages(
        folder: _folder,
        page: _page,
        search: _searchTerm.isEmpty ? null : _searchTerm,
      );
      _items.addAll(res.messages);
      _hasMore = res.messages.length >= 25;
      unawaited(_cacheRecentBodies(res.messages));
    } catch (_) {
      _page -= 1;
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _openFolder(String folder) {
    setState(() => _folder = folder);
    context.go('/mail/folder/${Uri.encodeComponent(folder)}');
  }

  void _openOutbox() {
    context.go('/mail/outbox');
  }

  List<MessageSummary> get _sortedItems {
    final items = List<MessageSummary>.from(_items);
    switch (_sort) {
      case SortOption.dateDesc:
        items.sort(
          (a, b) => (b.internalDate ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(
                a.internalDate ?? DateTime.fromMillisecondsSinceEpoch(0),
              ),
        );
        break;
      case SortOption.dateAsc:
        items.sort(
          (a, b) => (a.internalDate ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(
                b.internalDate ?? DateTime.fromMillisecondsSinceEpoch(0),
              ),
        );
        break;
      case SortOption.senderAsc:
        items.sort((a, b) => (a.from ?? '').compareTo(b.from ?? ''));
        break;
      case SortOption.unreadFirst:
        items.sort((a, b) {
          final au = a.isSeen ? 1 : 0;
          final bu = b.isSeen ? 1 : 0;
          if (au != bu) return au - bu;
          return (b.internalDate ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(
                a.internalDate ?? DateTime.fromMillisecondsSinceEpoch(0),
              );
        });
        break;
    }
    return items;
  }

  void _enterSelectMode(int uid) {
    setState(() {
      _selectMode = true;
      _selectedUids.add(uid);
    });
  }

  void _exitSelectMode() {
    setState(() {
      _selectMode = false;
      _selectedUids.clear();
    });
  }

  void _toggleSelect(int uid) {
    setState(() {
      if (_selectedUids.contains(uid)) {
        _selectedUids.remove(uid);
        if (_selectedUids.isEmpty) _selectMode = false;
      } else {
        _selectedUids.add(uid);
      }
    });
  }

  Future<void> _bulkAction(String action, {String? destFolder}) async {
    final uids = _selectedUids.toList();
    try {
      await MailService.instance.bulkAction(
        folder: _folder,
        uids: uids,
        action: action,
        destFolder: destFolder,
      );
      _exitSelectMode();
      _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _markAllRead() async {
    final unreadCount = _items.where((message) => !message.isSeen).length;
    if (unreadCount == 0) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No unread messages')));
      }
      return;
    }

    final previousItems = List<MessageSummary>.from(_items);
    setState(() {
      _items
        ..clear()
        ..addAll(previousItems.map(_asRead));
    });

    try {
      await MailService.instance.markAllRead(_folder);
      await CacheService.instance.cacheMessages(
        _folder,
        _items,
        replaceFolder: true,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Marked $unreadCount messages as read')),
        );
      }
      unawaited(_refresh());
    } catch (e) {
      if (mounted) {
        setState(() {
          _items
            ..clear()
            ..addAll(previousItems);
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  MessageSummary _asRead(MessageSummary message) {
    return message.copyWith(flags: _withSeenFlag(message.flags));
  }

  List<String> _withSeenFlag(List<String> flags) {
    final next = List<String>.from(flags)
      ..removeWhere((flag) => flag == '\\Seen' || flag == 'Seen');
    next.add('\\Seen');
    return next;
  }

  void _markMessageReadLocally(int uid) {
    final index = _items.indexWhere((message) => message.uid == uid);
    if (index == -1 || _items[index].isSeen) return;
    setState(() {
      _items[index] = _asRead(_items[index]);
    });
    unawaited(CacheService.instance.setMessageSeen(uid, _folder, seen: true));
  }

  void _removeMessageLocally(int uid) {
    final index = _items.indexWhere((message) => message.uid == uid);
    if (index == -1) return;
    setState(() {
      _items.removeAt(index);
    });
    unawaited(
      CacheService.instance.cacheMessages(_folder, _items, replaceFolder: true),
    );
  }

  void _applyMessageResult(int uid, Map<String, dynamic>? result) {
    if (result == null) return;
    if (result['deleted'] == true || result['moved'] == true) {
      _removeMessageLocally(uid);
      return;
    }
    if (result['read'] == true) {
      _markMessageReadLocally(uid);
    }
  }

  Future<void> _quickStar(int uid, bool currentlyFlagged) async {
    await MailService.instance.toggleFlag(
      uid,
      _folder,
      flagged: !currentlyFlagged,
    );
    _refresh();
  }

  Future<void> _quickDelete(int uid) async {
    try {
      await MailService.instance.deleteMessage(uid, folder: _folder);
      _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _quickMove(int uid) async {
    final folders = await MailService.instance.listFolders();
    if (!mounted) return;
    final dest = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Move to'),
        children: folders
            .where((f) => f.path != _folder)
            .map(
              (f) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, f.path),
                child: Row(
                  children: [
                    Icon(_folderIcon(f), size: 20, color: context.appMuted),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      child: Text(
                        f.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (dest == null) return;
    try {
      await MailService.instance.moveMessage(uid, _folder, dest);
      _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _cacheRecentBodies(List<MessageSummary> messages) async {
    if (_searchTerm.isNotEmpty) return;
    for (final message in messages.take(12)) {
      try {
        final cached = await CacheService.instance.getCachedMessageBody(
          message.uid,
          _folder,
        );
        if (cached == null) {
          await MailService.instance.getMessage(message.uid, folder: _folder);
        }
      } catch (_) {}
    }
  }

  IconData _folderIcon(MailFolder f) {
    if (f.isInbox) return Icons.inbox;
    if (f.isSent) return Icons.send_outlined;
    if (f.isDrafts) return Icons.drafts_outlined;
    if (f.isTrash) return Icons.delete_outline;
    if (f.isJunk) return Icons.report_outlined;
    return Icons.folder_outlined;
  }

  @override
  void dispose() {
    _search.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.user;
    return Scaffold(
      key: _scaffoldKey,
      appBar: _selectMode ? _buildSelectionAppBar() : _buildAppBar(user),
      drawer: _selectMode
          ? null
          : _FolderDrawer(
              future: _foldersFuture,
              current: _folder,
              email: user?.email,
              displayName: user?.display,
              onSelect: _openFolder,
              onOutbox: _openOutbox,
            ),
      floatingActionButton: _selectMode
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                await context.push('/mail/compose');
                _refresh();
              },
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: const Text('Compose'),
            ),
      body: Column(
        children: [
          if (!_selectMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.lg,
                Spacing.sm,
                Spacing.lg,
                Spacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 14.5),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Search mail',
                        hintStyle: const TextStyle(fontSize: 14.5),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _search.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _search.clear();
                                  _refresh();
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _refresh(),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  PopupMenuButton<SortOption>(
                    icon: Icon(Icons.sort, color: context.appMuted),
                    onSelected: (s) => setState(() => _sort = s),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: SortOption.dateDesc,
                        child: Text('Newest first'),
                      ),
                      PopupMenuItem(
                        value: SortOption.dateAsc,
                        child: Text('Oldest first'),
                      ),
                      PopupMenuItem(
                        value: SortOption.senderAsc,
                        child: Text('Sender A–Z'),
                      ),
                      PopupMenuItem(
                        value: SortOption.unreadFirst,
                        child: Text('Unread first'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  AppBar _buildAppBar(dynamic user) {
    return AppBar(
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu),
        tooltip: 'Folders',
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _folderDisplayName(_folder),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          if (user != null)
            Text(
              user.email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: context.appMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search),
          tooltip: 'Search all mail',
          onPressed: () => context.go('/mail/search'),
        ),
        IconButton(
          icon: const Icon(Icons.done_all),
          tooltip: 'Mark all read',
          onPressed: _markAllRead,
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: _refreshing ? null : _refresh,
        ),
        IconButton(
          icon: const Icon(Icons.logout),
          tooltip: 'Log out',
          onPressed: () => AuthService.instance.logout(),
        ),
      ],
    );
  }

  AppBar _buildSelectionAppBar() {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: _exitSelectMode,
      ),
      title: Text('${_selectedUids.length} selected'),
      actions: [
        IconButton(
          icon: const Icon(Icons.done_all),
          tooltip: 'Mark read',
          onPressed: () => _bulkAction('read'),
        ),
        IconButton(
          icon: const Icon(Icons.mark_email_unread_outlined),
          tooltip: 'Mark unread',
          onPressed: () => _bulkAction('unread'),
        ),
        IconButton(
          icon: const Icon(Icons.drive_file_move_outline),
          tooltip: 'Move',
          onPressed: () async {
            final folders = await MailService.instance.listFolders();
            if (!mounted) return;
            final dest = await showDialog<String>(
              context: context,
              builder: (context) => SimpleDialog(
                title: const Text('Move to'),
                children: folders
                    .where((f) => f.path != _folder)
                    .map(
                      (f) => SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, f.path),
                        child: Text(f.name),
                      ),
                    )
                    .toList(),
              ),
            );
            if (dest != null) _bulkAction('move', destFolder: dest);
          },
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Delete',
          onPressed: () => _bulkAction('delete'),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_initialLoading) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: context.appPrimary,
        ),
      );
    }
    if (_items.isEmpty && _error != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load messages',
        message: _error!.replaceFirst('Exception: ', ''),
        actionLabel: 'Retry',
        onAction: _refresh,
      );
    }
    if (_items.isEmpty) {
      return EmptyState(
        icon: Icons.inbox_outlined,
        title: _searchTerm.isEmpty ? 'Inbox is empty' : 'No matches',
        message: _searchTerm.isEmpty
            ? 'New messages will appear here. Pull down to refresh.'
            : 'Try a different search term.',
        actionLabel: _searchTerm.isEmpty ? 'Refresh' : 'Clear search',
        onAction: _searchTerm.isEmpty
            ? _refresh
            : () {
                _search.clear();
                _refresh();
              },
      );
    }
    final sorted = _sortedItems;
    return RefreshIndicator(
      color: context.appPrimary,
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scrollController,
        itemCount: sorted.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i == sorted.length) {
            _loadMore();
            return Padding(
              padding: const EdgeInsets.all(Spacing.xl),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.appMutedLight,
                ),
              ),
            );
          }
          final m = sorted[i];
          final selected = _selectedUids.contains(m.uid);
          if (_selectMode) {
            return Column(
              children: [
                InkWell(
                  onTap: () => _toggleSelect(m.uid),
                  child: Container(
                    color: selected
                        ? context.appChip.withValues(alpha: 0.45)
                        : null,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: Spacing.md),
                          child: Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: selected
                                ? context.appPrimary
                                : context.appMutedLight,
                          ),
                        ),
                        Expanded(
                          child: MessageTile(
                            message: m,
                            onTap: () => _toggleSelect(m.uid),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 64),
              ],
            );
          }
          return Column(
            children: [
              Slidable(
                key: ValueKey(m.uid),
                startActionPane: ActionPane(
                  motion: const DrawerMotion(),
                  extentRatio: 0.33,
                  children: [
                    SlidableAction(
                      onPressed: (_) => _quickStar(m.uid, m.isFlagged),
                      backgroundColor: BrandColors.accent,
                      foregroundColor: Colors.white,
                      icon: m.isFlagged ? Icons.star : Icons.star_border,
                      label: m.isFlagged ? 'Unstar' : 'Star',
                    ),
                  ],
                ),
                endActionPane: ActionPane(
                  motion: const DrawerMotion(),
                  extentRatio: 0.66,
                  children: [
                    SlidableAction(
                      onPressed: (_) => _quickMove(m.uid),
                      backgroundColor: const Color(0xFF6366F1),
                      foregroundColor: Colors.white,
                      icon: Icons.drive_file_move_outline,
                      label: 'Move',
                    ),
                    SlidableAction(
                      onPressed: (_) => _quickDelete(m.uid),
                      backgroundColor: BrandColors.error,
                      foregroundColor: Colors.white,
                      icon: Icons.delete_outline,
                      label: 'Delete',
                    ),
                  ],
                ),
                child: MessageTile(
                  message: m,
                  onTap: () async {
                    if (!m.isSeen) _markMessageReadLocally(m.uid);
                    final result = await context.push<Map<String, dynamic>>(
                      '/mail/folder/${Uri.encodeComponent(_folder)}/message/${m.uid}',
                    );
                    if (!mounted) return;
                    _applyMessageResult(m.uid, result);
                  },
                  onLongPress: () => _enterSelectMode(m.uid),
                ),
              ),
              const Divider(height: 1, indent: 64),
            ],
          );
        },
      ),
    );
  }

  String _folderDisplayName(String path) {
    if (path == 'INBOX') return 'Inbox';
    final last = path.split('/').last;
    return last
        .replaceAll('.', ' ')
        .split(' ')
        .map((w) {
          if (w.isEmpty) return w;
          return w[0].toUpperCase() + w.substring(1).toLowerCase();
        })
        .join(' ');
  }
}

class _FolderDrawer extends StatelessWidget {
  final Future<List<MailFolder>> future;
  final String current;
  final String? email;
  final String? displayName;
  final ValueChanged<String> onSelect;
  final VoidCallback onOutbox;
  const _FolderDrawer({
    required this.future,
    required this.current,
    required this.onSelect,
    required this.onOutbox,
    this.email,
    this.displayName,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                Spacing.xl,
                Spacing.xl,
                Spacing.xl,
                Spacing.lg,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: context.appLine, width: 0.8),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(width: 132),
                  const SizedBox(height: Spacing.lg),
                  Row(
                    children: [
                      SenderAvatar(name: displayName ?? email, radius: 22),
                      const SizedBox(width: Spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              displayName ?? 'Account',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: context.appText,
                              ),
                            ),
                            if (email != null)
                              Text(
                                email!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.appMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.lg,
                Spacing.lg,
                Spacing.lg,
                Spacing.xs,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'FOLDERS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.appMutedLight,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            _OutboxDrawerTile(
              onTap: () {
                Navigator.pop(context);
                onOutbox();
              },
            ),
            Expanded(
              child: FutureBuilder<List<MailFolder>>(
                future: future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.appPrimary,
                      ),
                    );
                  }
                  if (snap.hasError) {
                    return Center(
                      child: Text(
                        'Could not load folders',
                        style: TextStyle(color: context.appMuted, fontSize: 13),
                      ),
                    );
                  }
                  final folders = snap.data ?? [];
                  if (folders.isEmpty) {
                    return Center(
                      child: Text(
                        'No folders',
                        style: TextStyle(color: context.appMuted, fontSize: 13),
                      ),
                    );
                  }
                  final ordered = _orderedFolders(folders);
                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: Spacing.lg),
                    itemCount: ordered.length,
                    itemBuilder: (context, i) {
                      final f = ordered[i];
                      final selected = f.path == current;
                      return _FolderTile(
                        folder: f,
                        selected: selected,
                        onTap: () {
                          Navigator.pop(context);
                          onSelect(f.path);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutboxDrawerTile extends StatelessWidget {
  final VoidCallback onTap;
  const _OutboxDrawerTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: OutboxService.instance.pendingCount,
      builder: (context, snap) {
        final count = snap.data ?? 0;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.lg,
                vertical: Spacing.md,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.outbox_outlined,
                    size: 20,
                    color: context.appTextSoft,
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Text(
                      'Outbox',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: context.appTextSoft,
                      ),
                    ),
                  ),
                  if (count > 0)
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: BrandColors.warning.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.appTextSoft,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FolderTile extends StatelessWidget {
  final MailFolder folder;
  final bool selected;
  final VoidCallback onTap;
  const _FolderTile({
    required this.folder,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = _folderIcon(folder);
    final color = selected ? context.appPrimary : context.appTextSoft;
    final label = _folderLabel(folder);
    return Material(
      color: selected
          ? context.appChip.withValues(alpha: context.isDarkMode ? 0.65 : 0.5)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.lg,
            vertical: Spacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: color,
                  ),
                ),
              ),
              if (folder.unseen > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: 20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? context.appPrimary
                        : context.appMutedLight.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    folder.unseen > 99 ? '99+' : '${folder.unseen}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? Theme.of(context).colorScheme.onPrimary
                          : context.appTextSoft,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _folderIcon(MailFolder f) {
    if (f.isInbox) return Icons.inbox;
    if (f.isSent) return Icons.send_outlined;
    if (f.isDrafts) return Icons.drafts_outlined;
    if (f.isTrash) return Icons.delete_outline;
    if (f.isJunk) return Icons.report_outlined;
    return Icons.folder_outlined;
  }

  String _folderLabel(MailFolder f) {
    if (f.isInbox) return 'Inbox';
    if (f.isSent) return 'Sent';
    if (f.isDrafts) return 'Drafts';
    if (f.isTrash) return 'Trash';
    if (f.isJunk) return 'Spam';
    return f.name;
  }
}

List<MailFolder> _orderedFolders(List<MailFolder> folders) {
  final ordered = List<MailFolder>.from(folders);
  ordered.sort((a, b) {
    final rank = _folderRank(a).compareTo(_folderRank(b));
    if (rank != 0) return rank;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return ordered;
}

int _folderRank(MailFolder folder) {
  if (folder.isInbox) return 0;
  if (folder.isSent) return 1;
  if (folder.isJunk) return 2;
  if (folder.isDrafts) return 3;
  if (folder.isTrash) return 4;
  return 10;
}
