import 'package:shared_preferences/shared_preferences.dart';
import '../models/message.dart';
import 'auth_service.dart';
import 'mail_service.dart';
import 'notification_service.dart';

class MailNotificationService {
  MailNotificationService._();
  static final MailNotificationService instance = MailNotificationService._();

  bool _checking = false;

  Future<void> checkInbox() async {
    if (_checking || !AuthService.instance.isAuthenticated) return;
    _checking = true;
    try {
      final result = await MailService.instance.listMessages(
        folder: 'INBOX',
        page: 1,
        pageSize: 10,
      );
      if (result.messages.isEmpty) return;
      final latest = _latestMessage(result.messages);
      final prefs = await SharedPreferences.getInstance();
      final userKey = AuthService.instance.user?.email ?? 'default';
      final key = 'last_notified_uid_$userKey';
      final previousUid = prefs.getInt(key);
      await prefs.setInt(key, latest.uid);
      if (previousUid == null || latest.uid <= previousUid) return;

      final newMessages = result.messages
          .where((message) => message.uid > previousUid)
          .length;
      final title = newMessages == 1 ? 'New email' : '$newMessages new emails';
      final subject = latest.subject?.trim().isNotEmpty == true
          ? latest.subject!.trim()
          : '(No subject)';
      final sender = latest.from?.trim().isNotEmpty == true
          ? latest.from!.trim()
          : 'Merishaw Mail';
      await NotificationService.instance.showNewMail(
        title: title,
        body: '$sender\n$subject',
        payload: 'INBOX:${latest.uid}',
      );
    } catch (_) {
    } finally {
      _checking = false;
    }
  }

  MessageSummary _latestMessage(List<MessageSummary> messages) {
    return messages.reduce((a, b) => a.uid >= b.uid ? a : b);
  }
}
