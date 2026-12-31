import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';

class NotificationService {
  NotificationService._();

  static final instance=NotificationService._();

  static const int dailyHabitReminderId=1001;
  static const int testNotificationId=999999;
  static const int studyIdOffset=100000;
  static const int deadlineIdOffset=1000000;
  static const int maximumUpcomingPerCategory=140;
  static const Duration schedulingWindow=Duration(days:45);

  final FlutterLocalNotificationsPlugin _plugin=FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;

  static const NotificationDetails _details=NotificationDetails(
    android:AndroidNotificationDetails(
      'self_impromptu_reminders',
      'Self Impromptu reminders',
      channelDescription:'Study sessions, habit check-ins and project deadlines.',
      importance:Importance.high,
      priority:Priority.high,
      icon:'@mipmap/ic_launcher',
    ),
  );

  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    final local=await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(local.identifier));
    await _plugin.initialize(
      settings:const InitializationSettings(
        android:AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
  }

  Future<bool> requestPermission() async {
    await initialize();
    final android=_plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<bool> notificationsEnabled() async {
    await initialize();
    final android=_plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? false;
  }

  Future<void> showTestNotification() async {
    await initialize();
    if(!await notificationsEnabled())throw StateError('Notification permission is not enabled.');
    await _plugin.show(
      id:testNotificationId,
      title:'Self Impromptu is ready',
      body:'Local notifications are working on this device.',
      notificationDetails:_details,
      payload:'test:notification',
    );
  }

  Future<String?> _setting(String key) async {
    final db=await AppDatabase.instance.database;
    final rows=await db.query('settings',columns:['value'],where:'key=?',whereArgs:[key],limit:1);
    return rows.isEmpty?null:rows.first['value'] as String?;
  }

  Future<String?> readSetting(String key) => _setting(key);

  Future<bool> _enabled(String key) async => (await _setting(key))=='true';

  Future<int> _integerSetting(String key,int fallback) async =>
    int.tryParse(await _setting(key)??'')??fallback;

  Future<void> saveSetting(String key,String value) async {
    final db=await AppDatabase.instance.database;
    await db.insert('settings',{'key':key,'value':value},conflictAlgorithm:ConflictAlgorithm.replace);
  }

  Future<void> _cancelPrefix(String prefix) async {
    final pending=await _plugin.pendingNotificationRequests();
    for(final request in pending){
      if(request.payload?.startsWith(prefix)==true){
        await _plugin.cancel(id:request.id);
      }
    }
  }

  Future<void> syncAll() async {
    await initialize();
    if(!await notificationsEnabled())return;
    await syncStudyReminders();
    await syncDeadlineReminders();
    await syncDailyHabitReminder();
  }

  Future<void> syncStudyReminders() async {
    await initialize();
    await _cancelPrefix('study:');
    if(!await _enabled('study_reminders_enabled')||!await notificationsEnabled())return;

    final db=await AppDatabase.instance.database;
    final now=DateTime.now();
    final latest=now.add(schedulingWindow);
    final rows=await db.query(
      'study_sessions',
      columns:['id','title','starts_at','status'],
      where:"status='planned' AND starts_at>=? AND starts_at<=?",
      whereArgs:[now.toUtc().toIso8601String(),latest.toUtc().toIso8601String()],
      orderBy:'starts_at ASC',
      limit:maximumUpcomingPerCategory,
    );

    for(final row in rows){
      final start=DateTime.parse(row['starts_at'] as String).toLocal();
      final reminderAt=start.subtract(const Duration(minutes:10));
      if(!reminderAt.isAfter(now))continue;
      final id=(row['id'] as num).toInt();
      await _plugin.zonedSchedule(
        id:studyIdOffset+id,
        title:'Study session coming up',
        body:'${row['title']} starts in 10 minutes.',
        scheduledDate:tz.TZDateTime.from(reminderAt,tz.local),
        notificationDetails:_details,
        androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle,
        payload:'study:$id',
      );
    }
  }

  Future<void> syncDeadlineReminders() async {
    await initialize();
    await _cancelPrefix('deadline:');
    if(!await _enabled('deadline_reminders_enabled')||!await notificationsEnabled())return;

    final db=await AppDatabase.instance.database;
    final today=DateTime.now();
    final latest=today.add(schedulingWindow);
    final rows=await db.rawQuery(
      "SELECT t.id,t.title,t.due_at,p.title AS project_title "
      "FROM tasks t JOIN projects p ON p.id=t.project_id "
      "WHERE t.status!='done' AND t.due_at IS NOT NULL "
      "AND t.due_at>=? AND t.due_at<=? ORDER BY t.due_at ASC LIMIT ?",
      [
        '${today.year.toString().padLeft(4,'0')}-${today.month.toString().padLeft(2,'0')}-${today.day.toString().padLeft(2,'0')}',
        '${latest.year.toString().padLeft(4,'0')}-${latest.month.toString().padLeft(2,'0')}-${latest.day.toString().padLeft(2,'0')}',
        maximumUpcomingPerCategory,
      ],
    );

    for(final row in rows){
      final date=DateTime.tryParse(row['due_at'] as String? ?? '');
      if(date==null)continue;
      final reminderAt=DateTime(date.year,date.month,date.day,9);
      if(!reminderAt.isAfter(today))continue;
      final id=(row['id'] as num).toInt();
      await _plugin.zonedSchedule(
        id:deadlineIdOffset+id,
        title:'Project task due today',
        body:'${row['title']} · ${row['project_title']}',
        scheduledDate:tz.TZDateTime.from(reminderAt,tz.local),
        notificationDetails:_details,
        androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle,
        payload:'deadline:$id',
      );
    }
  }

  Future<void> syncDailyHabitReminder() async {
    await initialize();
    await _plugin.cancel(id:dailyHabitReminderId);
    if(!await _enabled('habit_reminder_enabled')||!await notificationsEnabled())return;

    final hour=await _integerSetting('habit_reminder_hour',19);
    final minute=await _integerSetting('habit_reminder_minute',0);
    if(hour<0||hour>23||minute<0||minute>59)return;

    final now=tz.TZDateTime.now(tz.local);
    var next=tz.TZDateTime(tz.local,now.year,now.month,now.day,hour,minute);
    if(!next.isAfter(now))next=next.add(const Duration(days:1));

    await _plugin.zonedSchedule(
      id:dailyHabitReminderId,
      title:'Daily habit check-in',
      body:'Take a moment to complete today’s habits.',
      scheduledDate:next,
      notificationDetails:_details,
      androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents:DateTimeComponents.time,
      payload:'habit:daily',
    );
  }
}
