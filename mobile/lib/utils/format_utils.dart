import '../models/message.dart';

/// Shared formatting helpers so display logic stays consistent.
class FormatUtils {
  const FormatUtils._();

  /// Extracts a readable sender name from a raw From header.
  ///
  /// For example, `Alice Smith <alice@example.com>` becomes `Alice Smith`.
  /// An address-only string like `alice@example.com` stays unchanged.
  static String senderName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '(no sender)';
    final trimmed = raw.trim();
    final lt = trimmed.indexOf('<');
    if (lt > 0) {
      final name = trimmed.substring(0, lt).trim().replaceAll('"', '');
      if (name.isNotEmpty) return name;
    }
    // Strip angle brackets if only an address was given.
    return trimmed.replaceAll('<', '').replaceAll('>', '').trim();
  }

  /// Extracts just the email address from a From header.
  static String senderAddress(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final trimmed = raw.trim();
    final lt = trimmed.indexOf('<');
    final gt = trimmed.indexOf('>');
    if (lt >= 0 && gt > lt) {
      return trimmed.substring(lt + 1, gt).trim();
    }
    return trimmed;
  }

  /// Returns true when the message should be highlighted as unread.
  static bool isUnread(MessageSummary m) => !m.isSeen;
}
