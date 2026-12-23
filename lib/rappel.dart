import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'db.dart';

class Rappel {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _idQuotidien = 1;
  static const int _idRelance = 2;
  static const int _idTest = 99;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'rappels_mots',
      'Rappels quotidiens',
      channelDescription: 'Rappel pour apprendre tes mots du jour',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<void> initialiser() async {
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fuseau inconnu : on garde UTC.
    }
    const reglages = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: reglages);

    final p = await SharedPreferences.getInstance();
    if (!(p.getBool('permission_demandee') ?? false)) {
      await demanderPermission();
      await p.setBool('permission_demandee', true);
    }

    // La fenêtre « toujours en arrière-plan » : une seule fois, un peu après le démarrage.
    Future.delayed(const Duration(seconds: 2), demanderArrierePlanUneFois);
  }

  static Future<void> demanderArrierePlanUneFois() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool('arriere_plan_demande') ?? false) return;
      await p.setBool('arriere_plan_demande', true);
      if (!await ph.Permission.ignoreBatteryOptimizations.isGranted) {
        await ph.Permission.ignoreBatteryOptimizations.request();
      }
    } catch (_) {
      // Pas grave : l'app continue de fonctionner.
    }
  }

  static Future<bool> demanderPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ok = await android?.requestNotificationsPermission();
    return ok ?? true;
  }

  static Future<bool> estActif() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('rappel_actif') ?? true;
  }

  static Future<void> definirActif(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('rappel_actif', v);
  }

  static Future<int> minutes() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt('rappel_minutes') ?? 19 * 60;
  }

  static Future<void> definirMinutes(int m) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('rappel_minutes', m);
  }

  static tz.TZDateTime _prochaine(int minutes) {
    final maintenant = tz.TZDateTime.now(tz.local);
    var d = tz.TZDateTime(
      tz.local,
      maintenant.year,
      maintenant.month,
      maintenant.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (!d.isAfter(maintenant)) d = d.add(const Duration(days: 1));
    return d;
  }

  static Future<int> _resteAApprendre() async {
    final mots = await Db.motsDuJour(langueParDefaut);
    return mots.where((m) => m['appris'] != 1).length;
  }

  // À appeler au démarrage, après un mot appris, et après un changement de réglage.
  static Future<void> rafraichir() async {
    await _plugin.cancel(id: _idQuotidien);
    await _plugin.cancel(id: _idRelance);
    if (!await estActif()) return;

    final m = await minutes();
    await _plugin.zonedSchedule(
      id: _idQuotidien,
      title: "Tes mots du jour t'attendent",
      body: 'Apprends tes mots et fais ton quiz : 5 minutes suffisent.',
      scheduledDate: _prochaine(m),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    final relance = m + 120;
    if (relance < 24 * 60) {
      final reste = await _resteAApprendre();
      var quand = _prochaine(relance);
      final maintenant = tz.TZDateTime.now(tz.local);
      if (reste == 0 && quand.day == maintenant.day) {
        quand = quand.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: _idRelance,
        title: "Il te reste des mots à apprendre",
        body: "Ne casse pas ta série : ouvre l'app et finis tes mots du jour.",
        scheduledDate: quand,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
      );
    }
  }

  static Future<void> tester() async {
    await _plugin.show(
      id: _idTest,
      title: 'Test du rappel',
      body: 'Si tu vois ce message, les notifications marchent ✓',
      notificationDetails: _details,
    );
  }
}
