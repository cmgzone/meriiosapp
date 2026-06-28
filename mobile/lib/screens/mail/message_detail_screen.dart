import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../config/app_colors.dart';
import '../../config/brand_colors.dart';
import '../../config/spacing.dart';
import '../../models/message.dart';
import '../../services/auth_service.dart';
import '../../services/cache_service.dart';
import '../../services/mail_service.dart';
import '../../ui/attachment_list.dart';
import '../../ui/empty_state.dart';
import '../../ui/html_email_view.dart';
import '../../ui/sender_avatar.dart';
import '../../models/folder.dart' as folder_model;
import '../../utils/format_utils.dart';

class MessageDetailScreen extends StatefulWidget {
  final int uid;
  final String folder;
  const MessageDetailScreen({
    super.key,
    required this.uid,
    required this.folder,
  });

  @override
  State<MessageDetailScreen> createState() => _MessageDetailScreenState();
}

class _MessageDetailScreenState extends State<MessageDetailScreen> {
  late Future<MessageDetail> _future;
  bool _deleting = false;
  bool _markedRead = false;

  @override
  void initState() {
    super.initState();
    _future = _loadAndMark();
  }

  Future<MessageDetail> _loadAndMark() async {
    try {
      final detail = await MailService.instance.getMessage(
        widget.uid,
        folder: widget.folder,
      );
      if (!detail.isSeen) {
        _markedRead = true;
        final readDetail = detail.copyWith(flags: _withSeenFlag(detail.flags));
        unawaited(
          MailService.instance
              .markRead(widget.uid, widget.folder)
              .catchError((_) {}),
        );
        unawaited(
          CacheService.instance
              .cacheMessageBody(widget.uid, widget.folder, readDetail)
              .catchError((_) {}),
        );
        return readDetail;
      }
      CacheService.instance
          .cacheMessageBody(widget.uid, widget.folder, detail)
          .catchError((_) {});
      return detail;
    } catch (e) {
      // Try cached body on network failure.
      final cached = await CacheService.instance.getCachedMessageBody(
        widget.uid,
        widget.folder,
      );
      if (cached != null) return cached;
      rethrow;
    }
  }

  List<String> _withSeenFlag(List<String> flags) {
    final next = List<String>.from(flags)
      ..removeWhere((flag) => flag == '\\Seen' || flag == 'Seen');
    next.add('\\Seen');
    return next;
  }

  Map<String, dynamic> _result({bool deleted = false, bool moved = false}) {
    return {
      'uid': widget.uid,
      'read': _markedRead,
      'deleted': deleted,
      'moved': moved,
    };
  }

  Future<void> _toggleFlag(MessageDetail detail) async {
    final flagged = !detail.flags.any((f) => f == '\\Flagged');
    await MailService.instance.toggleFlag(
      widget.uid,
      widget.folder,
      flagged: flagged,
    );
    setState(() {
      _future = MailService.instance.getMessage(
        widget.uid,
        folder: widget.folder,
      );
    });
  }

