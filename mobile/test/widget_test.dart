import 'package:flutter_test/flutter_test.dart';

import 'package:merishow_email/models/message.dart';

void main() {
  test('MessageSummary parses flags correctly', () {
    final msg = MessageSummary.fromJson({
      'uid': 42,
      'seq': 7,
      'flags': ['\\Seen', '\\Flagged'],
      'internalDate': '2026-06-26T09:50:16.884Z',
      'from': 'alice@example.com',
      'to': 'bob@example.com',
      'subject': 'Hello',
      'snippet': 'Hi there',
      'hasAttachments': false,
      'size': 128,
    });
    expect(msg.uid, 42);
    expect(msg.isSeen, isTrue);
    expect(msg.isFlagged, isTrue);
    expect(msg.subject, 'Hello');
  });
}
