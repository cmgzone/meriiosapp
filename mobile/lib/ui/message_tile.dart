import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../config/app_colors.dart';
import '../config/brand_colors.dart';
import '../config/spacing.dart';
import '../models/message.dart';
import '../utils/format_utils.dart';
import 'sender_avatar.dart';

/// Custom message row that lays out cleanly on narrow screens without
/// overflow. Layout: [avatar] [sender + subject + preview] [meta column].
class MessageTile extends StatelessWidget {
  final MessageSummary message;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const MessageTile({
    super.key,
    required this.message,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final unread = FormatUtils.isUnread(message);
    final sender = FormatUtils.senderName(message.from);
    final address = FormatUtils.senderAddress(message.from);

    return Semantics(
      label: unread ? 'Unread message' : 'Read message',
      child: Material(
        color: unread ? context.appUnreadSurface : context.appSurface,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: unread ? BrandColors.unread : Colors.transparent,
                  width: 4,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.md,
                Spacing.md,
                Spacing.lg,
                Spacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Icon(
                        unread
                            ? Icons.mark_email_unread_rounded
                            : Icons.drafts_outlined,
                        size: 18,
                        color: unread
                            ? context.appUnreadText
                            : context.appMutedLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Container(
                    decoration: unread
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: BrandColors.gold,
                              width: 2,
                            ),
                          )
                        : null,
                    child: SenderAvatar(name: message.from, radius: 20),
                  ),
                  const SizedBox(width: Spacing.md),
                  // The middle column must flex and ellipsize, never overflow.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                sender,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: unread
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: unread
                                      ? context.appText
                                      : context.appTextSoft,
                                ),
                              ),
                            ),
                            const SizedBox(width: Spacing.sm),
                            if (message.hasAttachments)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Icon(
                                  Icons.attach_file,
                                  size: 14,
                                  color: unread
                                      ? context.appUnreadText
                                      : context.appMutedLight,
                                ),
                              ),
                            if (message.isFlagged)
                              Icon(
                                Icons.star,
                                size: 14,
                                color: BrandColors.accentDark,
                              ),
                          ],
                        ),
                        if ((message.subject ?? '').isNotEmpty ||
                            (message.snippet ?? '').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              message.subject?.isNotEmpty == true
                                  ? message.subject!
                                  : '(no subject)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: unread
                                    ? context.appPrimaryText
                                    : context.appMuted,
                              ),
                            ),
                          ),
                        if ((message.snippet ?? '').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              message.snippet!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: unread
                                    ? context.appTextSoft
                                    : context.appMuted,
                                height: 1.3,
                              ),
                            ),
                          ),
                        // Subtle address line for context when a display name was shown.
                        if (sender != address && address.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: unread
                                    ? context.appUnreadText
                                    : context.appMutedLight,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  // Trailing meta column is fixed-width to avoid overflow.
                  _MetaColumn(message: message),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaColumn extends StatelessWidget {
  final MessageSummary message;
  const _MetaColumn({required this.message});

  String _timeLabel(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      // Today - show clock time.
      final h = date.hour.toString().padLeft(2, '0');
      final m = date.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }
    return timeago.format(date, allowFromNow: true);
  }

  @override
  Widget build(BuildContext context) {
    final unread = FormatUtils.isUnread(message);
    return SizedBox(
      width: 52,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _timeLabel(message.internalDate),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
              color: unread ? context.appUnreadText : context.appMuted,
            ),
          ),
          const SizedBox(height: 6),
          if (unread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: BrandColors.maroon,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Unread',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            )
          else
            Icon(Icons.drafts_outlined, size: 16, color: context.appMutedLight),
        ],
      ),
    );
  }
}
