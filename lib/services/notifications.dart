import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import '../data/models.dart';

/// خدمة التذكيرات المحلية (إشعارات على الجهاز نفسه).
///
/// الحالة بالنسخة 1: واجهة الإعدادات والتخزين المحلي جاهزين بالكامل،
/// وجدولة الإشعارات مفعّلة عبر flutter_local_notifications.
/// على iOS بيحتاج إذن إشعارات من المستخدم، وعلى Android 13+ كمان.
/// إذا فشل التهيئة لأي سبب (إذن مرفوض مثلاً) التطبيق بيكمل شغله
/// عادي وبيخزّن الإعدادات — الإشعارات ميزة داعمة، مو أساسية.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const int _dailyWeighInId = 1001;
  static const int _injectionId = 1002;
  static const int _waterId = 1003;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
      );
      _ready = true;
    } catch (_) {
      _ready = false; // التطبيق بيكمل بدون إشعارات
    }
  }

  Future<void> requestPermissions() async {
    if (!_ready) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {}
  }

  tz.TZDateTime _nextDaily(String hhmm) {
    final parts = hhmm.split(':');
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day,
        int.parse(parts[0]), int.parse(parts[1]));
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));
    return when;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'rafiq_reminders',
          'تذكيرات رفيق النزول',
          channelDescription: 'تذكيرات الوزن والماء والإبرة',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

  /// جدولة كل التذكيرات حسب الإعدادات الحالية والملف الشخصي
  Future<void> scheduleAll(
      ReminderSettings r, UserProfile profile) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(_dailyWeighInId);
      await _plugin.cancel(_injectionId);
      await _plugin.cancel(_waterId);

      if (r.dailyWeighInEnabled) {
        await _plugin.zonedSchedule(
          _dailyWeighInId,
          'وقت تسجيل الوزن ⚖️',
          'صباح الخير! سجّل وزنك اليومي وخلّي سلسلة التزامك تكمل.',
          _nextDaily(r.dailyTime),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
      if (r.waterEnabled) {
        await _plugin.zonedSchedule(
          _waterId,
          'اشرب ماء 💧',
          'كاسة ماء هلأ بتساعد جسمك وبتقلل الجوع الكاذب.',
          _nextDaily('14:00'),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
      if (profile.usesInjection &&
          profile.injectionWeekday != null &&
          profile.injectionTime != null) {
        // أقرب يوم حقن قادم
        final targetWeekday = profile.injectionWeekday! + 1; // 1..7
        final parts = profile.injectionTime!.split(':');
        final now = tz.TZDateTime.now(tz.local);
        var when = tz.TZDateTime(tz.local, now.year, now.month, now.day,
            int.parse(parts[0]), int.parse(parts[1]));
        while (when.weekday != targetWeekday || when.isBefore(now)) {
          when = when.add(const Duration(days: 1));
        }
        await _plugin.zonedSchedule(
          _injectionId,
          'تذكير الإبرة الأسبوعية 💉',
          'اليوم موعد إبرتك الأسبوعية حسب خطتك مع طبيبك. الجرعة والتوقيت حسب إرشاده حصراً.',
          when,
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    } catch (_) {
      // إذا فشلت الجدولة، الإعدادات محفوظة وبتنعاد المحاولة عند فتح التطبيق
    }
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
