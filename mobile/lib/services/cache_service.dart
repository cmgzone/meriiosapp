import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' show join;
import '../models/folder.dart';
import '../models/message.dart';

/// Local SQLite cache for offline access. Stores folders, message
/// summaries, and outbox entries (drafts to send when back online).
class CacheService {
  CacheService._();
  static final CacheService instance = CacheService._();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = await getDatabasesPath();
    return openDatabase(
      join(path, 'merishow_email.db'),
      version: 4,
      onCreate: (db, v) => _createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _upgradeToV2(db);
        if (oldVersion < 3) await _upgradeToV3(db);
        if (oldVersion < 4) await _upgradeToV4(db);
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
          CREATE TABLE folders (
            path TEXT PRIMARY KEY,
            name TEXT,
            specialUse TEXT,
            messages INTEGER,
            unseen INTEGER,
            cachedAt INTEGER
          )
        ''');
    await db.execute('''
          CREATE TABLE messages (
            uid INTEGER,
            folder TEXT,
            seq INTEGER,
            flags TEXT,
            internalDate TEXT,
            from_addr TEXT,
            to_addr TEXT,
            subject TEXT,
            snippet TEXT,
            hasAttachments INTEGER,
            size INTEGER,
            threadId TEXT,
            cachedAt INTEGER,
            PRIMARY KEY (uid, folder)
          )
        ''');
    await db.execute('''
          CREATE TABLE message_bodies (
            uid INTEGER,
            folder TEXT,
            flags TEXT,
            internalDate TEXT,
            subject TEXT,
            html TEXT,
            text TEXT,
            from_addr TEXT,
            to_addr TEXT,
            headers TEXT,
            hasAttachments INTEGER,
            attachments TEXT,
            inReplyTo TEXT,
            messageId TEXT,
            referencesText TEXT,
            threadId TEXT,
            cachedAt INTEGER,
            PRIMARY KEY (uid, folder)
          )
        ''');
    await db.execute('''
          CREATE TABLE outbox (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            to_addrs TEXT,
            cc TEXT,
            bcc TEXT,
            subject TEXT,
            body TEXT,
            attachments TEXT,
            createdAt INTEGER,
            error TEXT
          )
        ''');
    await _createLocalDraftsTable(db);
    await _createContactsTable(db);
  }

  Future<void> _upgradeToV2(Database db) async {
    await _addColumn(db, 'message_bodies', 'flags TEXT');
    await _addColumn(db, 'message_bodies', 'internalDate TEXT');
    await _addColumn(db, 'message_bodies', 'headers TEXT');
    await _addColumn(db, 'message_bodies', 'hasAttachments INTEGER');
    await _addColumn(db, 'message_bodies', 'attachments TEXT');
    await _addColumn(db, 'message_bodies', 'inReplyTo TEXT');
    await _addColumn(db, 'message_bodies', 'messageId TEXT');
    await _addColumn(db, 'message_bodies', 'referencesText TEXT');
    await _addColumn(db, 'message_bodies', 'threadId TEXT');
  }

  Future<void> _upgradeToV3(Database db) => _createLocalDraftsTable(db);

  Future<void> _upgradeToV4(Database db) => _createContactsTable(db);

  Future<void> _createLocalDraftsTable(Database db) async {
    await db.execute('''
          CREATE TABLE IF NOT EXISTS local_drafts (
            draftKey TEXT PRIMARY KEY,
            to_addrs TEXT,
            cc TEXT,
            bcc TEXT,
            subject TEXT,
            body TEXT,
            attachments TEXT,
            inReplyTo TEXT,
            updatedAt INTEGER
          )
        ''');
  }

  Future<void> _createContactsTable(Database db) async {
    await db.execute('''
          CREATE TABLE IF NOT EXISTS contacts (
            email TEXT PRIMARY KEY,
            displayName TEXT,
            cachedAt INTEGER
          )
        ''');
  }

  Future<void> _addColumn(Database db, String table, String definition) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $definition');
    } catch (_) {}
  }

  Future<void> cacheFolders(List<MailFolder> folders) async {
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.transaction((txn) async {
      await txn.delete('folders');
      for (final f in folders) {
        await txn.insert('folders', {
          'path': f.path,
          'name': f.name,
          'specialUse': f.specialUse,
          'messages': f.messages,
          'unseen': f.unseen,
          'cachedAt': now,
        });
      }
    });
  }

  Future<List<MailFolder>> getCachedFolders() async {
    final database = await db;
    final rows = await database.query('folders', orderBy: 'name');
    return rows
        .map(
          (r) => MailFolder(
            path: r['path'] as String,
            name: r['name'] as String,
            specialUse: r['specialUse'] as String?,
            messages: (r['messages'] as num?)?.toInt() ?? 0,
            unseen: (r['unseen'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
  }

  Future<void> cacheMessages(
    String folder,
    List<MessageSummary> messages, {
    bool replaceFolder = false,
  }) async {
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.transaction((txn) async {
      if (replaceFolder) {
        await txn.delete('messages', where: 'folder = ?', whereArgs: [folder]);
      }
      for (final m in messages) {
        await txn.insert('messages', {
          'uid': m.uid,
          'folder': folder,
          'seq': m.seq,
          'flags': jsonEncode(m.flags),
          'internalDate': m.internalDate?.toIso8601String(),
          'from_addr': m.from,
          'to_addr': m.to,
          'subject': m.subject,
          'snippet': m.snippet,
          'hasAttachments': m.hasAttachments ? 1 : 0,
          'size': m.size,
          'threadId': m.threadId,
          'cachedAt': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<MessageSummary>> getCachedMessages(String folder) async {
    final database = await db;
    final rows = await database.query(
      'messages',
      where: 'folder = ?',
      whereArgs: [folder],
      orderBy: 'seq DESC',
    );
    return rows
        .map(
          (r) => MessageSummary(
            uid: (r['uid'] as num).toInt(),
            seq: (r['seq'] as num).toInt(),
            flags: ((jsonDecode(r['flags'] as String) as List?) ?? [])
                .map((e) => e.toString())
                .toList(),
            internalDate: r['internalDate'] != null
                ? DateTime.tryParse(r['internalDate'] as String)
                : null,
            from: r['from_addr'] as String?,
            to: r['to_addr'] as String?,
            subject: r['subject'] as String?,
            snippet: r['snippet'] as String?,
            hasAttachments: (r['hasAttachments'] as num?)?.toInt() == 1,
            size: (r['size'] as num?)?.toInt() ?? 0,
            threadId: r['threadId'] as String?,
            folder: folder,
          ),
        )
        .toList();
  }

  Future<void> setMessageSeen(
    int uid,
    String folder, {
    required bool seen,
  }) async {
    final database = await db;
    await database.transaction((txn) async {
      final summaryRows = await txn.query(
        'messages',
        columns: ['flags'],
        where: 'uid = ? AND folder = ?',
        whereArgs: [uid, folder],
        limit: 1,
      );
      final bodyRows = await txn.query(
        'message_bodies',
        columns: ['flags'],
        where: 'uid = ? AND folder = ?',
        whereArgs: [uid, folder],
        limit: 1,
      );

      final oldFlags = summaryRows.isNotEmpty
          ? _decodeStringList(summaryRows.first['flags'] as String?)
          : bodyRows.isNotEmpty
          ? _decodeStringList(bodyRows.first['flags'] as String?)
          : <String>[];
      final newFlags = _setSeenFlag(oldFlags, seen: seen);

      await txn.update(
        'messages',
        {'flags': jsonEncode(newFlags)},
        where: 'uid = ? AND folder = ?',
        whereArgs: [uid, folder],
      );
      await txn.update(
        'message_bodies',
        {'flags': jsonEncode(newFlags)},
        where: 'uid = ? AND folder = ?',
        whereArgs: [uid, folder],
      );

      final wasUnread = !_hasSeenFlag(oldFlags);
      final nowUnread = !_hasSeenFlag(newFlags);
      if (wasUnread != nowUnread) {
        final delta = nowUnread ? 1 : -1;
        await txn.rawUpdate(
          '''
          UPDATE folders
          SET unseen = CASE
            WHEN unseen + ? < 0 THEN 0
            ELSE unseen + ?
          END
          WHERE path = ?
          ''',
          [delta, delta, folder],
        );
      }
    });
  }

  Future<void> cacheMessageBody(
    int uid,
    String folder,
    MessageDetail detail,
  ) async {
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.insert('message_bodies', {
      'uid': uid,
      'folder': folder,
      'flags': jsonEncode(detail.flags),
      'internalDate': detail.internalDate?.toIso8601String(),
      'subject': detail.subject,
      'html': detail.html,
      'text': detail.text,
      'from_addr': detail.from,
      'to_addr': detail.to,
      'headers': jsonEncode(detail.headers),
      'hasAttachments': detail.hasAttachments ? 1 : 0,
      'attachments': jsonEncode(
        detail.attachments
            .map(
              (a) => {
                'partId': a.partId,
                'filename': a.filename,
                'contentType': a.contentType,
                'size': a.size,
                'cid': a.cid,
                'inline': a.inline,
              },
            )
            .toList(),
      ),
      'inReplyTo': detail.inReplyTo,
      'messageId': detail.messageId,
      'referencesText': detail.references,
      'threadId': detail.threadId,
      'cachedAt': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<MessageDetail?> getCachedMessageBody(int uid, String folder) async {
    final database = await db;
    final rows = await database.query(
      'message_bodies',
      where: 'uid = ? AND folder = ?',
      whereArgs: [uid, folder],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return MessageDetail(
      uid: uid,
      seq: 0,
      flags: _decodeStringList(r['flags'] as String?),
      internalDate: r['internalDate'] != null
          ? DateTime.tryParse(r['internalDate'] as String)
          : null,
      from: r['from_addr'] as String?,
      to: r['to_addr'] as String?,
      subject: r['subject'] as String?,
      html: r['html'] as String?,
      text: r['text'] as String?,
      headers: _decodeStringMap(r['headers'] as String?),
      hasAttachments: (r['hasAttachments'] as num?)?.toInt() == 1,
      attachments: _decodeAttachments(r['attachments'] as String?),
      inReplyTo: r['inReplyTo'] as String?,
      messageId: r['messageId'] as String?,
      references: r['referencesText'] as String?,
      threadId: r['threadId'] as String?,
    );
  }

  List<String> _decodeStringList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded.map((e) => e.toString()).toList() : [];
    } catch (_) {
      return [];
    }
  }

  bool _hasSeenFlag(List<String> flags) {
    return flags.any((flag) => flag == '\\Seen' || flag == 'Seen');
  }

  List<String> _setSeenFlag(List<String> flags, {required bool seen}) {
    final next = flags
        .where((flag) => flag != '\\Seen' && flag != 'Seen')
        .toList();
    if (seen) next.add('\\Seen');
    return next;
  }

  Map<String, String> _decodeStringMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    } catch (_) {
      return {};
    }
  }

  List<AttachmentInfo> _decodeAttachments(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map(
            (a) => AttachmentInfo.fromJson(
              a.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<int> enqueueOutbox(Map<String, dynamic> entry) async {
    final database = await db;
    return database.insert('outbox', {
      'to_addrs': jsonEncode(entry['to'] ?? []),
      'cc': jsonEncode(entry['cc'] ?? []),
      'bcc': jsonEncode(entry['bcc'] ?? []),
      'subject': entry['subject'] ?? '',
      'body': entry['text'] ?? '',
      'attachments': jsonEncode(entry['attachments'] ?? []),
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'error': null,
    });
  }

  Future<List<Map<String, dynamic>>> getOutbox() async {
    final database = await db;
    return database.query('outbox', orderBy: 'createdAt ASC');
  }

  Future<void> removeOutboxEntry(int id) async {
    final database = await db;
    await database.delete('outbox', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markOutboxError(int id, String error) async {
    final database = await db;
    await database.update(
      'outbox',
      {'error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> saveLocalDraft(
    String draftKey,
    Map<String, dynamic> draft,
  ) async {
    final database = await db;
    await database.insert('local_drafts', {
      'draftKey': draftKey,
      'to_addrs': jsonEncode(draft['to'] ?? []),
      'cc': jsonEncode(draft['cc'] ?? []),
      'bcc': jsonEncode(draft['bcc'] ?? []),
      'subject': draft['subject'] ?? '',
      'body': draft['text'] ?? '',
      'attachments': jsonEncode(draft['attachments'] ?? []),
      'inReplyTo': draft['inReplyTo'],
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getLocalDraft(String draftKey) async {
    final database = await db;
    final rows = await database.query(
      'local_drafts',
      where: 'draftKey = ?',
      whereArgs: [draftKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return {
      'to': _decodeStringList(row['to_addrs'] as String?),
      'cc': _decodeStringList(row['cc'] as String?),
      'bcc': _decodeStringList(row['bcc'] as String?),
      'subject': row['subject'] as String? ?? '',
      'text': row['body'] as String? ?? '',
      'attachments': _decodeDynamicList(row['attachments'] as String?),
      'inReplyTo': row['inReplyTo'] as String?,
      'updatedAt': (row['updatedAt'] as num?)?.toInt(),
    };
  }

  Future<void> deleteLocalDraft(String draftKey) async {
    final database = await db;
    await database.delete(
      'local_drafts',
      where: 'draftKey = ?',
      whereArgs: [draftKey],
    );
  }

  Future<void> cacheContacts(List<Map<String, String?>> contacts) async {
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.transaction((txn) async {
      await txn.delete('contacts');
      for (final contact in contacts) {
        final email = contact['email'];
        if (email == null || email.isEmpty) continue;
        await txn.insert('contacts', {
          'email': email,
          'displayName': contact['displayName'],
          'cachedAt': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<Map<String, String?>>> getCachedContacts() async {
    final database = await db;
    final rows = await database.query('contacts', orderBy: 'email ASC');
    return rows
        .map(
          (row) => {
            'email': row['email'] as String?,
            'displayName': row['displayName'] as String?,
          },
        )
        .toList();
  }

  List<dynamic> _decodeDynamicList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded : [];
    } catch (_) {
      return [];
    }
  }

  Future<void> clearAll() async {
    final database = await db;
    await database.delete('messages');
    await database.delete('message_bodies');
  }
}
