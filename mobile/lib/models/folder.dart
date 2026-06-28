class MailFolder {
  final String path;
  final String name;
  final String? specialUse;
  final int messages;
  final int unseen;

  MailFolder({
    required this.path,
    required this.name,
    this.specialUse,
    required this.messages,
    required this.unseen,
  });

  factory MailFolder.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] as Map<String, dynamic>?) ?? {};
    return MailFolder(
      path: json['path'] as String,
      name: json['name'] as String,
      specialUse: json['specialUse'] as String?,
      messages: (status['messages'] as num?)?.toInt() ?? 0,
      unseen: (status['unseen'] as num?)?.toInt() ?? 0,
    );
  }

  String get _normalized => '$path $name'.toLowerCase();

  bool get isInbox => specialUse == '\\Inbox' || path == 'INBOX';
  bool get isSent => specialUse == '\\Sent' || _normalized.contains('sent');
  bool get isDrafts =>
      specialUse == '\\Drafts' || _normalized.contains('draft');
  bool get isTrash =>
      specialUse == '\\Trash' ||
      _normalized.contains('trash') ||
      _normalized.contains('deleted');
  bool get isJunk =>
      specialUse == '\\Junk' ||
      _normalized.contains('junk') ||
      _normalized.contains('spam');
}
