import 'dart:convert';
import '../services/cache_service.dart';
import '../services/mail_service.dart';

/// Manages the offline outbox. Messages are queued when send fails due to
/// network errors and retried automatically when connectivity returns.
class OutboxService {
  OutboxService._();
  static final OutboxService instance = OutboxService._();

  Future<int> enqueue({
    required List<String> to,
    List<String>? cc,
    List<String>? bcc,
    required String subject,
    required String text,
    List<AttachmentInput>? attachments,
  }) async {
    return CacheService.instance.enqueueOutbox({
      'to': to,
      'cc': cc ?? [],
      'bcc': bcc ?? [],
      'subject': subject,
      'text': text,
      'attachments':
          attachments
              ?.map(
                (a) => {
                  'filename': a.filename,
                  'contentType': a.contentType,
                  'content': a.base64Content,
                },
              )
              .toList() ??
          [],
    });
  }

  Future<int> get pendingCount async {
    final items = await CacheService.instance.getOutbox();
    return items.length;
  }

  Future<void> flush() async {
    final items = await CacheService.instance.getOutbox();
    for (final item in items) {
      await retryEntry(item);
    }
  }

  Future<void> retryEntry(Map<String, dynamic> item) async {
    final id = (item['id'] as num).toInt();
    try {
      final to = (jsonDecode(item['to_addrs'] as String) as List)
          .cast<String>();
      final cc = (jsonDecode(item['cc'] as String) as List).cast<String>();
      final bcc = (jsonDecode(item['bcc'] as String) as List).cast<String>();
      final subject = item['subject'] as String? ?? '';
      final text = item['body'] as String? ?? '';
      final attachmentRows =
          (jsonDecode((item['attachments'] as String?) ?? '[]') as List)
              .whereType<Map>()
              .map(
                (a) => AttachmentInput(
                  filename: a['filename']?.toString() ?? 'attachment',
                  contentType:
                      a['contentType']?.toString() ??
                      'application/octet-stream',
                  base64Content: a['content']?.toString() ?? '',
                ),
              )
              .where((a) => a.base64Content.isNotEmpty)
              .toList();
      await MailService.instance.sendMessage(
        to: to,
        cc: cc,
        bcc: bcc,
        subject: subject,
        text: text,
        attachments: attachmentRows,
      );
      await CacheService.instance.removeOutboxEntry(id);
    } catch (e) {
      await CacheService.instance.markOutboxError(id, e.toString());
      rethrow;
    }
  }

  Future<void> remove(int id) => CacheService.instance.removeOutboxEntry(id);
}
