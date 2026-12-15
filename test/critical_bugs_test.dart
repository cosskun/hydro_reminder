import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:hydro_reminder/models/water_log.dart';
import 'package:hydro_reminder/providers/water_provider.dart';
import 'package:hydro_reminder/services/alarm_service.dart';
import 'package:hydro_reminder/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notifications = MethodChannel('dexterous.com/flutter/local_notifications');
  const native = MethodChannel('com.antigravity.hydroReminder/alarm_haptics');

  // IDs are the fixed ones in AlarmService
  const endOfDayId = 8888;
  const middayId = 8801;
  const eveningId = 8802;

  final calls = <MethodCall>[];
  var pendingNotifications = <int>[];
  var pendingNativeLogs = <Map<String, Object>>[];

  List<int> idsOf(String method) => [
        for (final call in calls)
          if (call.method == method) (call.arguments as Map)['id'] as int,
      ];

  setUp(() {
    calls.clear();
    pendingNotifications = [];
    pendingNativeLogs = [];
    SharedPreferences.setMockInitialValues({});
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    AndroidFlutterLocalNotificationsPlugin.registerWith();

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(notifications, (call) async {
      calls.add(call);
      if (call.method == 'pendingNotificationRequests') {
        return [
          for (final id in pendingNotifications) <String, Object?>{'id': id},
        ];
      }
      if (call.method == 'initialize') return true;
      if (call.method == 'areNotificationsEnabled') return true;
      return null;
    });
    messenger.setMockMethodCallHandler(native, (call) async {
      if (call.method == 'getPendingWaterLogs') return pendingNativeLogs;
      if (call.method == 'removePendingWaterLogs') {
        final ids = (call.arguments as Map)['ids'] as List;
        pendingNativeLogs.removeWhere((e) => ids.contains(e['id']));
      }
      return null;
    });
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('rescheduling alarms keeps the pacing reminders', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    pendingNotifications = [middayId, eveningId, 12345];

    await AlarmService().syncNotifications([]);

    expect(idsOf('cancel'), contains(12345));
    expect(idsOf('cancel'), isNot(contains(middayId)));
    expect(idsOf('cancel'), isNot(contains(eveningId)));
  });

  test('turning off summary and pacing cancels what is scheduled', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await StorageService().init();
    final provider = WaterProvider();
    await provider.init();
    calls.clear();

    await provider.toggleSmartPacing(false);
    expect(idsOf('cancel'), containsAll([middayId, eveningId]));
    expect(idsOf('zonedSchedule'), isEmpty);

    calls.clear();
    await provider.updateEndOfDaySettings(isEnabled: false, hour: 22, minute: 0);
    expect(idsOf('cancel'), contains(endOfDayId));
    expect(idsOf('zonedSchedule'), isEmpty);
  });

  test('snooze schedules a new alarm that survives a reschedule', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await StorageService().init();
    final provider = WaterProvider();
    await provider.init();
    await AlarmService().initialize(provider);
    await provider.addAlarm(hour: 3, minute: 0, label: 'Test');
    final alarmId = provider.alarms.single.id;
    calls.clear();

    await AlarmService().handleNotificationResponse(
      actionId: 'action_snooze_10',
      payload: 'alarm_$alarmId',
    );
    final snoozeId = idsOf('zonedSchedule').single;

    pendingNotifications = [snoozeId];
    calls.clear();
    await AlarmService().syncNotifications(provider.alarms);
    expect(idsOf('cancel'), isNot(contains(snoozeId)));

    await provider.deleteAlarm(alarmId);
    expect(idsOf('cancel'), contains(snoozeId));
    AlarmService().stopChecking();
  });

  test('one unreadable record does not wipe the history', () async {
    final good = WaterLog(id: '1', timestamp: DateTime.now(), amountMl: 250);
    SharedPreferences.setMockInitialValues({
      'water_logs_list': [jsonEncode(good.toJson()), '{broken'],
    });
    await StorageService().init();

    expect(await StorageService().getWaterLogs(), [good]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('water_logs_list_corrupt_backup'), ['{broken']);
  });

  test('water logged by Siri is imported into history exactly once', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    pendingNativeLogs = [
      {
        'id': 'native_a',
        'amountMl': 300,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    ];
    // The first log unlocks a badge; its sound has no plugin in unit tests
    SharedPreferences.setMockInitialValues({'sound_effects_enabled': false});
    await StorageService().init();
    final provider = WaterProvider();

    await provider.init();
    await provider.syncWidgetsNow();

    expect(provider.todayConsumed, 300);
    expect((await StorageService().getWaterLogs()).single.id, 'native_a');
    expect(pendingNativeLogs, isEmpty);
  });

  test('raising the goal does not rewrite past days', () async {
    String log(int daysAgo) => jsonEncode(WaterLog(
          id: '$daysAgo',
          timestamp: DateTime.now().subtract(Duration(days: daysAgo)),
          amountMl: 2500,
        ).toJson());
    SharedPreferences.setMockInitialValues({
      'water_logs_list': [log(3), log(2), log(1)],
      'sound_effects_enabled': false,
    });
    await StorageService().init();
    final provider = WaterProvider();
    await provider.init();

    await provider.updateDailyGoal(3000);

    expect(provider.currentStreak, 3);
  });

  test('saving the three presets keeps the other buttons and rejects bad input',
      () async {
    await StorageService().init();
    final provider = WaterProvider();
    await provider.init();
    await provider.addQuickPreset(750);

    await provider.updatePresets(210, 340, 510);
    expect(provider.quickPresets, [210, 340, 510, 750]);

    await provider.updatePresets(-100, 0, 500);
    expect(provider.quickPresets, [210, 340, 510, 750]);
  });

  test('reset restores the defaults held in memory', () async {
    SharedPreferences.setMockInitialValues({
      'custom_mascot_type': 'dog',
      'app_language': 'en',
      'streak_frozen_dates_list': ['2026-01-01'],
      'streak_shields_count': 0,
    });
    await StorageService().init();
    final provider = WaterProvider();
    await provider.init();

    await provider.resetAllData();

    expect(provider.mascotType, 'cat');
    expect(provider.language, 'tr');
    expect(provider.frozenDates, isEmpty);
    expect(provider.streakShields, 1);
  });

  test('a met goal drops today\'s nudges but keeps the coming days', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await StorageService().init();
    calls.clear();

    await AlarmService().scheduleSmartPacingNotifications(
      isEnabled: true,
      consumedMl: 2500,
      dailyGoalMl: 2000,
    );

    final dates = [
      for (final call in calls)
        if (call.method == 'zonedSchedule')
          DateTime.parse((call.arguments as Map)['scheduledDateTime'] as String),
    ];
    expect(dates, hasLength(14));
    final today = tz.TZDateTime.now(tz.local).day;
    expect(dates.where((d) => d.day == today), isEmpty);
  });

  test('a shield is spent on a missed yesterday without asking', () async {
    SharedPreferences.setMockInitialValues({
      'has_completed_onboarding': true,
      'sound_effects_enabled': false,
      'water_logs_list': [
        jsonEncode(WaterLog(
          id: 'two_days_ago',
          timestamp: DateTime.now().subtract(const Duration(days: 2)),
          amountMl: 5000,
        ).toJson()),
      ],
    });
    await StorageService().init();
    final provider = WaterProvider();
    await provider.init();

    await provider.applyStreakShieldIfNeeded();
    await provider.applyStreakShieldIfNeeded();

    expect(provider.streakShields, 0);
    expect(provider.currentStreak, 2);
    expect(provider.shieldUsedNotice, isTrue);
  });

  test('reminders are queued for a week and cancelled together', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await StorageService().init();
    final provider = WaterProvider();
    await provider.init();
    calls.clear();

    await provider.toggleSmartPacing(true);
    // Midday and evening, today's slot plus six more days each
    expect(idsOf('zonedSchedule').toSet(), hasLength(14));
    final queued = idsOf('zonedSchedule');

    calls.clear();
    await provider.toggleSmartPacing(false);
    expect(idsOf('cancel'), containsAll(queued));
  });
}
