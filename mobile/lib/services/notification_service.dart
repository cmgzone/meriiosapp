import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings: settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    _initialized = true;
  }

  Future<void> showNewMail({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) await init();
    const android = AndroidNotificationDetails(
      'merishaw_new_mail',
      'New mail',
      channelDescription:
          'Notifications for new Merishaw School email messages',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.email,
      ticker: 'New email',
    );
    const details = NotificationDetails(android: android);
    await _plugin.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }
}
