import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  const AppConfig._();
  static const schoolDomain = 'merishawschools.sc.ke';
  static const mailHost = 'mail.merishawschools.sc.ke';
  static const webmailUrl = 'https://mail.merishawschools.sc.ke/SOGo/';
  static const defaultApiBase = 'https://api.merishawschools.sc.ke/api';

  static String get apiBase {
    final v = dotenv.maybeGet('API_BASE') ?? defaultApiBase;
    return v.endsWith('/') ? v.substring(0, v.length - 1) : v;
  }
}