  Future<void> _delete() async {
    setState(() => _deleting = true);
    try {
      await MailService.instance.deleteMessage(
        widget.uid,
        folder: widget.folder,
      );
      if (mounted) context.pop(_result(deleted: true));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _moveToFolder() async {
    final folders = await MailService.instance.listFolders();
    if (!mounted) return;
    final dest = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Move to'),
        children: folders
            .where((f) => f.path != widget.folder)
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
      await MailService.instance.moveMessage(widget.uid, widget.folder, dest);
      if (mounted) context.pop(_result(moved: true));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  IconData _folderIcon(folder_model.MailFolder f) {
    if (f.isInbox) return Icons.inbox;
    if (f.isSent) return Icons.send_outlined;
    if (f.isDrafts) return Icons.drafts_outlined;
    if (f.isTrash) return Icons.delete_outline;
    if (f.isJunk) return Icons.report_outlined;
    return Icons.folder_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.user;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(_result()),
        ),
        actions: [
          FutureBuilder<MessageDetail>(
            future: _future,
            builder: (context, snap) {
              final flagged =
                  snap.data?.flags.any((f) => f == '\\Flagged') ?? false;
              return IconButton(
                icon: Icon(
                  flagged ? Icons.star_rounded : Icons.star_border_rounded,
                ),
                color: flagged ? BrandColors.accent : null,
                onPressed: snap.hasData ? () => _toggleFlag(snap.data!) : null,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.drive_file_move_outline),
            tooltip: 'Move',
            onPressed: _moveToFolder,
          ),
          IconButton(
            icon: _deleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
            onPressed: _deleting ? null : _delete,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: FutureBuilder<MessageDetail>(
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
              title: 'Could not load message',
              message: snap.error.toString().replaceFirst('Exception: ', ''),
            );
          }
          final m = snap.data!;
          return _DetailBody(
            message: m,
            currentUser: user?.email,
            folder: widget.folder,
            uid: widget.uid,
          );
        },
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  final MessageDetail message;
  final String? currentUser;
  final String folder;
  final int uid;
  const _DetailBody({
    required this.message,
    required this.currentUser,
    required this.folder,
    required this.uid,
  });

  @override
  Widget build(BuildContext context) {
    final senderName = FormatUtils.senderName(message.from);
    final senderAddr = FormatUtils.senderAddress(message.from);
    final toLine = message.to ?? currentUser ?? '';

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.sm,
          ),
          child: Text(
            message.subject?.isNotEmpty == true
                ? message.subject!
                : '(no subject)',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: context.appText,
              height: 1.3,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(
            horizontal: Spacing.lg,
            vertical: Spacing.sm,
          ),
          padding: const EdgeInsets.all(Spacing.lg),
          decoration: BoxDecoration(
            color: context.appSurfaceAlt.withValues(
              alpha: context.isDarkMode ? 1 : 0.6,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.appLine),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SenderAvatar(name: message.from, radius: 22),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            senderName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.appText,
                            ),
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        Flexible(
                          child: Text(
                            message.internalDate == null
                                ? ''
                                : timeago.format(
                                    message.internalDate!,
                                    allowFromNow: true,
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.appMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (senderAddr.isNotEmpty && senderAddr != senderName)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          senderAddr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.appPrimaryText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    if (toLine.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Text(
                              'to ',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: context.appMuted,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                toLine,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.appMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, indent: Spacing.lg, endIndent: Spacing.lg),
        Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: _MessageBody(message: message),
        ),
        if (message.attachments.where((a) => !a.inline).isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Spacing.lg,
              0,
              Spacing.lg,
              Spacing.lg,
            ),
            child: AttachmentList(
              messageUid: uid,
              folder: folder,
              attachments: message.attachments,
            ),
          ),
        const SizedBox(height: Spacing.md),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.sm,
            Spacing.lg,
            Spacing.xxxl,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _reply(context),
                  icon: const Icon(Icons.reply, size: 18),
                  label: const Text('Reply'),
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _replyAll(context),
                  icon: const Icon(Icons.reply_all, size: 18),
                  label: const Text('Reply all'),
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _forward(context),
                  icon: const Icon(Icons.forward, size: 18),
                  label: const Text('Forward'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _reply(BuildContext context) {
    context.push(
      '/mail/compose',
      extra: {
        'to': FormatUtils.senderAddress(message.from),
        'subject':
            (message.subject != null && !message.subject!.startsWith('Re:'))
            ? 'Re: ${message.subject}'
            : message.subject ?? '',
        'quote': message.text ?? '',
        'inReplyTo': message.messageId,
      },
    );
  }

  void _replyAll(BuildContext context) {
    // Reply to sender + all original recipients.
    final recipients = <String>{};
    final senderAddr = FormatUtils.senderAddress(message.from);
    if (senderAddr.isNotEmpty) recipients.add(senderAddr);
    if (message.to != null && message.to!.isNotEmpty) {
      recipients.addAll(
        message.to!.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
      );
    }
    if (currentUser != null) recipients.remove(currentUser);
    context.push(
      '/mail/compose',
      extra: {
        'to': recipients.join(', '),
        'subject':
            (message.subject != null && !message.subject!.startsWith('Re:'))
            ? 'Re: ${message.subject}'
            : message.subject ?? '',
        'quote': message.text ?? '',
        'inReplyTo': message.messageId,
      },
    );
  }

  void _forward(BuildContext context) {
    context.push(
      '/mail/compose',
      extra: {
        'to': '',
        'subject':
            (message.subject != null && !message.subject!.startsWith('Fwd:'))
            ? 'Fwd: ${message.subject}'
            : message.subject ?? '',
        'quote': message.text ?? '',
      },
    );
  }
}

class _MessageBody extends StatelessWidget {
  final MessageDetail message;
  const _MessageBody({required this.message});

  @override
  Widget build(BuildContext context) {
    final text = message.text;
    final html = message.html;
    if (html != null && html.isNotEmpty) {
      return HtmlEmailView(html: sanitizeHtml(html));
    }
    if (text != null && text.trim().isNotEmpty) {
      return SelectableText(
        text,
        style: TextStyle(fontSize: 15, height: 1.6, color: context.appTextSoft),
      );
    }
    return Text(
      'This message has no readable body.',
      style: TextStyle(
        fontSize: 14,
        color: context.appMuted,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}
