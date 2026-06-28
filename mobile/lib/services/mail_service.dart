import 'dart:io';
import '../models/folder.dart';
import '../models/message.dart';
import 'api_client.dart';
import 'cache_service.dart';

class MailService {
  MailService._();
  static final MailService instance = MailService._();

  Future<List<MailFolder>> listFolders() async {
    try {
      final res =
          await ApiClient.instance.get('/mail/folders') as Map<String, dynamic>;
      final list = (res['folders'] as List?) ?? [];
      final folders = list
          .map((e) => MailFolder.fromJson(e as Map<String, dynamic>))
          .toList();
      await CacheService.instance.cacheFolders(folders);
      return folders;
    } catch (_) {
      final cached = await CacheService.instance.getCachedFolders();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<({List<MessageSummary> messages, int total})> listMessages({
    String folder = 'INBOX',
    int page = 1,
    int pageSize = 25,
    String? search,
  }) async {
    final searchQuery = (search != null && search.isNotEmpty) ? search : null;
    try {
      final res =
          await ApiClient.instance.get(
                '/mail/messages',
                query: {
                  'folder': folder,
                  'page': page,
                  'pageSize': pageSize,
                  if (searchQuery != null) 'search': searchQuery,
                },
              )
              as Map<String, dynamic>;
      final list = (res['messages'] as List?) ?? [];
      final messages = list
          .map((e) => MessageSummary.fromJson(e as Map<String, dynamic>))
          .toList();
      if (searchQuery == null) {
        await CacheService.instance.cacheMessages(
          folder,
          messages,
          replaceFolder: page == 1,
        );
      }
      return (messages: messages, total: (res['total'] as num?)?.toInt() ?? 0);
    } catch (_) {
      if (searchQuery != null) rethrow;
      final cached = await CacheService.instance.getCachedMessages(folder);
      if (cached.isNotEmpty) return (messages: cached, total: cached.length);
      rethrow;
    }
  }

  Future<({List<MessageSummary> messages, int total})> globalSearch(
    String query,
  ) async {
    final res =
        await ApiClient.instance.get('/mail/search', query: {'q': query})
            as Map<String, dynamic>;
    final list = (res['messages'] as List?) ?? [];
    final messages = list
        .map((e) => MessageSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    return (messages: messages, total: (res['total'] as num?)?.toInt() ?? 0);
  }

  Future<List<ContactSuggestion>> listContacts({String? query}) async {
    try {
      final res =
          await ApiClient.instance.get(
                '/mail/contacts',
                query: {
                  if (query != null && query.trim().isNotEmpty)
                    'q': query.trim(),
                },
              )
              as Map<String, dynamic>;
      final contacts = ((res['contacts'] as List?) ?? [])
          .map((e) => ContactSuggestion.fromJson(e as Map<String, dynamic>))
          .toList();
      await CacheService.instance.cacheContacts(
        contacts
            .map(
              (contact) => {
                'email': contact.email,
                'displayName': contact.displayName,
              },
            )
            .toList(),
      );
      return contacts;
    } catch (_) {
      final cached = await CacheService.instance.getCachedContacts();
      final contacts = cached
          .where((contact) => contact['email']?.isNotEmpty == true)
          .map(
            (contact) => ContactSuggestion(
              email: contact['email']!,
              displayName: contact['displayName'],
            ),
          )
          .toList();
      final needle = query?.trim().toLowerCase() ?? '';
      if (needle.isEmpty) return contacts;
      return contacts
          .where(
            (contact) =>
                contact.email.toLowerCase().contains(needle) ||
                (contact.displayName ?? '').toLowerCase().contains(needle),
          )
          .toList();
    }
  }

  Future<MessageDetail> getMessage(int uid, {String folder = 'INBOX'}) async {
    try {
      final res =
          await ApiClient.instance.get(
                '/mail/messages/$uid',
                query: {'folder': folder},
              )
              as Map<String, dynamic>;
      final detail = MessageDetail.fromJson(
        res['message'] as Map<String, dynamic>,
      );
      await CacheService.instance.cacheMessageBody(uid, folder, detail);
      return detail;
    } catch (_) {
      final cached = await CacheService.instance.getCachedMessageBody(
        uid,
        folder,
      );
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<void> setFlags(
    int uid,
    String folder, {
    List<String>? add,
    List<String>? remove,
  }) async {
    await ApiClient.instance.post(
      '/mail/messages/$uid/flags',
      query: {'folder': folder},
      body: {if (add != null) 'add': add, if (remove != null) 'remove': remove},
    );
  }

  Future<void> deleteMessage(int uid, {String folder = 'INBOX'}) async {
    await ApiClient.instance.delete(
      '/mail/messages/$uid',
      query: {'folder': folder},
    );
  }

  Future<void> moveMessage(int uid, String folder, String destFolder) async {
    await ApiClient.instance.post(
      '/mail/messages/$uid/move',
      query: {'folder': folder},
      body: {'destFolder': destFolder},
    );
  }

  Future<void> copyMessage(int uid, String folder, String destFolder) async {
    await ApiClient.instance.post(
      '/mail/messages/$uid/copy',
      query: {'folder': folder},
      body: {'destFolder': destFolder},
    );
  }

  Future<void> markRead(int uid, String folder, {bool read = true}) async {
    if (read) {
      await setFlags(uid, folder, add: ['\\Seen']);
    } else {
      await setFlags(uid, folder, remove: ['\\Seen']);
    }
    await CacheService.instance.setMessageSeen(uid, folder, seen: read);
  }

  Future<void> toggleFlag(
    int uid,
    String folder, {
    required bool flagged,
  }) async {
    if (flagged) {
      await setFlags(uid, folder, add: ['\\Flagged']);
    } else {
      await setFlags(uid, folder, remove: ['\\Flagged']);
    }
  }

  Future<void> markAllRead(String folder) async {
    await ApiClient.instance.post(
      '/mail/mark-all-read',
      query: {'folder': folder},
    );
  }

  Future<void> bulkAction({
    required String folder,
    required List<int> uids,
    required String action,
    String? destFolder,
  }) async {
    await ApiClient.instance.post(
      '/mail/bulk',
      query: {'folder': folder},
      body: {
        'uids': uids,
        'action': action,
        if (destFolder != null) 'destFolder': destFolder,
      },
    );
  }

  Future<void> saveDraft({
    List<String>? to,
    List<String>? cc,
    List<String>? bcc,
    required String subject,
    required String text,
  }) async {
    await ApiClient.instance.post(
      '/mail/drafts',
      body: {
        if (to != null) 'to': to,
        if (cc != null) 'cc': cc,
        if (bcc != null) 'bcc': bcc,
        'subject': subject,
        'text': text,
      },
    );
  }

  Future<SendResult> sendMessage({
    required List<String> to,
    List<String>? cc,
    List<String>? bcc,
    required String subject,
    required String text,
    String? html,
    String? replyTo,
    String? inReplyTo,
    List<AttachmentInput>? attachments,
  }) async {
    final res =
        await ApiClient.instance.post(
              '/mail/send',
              body: {
                'to': to,
                if (cc != null) 'cc': cc,
                if (bcc != null) 'bcc': bcc,
                'subject': subject,
                'text': text,
                if (html != null) 'html': html,
                if (replyTo != null) 'replyTo': replyTo,
                if (inReplyTo != null) 'inReplyTo': inReplyTo,
                if (attachments != null && attachments.isNotEmpty)
                  'attachments': attachments
                      .map(
                        (a) => {
                          'filename': a.filename,
                          'contentType': a.contentType,
                          'content': a.base64Content,
                        },
                      )
                      .toList(),
              },
            )
            as Map<String, dynamic>;
    return SendResult.fromJson(res);
  }

  Future<List<int>> downloadAttachment(
    int uid,
    String folder,
    String partId,
  ) async {
    final res = await ApiClient.instance.getRawBytes(
      '/mail/messages/$uid/attachment',
      query: {'folder': folder, 'part': partId},
    );
    return res;
  }
}

class ContactSuggestion {
  final String email;
  final String? displayName;

  ContactSuggestion({required this.email, this.displayName});

  factory ContactSuggestion.fromJson(Map<String, dynamic> json) {
    return ContactSuggestion(
      email: json['email'] as String,
      displayName: json['displayName'] as String?,
    );
  }

  String get label =>
      displayName?.isNotEmpty == true ? '$displayName <$email>' : email;
}

class SendResult {
  final String? messageId;
  final List<String> accepted;
  final List<String> rejected;
  final String? response;
  final bool sentFolderSaved;
  final String? sentFolder;

  SendResult({
    required this.messageId,
    required this.accepted,
    required this.rejected,
    required this.response,
    required this.sentFolderSaved,
    required this.sentFolder,
  });

  factory SendResult.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        ((json[key] as List?) ?? []).map((value) => value.toString()).toList();
    return SendResult(
      messageId: json['messageId'] as String?,
      accepted: list('accepted'),
      rejected: list('rejected'),
      response: json['response'] as String?,
      sentFolderSaved: json['sentFolderSaved'] == true,
      sentFolder: json['sentFolder'] as String?,
    );
  }
}

class AttachmentInput {
  final String filename;
  final String contentType;
  final String base64Content;

  AttachmentInput({
    required this.filename,
    required this.contentType,
    required this.base64Content,
  });

  factory AttachmentInput.fromFile(File file, String base64Content) {
    final ext = file.path.split('.').last.toLowerCase();
    final mime = _mimeForExt(ext);
    return AttachmentInput(
      filename: file.path.split(Platform.pathSeparator).last,
      contentType: mime,
      base64Content: base64Content,
    );
  }
}

String _mimeForExt(String ext) {
  const map = {
    'pdf': 'application/pdf',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'txt': 'text/plain',
    'doc': 'application/msword',
    'docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'zip': 'application/zip',
  };
  return map[ext] ?? 'application/octet-stream';
}
