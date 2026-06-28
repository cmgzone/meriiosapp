class AttachmentInfo {
  final String partId;
  final String? filename;
  final String contentType;
  final int size;
  final String? cid;
  final bool inline;

  AttachmentInfo({
    required this.partId,
    this.filename,
    required this.contentType,
    required this.size,
    this.cid,
    this.inline = false,
  });

  factory AttachmentInfo.fromJson(Map<String, dynamic> json) {
    return AttachmentInfo(
      partId: (json['partId'] ?? '') as String,
      filename: json['filename'] as String?,
      contentType:
          (json['contentType'] ?? 'application/octet-stream') as String,
      size: (json['size'] as num?)?.toInt() ?? 0,
      cid: json['cid'] as String?,
      inline: (json['inline'] as bool?) ?? false,
    );
  }

  String get displaySize {
    if (size <= 0) return '';
    const kb = 1024;
    const mb = kb * 1024;
    if (size >= mb) return '${(size / mb).toStringAsFixed(1)} MB';
    if (size >= kb) return '${(size / kb).round()} KB';
    return '$size B';
  }
}

class MessageSummary {
  final int uid;
  final int seq;
  final List<String> flags;
  final DateTime? internalDate;
  final String? from;
  final String? to;
  final String? subject;
  final String? snippet;
  final bool hasAttachments;
  final int size;
  final String? threadId;
  final String? folder;

  MessageSummary({
    required this.uid,
    required this.seq,
    required this.flags,
    this.internalDate,
    this.from,
    this.to,
    this.subject,
    this.snippet,
    this.hasAttachments = false,
    this.size = 0,
    this.threadId,
    this.folder,
  });

  factory MessageSummary.fromJson(Map<String, dynamic> json) {
    return MessageSummary(
      uid: (json['uid'] as num).toInt(),
      seq: (json['seq'] as num).toInt(),
      flags: ((json['flags'] as List?) ?? []).map((e) => e.toString()).toList(),
      internalDate: json['internalDate'] == null
          ? null
          : DateTime.tryParse(json['internalDate'] as String),
      from: json['from'] as String?,
      to: json['to'] as String?,
      subject: json['subject'] as String?,
      snippet: json['snippet'] as String?,
      hasAttachments: (json['hasAttachments'] as bool?) ?? false,
      size: (json['size'] as num?)?.toInt() ?? 0,
      threadId: json['threadId'] as String?,
      folder: json['folder'] as String?,
    );
  }

  MessageSummary copyWith({
    int? uid,
    int? seq,
    List<String>? flags,
    DateTime? internalDate,
    String? from,
    String? to,
    String? subject,
    String? snippet,
    bool? hasAttachments,
    int? size,
    String? threadId,
    String? folder,
  }) {
    return MessageSummary(
      uid: uid ?? this.uid,
      seq: seq ?? this.seq,
      flags: flags ?? this.flags,
      internalDate: internalDate ?? this.internalDate,
      from: from ?? this.from,
      to: to ?? this.to,
      subject: subject ?? this.subject,
      snippet: snippet ?? this.snippet,
      hasAttachments: hasAttachments ?? this.hasAttachments,
      size: size ?? this.size,
      threadId: threadId ?? this.threadId,
      folder: folder ?? this.folder,
    );
  }

  bool get isSeen => flags.any((f) => f == '\\Seen' || f == 'Seen');
  bool get isFlagged => flags.any((f) => f == '\\Flagged' || f == 'Flagged');
  bool get isDraft => flags.any((f) => f == '\\Drafts' || f == 'Drafts');
}

class MessageDetail {
  final int uid;
  final int seq;
  final List<String> flags;
  final DateTime? internalDate;
  final String? from;
  final String? to;
  final String? subject;
  final String? html;
  final String? text;
  final Map<String, String> headers;
  final bool hasAttachments;
  final List<AttachmentInfo> attachments;
  final String? inReplyTo;
  final String? messageId;
  final String? references;
  final String? threadId;

  MessageDetail({
    required this.uid,
    required this.seq,
    required this.flags,
    this.internalDate,
    this.from,
    this.to,
    this.subject,
    this.html,
    this.text,
    this.headers = const {},
    this.hasAttachments = false,
    this.attachments = const [],
    this.inReplyTo,
    this.messageId,
    this.references,
    this.threadId,
  });

  factory MessageDetail.fromJson(Map<String, dynamic> json) {
    return MessageDetail(
      uid: (json['uid'] as num).toInt(),
      seq: (json['seq'] as num).toInt(),
      flags: ((json['flags'] as List?) ?? []).map((e) => e.toString()).toList(),
      internalDate: json['internalDate'] == null
          ? null
          : DateTime.tryParse(json['internalDate'] as String),
      from: json['from'] as String?,
      to: json['to'] as String?,
      subject: json['subject'] as String?,
      html: json['html'] as String?,
      text: json['text'] as String?,
      hasAttachments: (json['hasAttachments'] as bool?) ?? false,
      attachments: ((json['attachments'] as List?) ?? [])
          .map((e) => AttachmentInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
      inReplyTo: json['inReplyTo'] as String?,
      messageId: json['messageId'] as String?,
      references: json['references'] as String?,
      threadId: json['threadId'] as String?,
      headers: ((json['headers'] as Map?) ?? {}).map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      ),
    );
  }

  MessageDetail copyWith({
    int? uid,
    int? seq,
    List<String>? flags,
    DateTime? internalDate,
    String? from,
    String? to,
    String? subject,
    String? html,
    String? text,
    Map<String, String>? headers,
    bool? hasAttachments,
    List<AttachmentInfo>? attachments,
    String? inReplyTo,
    String? messageId,
    String? references,
    String? threadId,
  }) {
    return MessageDetail(
      uid: uid ?? this.uid,
      seq: seq ?? this.seq,
      flags: flags ?? this.flags,
      internalDate: internalDate ?? this.internalDate,
      from: from ?? this.from,
      to: to ?? this.to,
      subject: subject ?? this.subject,
      html: html ?? this.html,
      text: text ?? this.text,
      headers: headers ?? this.headers,
      hasAttachments: hasAttachments ?? this.hasAttachments,
      attachments: attachments ?? this.attachments,
      inReplyTo: inReplyTo ?? this.inReplyTo,
      messageId: messageId ?? this.messageId,
      references: references ?? this.references,
      threadId: threadId ?? this.threadId,
    );
  }

  bool get isSeen => flags.any((f) => f == '\\Seen' || f == 'Seen');
}
