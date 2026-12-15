import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

import '../providers/water_provider.dart';
import '../models/alarm_setting.dart';
import 'widget_service.dart';
import 'sound_service.dart';
import '../l10n/app_translations.dart';

class AlarmService with WidgetsBindingObserver {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  WaterProvider? _provider;
  Timer? _checkTimer;
  String _lastTriggeredKey = '';
  final Set<String> _triggeredAlarmKeys = {};

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'hydro_reminder_alarms';
  static const String _channelName = 'HydroSoft Alarmları';
  static const String _channelDesc = 'Su zamanı hatırlatıcı alarmları';

  static const String _summaryChannelId = 'hydro_summary_channel';
  static const String _summaryChannelName = 'HydroSoft Gün Sonu Özeti';
  static const String _summaryChannelDesc = 'Günlük içilen ve kalan su miktarı özeti';

  static const String _tipsChannelId = 'hydro_tips_channel_v2';
  static const String _tipsChannelName = 'HydroSoft Sağlık İpuçları';
  static const String _tipsChannelDesc = 'Sağlıklı su tüketimi ve uyku hatırlatıcıları';

  static const String _ongoingChannelId = 'hydro_ongoing_progress';
  static const String _ongoingChannelName = 'HydroSoft Canlı İlerleme';
  static const String _ongoingChannelDesc = 'Bildirim çubuğunda sabit canlı su takip paneli';

  static const int _endOfDayNotificationId = 8888;
  static const int _sleepTipNotificationId = 7777;
  static const int _ongoingNotificationId = 9999;
  static const int _smartPacingMiddayId = 8801;
  static const int _smartPacingEveningId = 8802;

  // Reminders carry live numbers, so they cannot simply repeat daily. Instead a
  // week is queued, so they keep arriving even if the app is not opened.
  static const int _reminderDaysAhead = 7;
  static const int _endOfDaySeriesId = 2000000;
  static const int _middaySeriesId = 2000100;
  static const int _eveningSeriesId = 2000200;

  static List<int> _seriesIds(int seriesId) =>
      [for (var day = 1; day < _reminderDaysAhead; day++) seriesId + day];

  String _t(String key) =>
      AppTranslations.get(key, lang: _provider?.language ?? 'tr');

  // Initialize notifications, channel, permissions, and timezone settings
  Future<void> initialize(WaterProvider provider) async {
    _provider = provider;

    try {
      WidgetsBinding.instance.removeObserver(this);
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}

    if (kIsWeb) {
      startChecking();
      return;
    }

    try {
      // Initialize timezones
      tz.initializeTimeZones();
      try {
        final String timeZoneName = (await FlutterTimezone.getLocalTimezone()).identifier;
        tz.setLocalLocation(tz.getLocation(timeZoneName));
      } catch (e) {
        // Fallback to default timezone if timezone fetch fails
      }

      // Android Initialization settings
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS (Darwin) Initialization settings - do not prompt before onboarding completes
      final DarwinInitializationSettings initializationSettingsDarwin =
          DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        defaultPresentAlert: true,
        defaultPresentBanner: true,
        defaultPresentList: true,
        defaultPresentSound: true,
        defaultPresentBadge: true,
        notificationCategories: <DarwinNotificationCategory>[
          DarwinNotificationCategory(
            'alarm_category',
            actions: <DarwinNotificationAction>[
              DarwinNotificationAction.plain(
                'action_open_fullscreen_alarm',
                _t('notif_action_open'),
                options: <DarwinNotificationActionOption>{
                  DarwinNotificationActionOption.foreground,
                },
              ),
              // Both actions need `foreground`: without it iOS routes the tap
              // to a background isolate handler, which this app does not
              // register, and the tap is silently lost.
              DarwinNotificationAction.plain(
                'action_log_250',
                _t('notif_action_log'),
                options: <DarwinNotificationActionOption>{
                  DarwinNotificationActionOption.foreground,
                },
              ),
              DarwinNotificationAction.plain(
                'action_snooze_10',
                _t('notif_action_snooze'),
                options: <DarwinNotificationActionOption>{
                  DarwinNotificationActionOption.foreground,
                },
              ),
            ],
            options: <DarwinNotificationCategoryOption>{
              DarwinNotificationCategoryOption.allowAnnouncement,
              DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
            },
          ),
        ],
      );

      final InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsDarwin,
      );

      // Initialize the plugin with named settings parameter
      await _notificationsPlugin.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          unawaited(handleNotificationResponse(
            actionId: response.actionId,
            payload: response.payload,
          ));
        },
      );

      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      // Explicitly create high-priority notification channel for Android 8.0+
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      );

      const AndroidNotificationChannel summaryChannel = AndroidNotificationChannel(
        _summaryChannelId,
        _summaryChannelName,
        description: _summaryChannelDesc,
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      const AndroidNotificationChannel tipsChannel = AndroidNotificationChannel(
        _tipsChannelId,
        _tipsChannelName,
        description: _tipsChannelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      const AndroidNotificationChannel ongoingChannel = AndroidNotificationChannel(
        _ongoingChannelId,
        _ongoingChannelName,
        description: _ongoingChannelDesc,
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
        showBadge: false,
      );

      await androidImplementation?.createNotificationChannel(channel);
      await androidImplementation?.createNotificationChannel(summaryChannel);
      await androidImplementation?.createNotificationChannel(tipsChannel);
      await androidImplementation?.createNotificationChannel(ongoingChannel);

      // Only check/request permissions if onboarding was already completed
      if (provider.hasCompletedOnboarding) {
        final hasPerm = await checkPermissionStatus();
        if (!hasPerm) {
          await provider.syncNotificationPermissionFromOS(false);
        } else if (provider.isNotificationsEnabled) {
          await syncNotifications(provider.alarms);
          // provider.init() runs before the plugin and timezone are ready, so
          // pacing reminders have to be scheduled here.
          await scheduleSmartPacingNotifications(
            isEnabled: provider.isSmartPacingEnabled,
            consumedMl: provider.todayConsumed,
            dailyGoalMl: provider.dailyGoal,
          );
          await scheduleEndOfDayNotification(
            isEnabled: provider.isEndOfDayEnabled,
            hour: provider.endOfDayHour,
            minute: provider.endOfDayMinute,
            remainingMl: provider.dailyRemainingMl,
            consumedMl: provider.todayConsumed,
            dailyGoalMl: provider.dailyGoal,
          );
        }
      }

      // Check if the app was launched by a notification (Cold Start)
      final NotificationAppLaunchDetails? launchDetails =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        await handleNotificationResponse(
          actionId: launchDetails.notificationResponse?.actionId,
          payload: launchDetails.notificationResponse?.payload,
        );
      }
    } catch (e) {
      debugPrint('AlarmService initialization error: $e');
    }

    // Start background timer check when app is open in foreground
    startChecking();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Sync OS permissions (Notifications & Health Connect / HealthKit) when returning from system settings
      unawaited(_provider?.syncSystemPermissionsOnResume());
      // Immediately check on app resume so full-screen alarm pops up with 0ms delay!
      checkAlarmsNow(includeRecentMissed: true);
    }
  }

  void markAlarmHandledForToday(String alarmId) {
    final now = DateTime.now();
    _triggeredAlarmKeys.add('${now.year}-${now.month}-${now.day}-$alarmId');
  }

  // Trigger alarm overlay if notification is tapped
  void _triggerAlarmFromPayload(String alarmId) {
    if (_provider == null) return;

    markAlarmHandledForToday(alarmId);
    unawaited(cancelAlarmFollowUps(alarmId));

    final alarmIndex = _provider!.alarms.indexWhere((a) => a.id == alarmId);
    if (alarmIndex != -1) {
      _provider!.triggerAlarm(_provider!.alarms[alarmIndex]);
    } else {
      // Fallback / Test alarm
      _provider!.triggerAlarm(
        AlarmSetting(
          id: alarmId,
          hour: DateTime.now().hour,
          minute: DateTime.now().minute,
          label: _t('alarm_fallback_label'),
        ),
      );
    }
  }

  // Route a notification tap or action button, both while running and on cold start
  @visibleForTesting
  Future<void> handleNotificationResponse({
    String? actionId,
    String? payload,
  }) async {
    final alarmId = payload != null && payload.startsWith('alarm_')
        ? payload.substring(6)
        : null;

    if (actionId != null && actionId.startsWith('action_log_')) {
      final amount = int.tryParse(actionId.substring(11));
      if (alarmId != null) {
        markAlarmHandledForToday(alarmId);
        unawaited(cancelAlarmFollowUps(alarmId));
        unawaited(cancelSnooze(alarmId));
      }
      if (amount == null || amount <= 0) return;
      // Opening the app may already have put the full-screen alarm up
      if (alarmId != null && _provider?.activeAlarm?.id == alarmId) {
        _provider!.dismissAlarm(amount);
      } else {
        await _provider?.addWater(amount);
      }
      return;
    }

    if (alarmId == null) return;

    if (actionId == 'action_snooze_10') {
      await snoozeAlarm(alarmId);
      return;
    }

    _triggerAlarmFromPayload(alarmId);
  }

  // Outside the alarm ID range, so a reschedule can tell snoozes apart
  int _snoozeNotificationId(dynamic id) =>
      _deterministicNotificationId(id) + 1000000;

  // Ring the alarm again once, after [delay]
  Future<void> snoozeAlarm(
    String alarmId, {
    Duration delay = const Duration(minutes: 10),
  }) async {
    markAlarmHandledForToday(alarmId);
    unawaited(cancelAlarmFollowUps(alarmId));
    if (_provider?.activeAlarm?.id == alarmId) {
      _provider!.snoozeActiveAlarm();
    }
    if (kIsWeb) return;

    final alarm = _provider?.alarms.where((a) => a.id == alarmId).firstOrNull;
    final details = NotificationDetails(
      android: _androidAlarmDetails(alarm),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
        sound: '${_bundledSoundName(alarm)}.wav',
        interruptionLevel: InterruptionLevel.timeSensitive,
        categoryIdentifier: 'alarm_category',
      ),
    );

    Future<void> schedule(AndroidScheduleMode mode) {
      return _notificationsPlugin.zonedSchedule(
        id: _snoozeNotificationId(alarmId),
        title: _t('notif_alarm_title'),
        body: _t('notif_snooze_body'),
        scheduledDate: tz.TZDateTime.now(tz.local).add(delay),
        notificationDetails: details,
        androidScheduleMode: mode,
        payload: 'alarm_$alarmId',
      );
    }

    try {
      await schedule(AndroidScheduleMode.alarmClock);
    } catch (_) {
      try {
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      } catch (e) {
        debugPrint('snoozeAlarm error: $e');
      }
    }
  }

  Future<void> cancelSnooze(dynamic id) async {
    if (kIsWeb) return;
    try {
      await _notificationsPlugin.cancel(id: _snoozeNotificationId(id));
    } catch (_) {}
  }

  // Immediate check for due or recently fired unacknowledged alarms
  void checkAlarmsNow({bool includeRecentMissed = false}) {
    if (_provider == null ||
        _provider!.isAlarmActive ||
        !_provider!.isNotificationsEnabled) {
      return;
    }

    final now = DateTime.now();
    final currentMinuteKey =
        '${now.year}-${now.month}-${now.day}-${now.hour}-${now.minute}';

    // Check end of day summary trigger while app is open
    if (_provider!.isEndOfDayEnabled &&
        _provider!.endOfDayHour == now.hour &&
        _provider!.endOfDayMinute == now.minute) {
      final endOfDayKey = '${now.year}-${now.month}-${now.day}-end_of_day';
      if (!_triggeredAlarmKeys.contains(endOfDayKey)) {
        _triggeredAlarmKeys.add(endOfDayKey);
        unawaited(sendEndOfDayNotificationNow());
      }
    }

    for (final alarm in _provider!.alarms) {
      if (!alarm.isEnabled) continue;

      final alarmDayKey = '${now.year}-${now.month}-${now.day}-${alarm.id}';
      if (_triggeredAlarmKeys.contains(alarmDayKey)) continue;

      // 1. Exact minute match while app is open
      if (alarm.hour == now.hour && alarm.minute == now.minute) {
        if (_lastTriggeredKey != currentMinuteKey) {
          _lastTriggeredKey = currentMinuteKey;
          _triggeredAlarmKeys.add(alarmDayKey);
          unawaited(cancelAlarmFollowUps(alarm.id));
          _provider!.triggerAlarm(alarm);
          return;
        }
      }

      // 2. Recent alarm within last 15 minutes when user opens app after seeing notification
      if (includeRecentMissed) {
        final alarmTimeToday = DateTime(
          now.year,
          now.month,
          now.day,
          alarm.hour,
          alarm.minute,
        );
        final diffSeconds = now.difference(alarmTimeToday).inSeconds;
        if (diffSeconds >= 0 && diffSeconds <= 900) {
          final hasDrankSinceAlarm = _provider!.logs.any(
            (log) => !log.timestamp.isBefore(alarmTimeToday),
          );
          if (!hasDrankSinceAlarm) {
            _lastTriggeredKey = currentMinuteKey;
            _triggeredAlarmKeys.add(alarmDayKey);
            unawaited(cancelAlarmFollowUps(alarm.id));
            _provider!.triggerAlarm(alarm);
            return;
          }
        }
      }
    }
  }

  // Foreground Timer checking (runs when app is open)
  void startChecking() {
    // Run immediately so user never sees Dashboard first when opening at alarm time
    checkAlarmsNow(includeRecentMissed: true);

    if (_checkTimer != null) return;

    // 1-second precision timer (instead of 15s) for instant full-screen trigger
    _checkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      checkAlarmsNow(includeRecentMissed: false);
    });
  }

  // Stop checking
  void stopChecking() {
    _checkTimer?.cancel();
    _checkTimer = null;
  }

  // Deterministic notification ID across app restarts (avoids Dart's per-run randomized String.hashCode)
  int _deterministicNotificationId(dynamic rawId) {
    final str = rawId.toString();
    final parsed = int.tryParse(str);
    if (parsed != null) {
      return (parsed.abs() % 900000) + 10000;
    }
    int hash = 5381;
    for (int i = 0; i < str.length; i++) {
      hash = ((hash << 5) + hash) ^ str.codeUnitAt(i);
    }
    return ((hash & 0x7FFFFFFF) % 900000) + 10000;
  }

  // Cancel follow-up burst notifications for an alarm (including legacy IDs)
  Future<void> cancelAlarmFollowUps(dynamic id) async {
    if (kIsWeb) return;
    try {
      final detId = _deterministicNotificationId(id);
      await _notificationsPlugin.cancel(id: detId + 10001);
      await _notificationsPlugin.cancel(id: detId + 20002);
      await _notificationsPlugin.cancel(id: detId + 30003);
      await _notificationsPlugin.cancel(id: detId + 40004);

      final legacyId = id.hashCode;
      await _notificationsPlugin.cancel(id: legacyId + 10001);
      await _notificationsPlugin.cancel(id: legacyId + 20002);
      await _notificationsPlugin.cancel(id: legacyId + 30003);
      await _notificationsPlugin.cancel(id: legacyId + 40004);
    } catch (_) {}
  }

  // A notification can only play a bundled sound, so a custom file falls back
  String _bundledSoundName(AlarmSetting? alarm) {
    const fallback = 'sound_alarm_ring';
    if (alarm == null || alarm.isCustomSound) return fallback;
    final name = alarm.soundPath.split('/').last.replaceAll('.wav', '');
    return name.isEmpty ? fallback : name;
  }

  // Android fixes the sound per channel, hence one channel for each sound
  AndroidNotificationDetails _androidAlarmDetails(
    AlarmSetting? alarm, {
    StyleInformation? styleInformation,
  }) {
    final sound = _bundledSoundName(alarm);
    final label = SoundService.presetSounds
        .where((preset) => preset.path.endsWith('$sound.wav'))
        .map((preset) => preset.name)
        .firstOrNull;
    return AndroidNotificationDetails(
      '${_channelId}_$sound',
      label == null ? _channelName : '$_channelName ($label)',
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(sound),
      enableVibration: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
      styleInformation: styleInformation,
    );
  }

  // Synchronize Flutter local scheduled notifications with active alarms
  Future<void> syncNotifications(List<AlarmSetting> alarms) async {
    if (kIsWeb) return;

    final allAlarms = (_provider != null && _provider!.alarms.isNotEmpty)
        ? _provider!.alarms
        : alarms;

    try {
      // 1. Purge all previously scheduled alarm notifications (including legacy random hashCode duplicates)
      try {
        final pending = await _notificationsPlugin.pendingNotificationRequests();
        // Everything that is not a daily alarm must survive the purge
        final keep = <int>{
          _endOfDayNotificationId,
          _ongoingNotificationId,
          _sleepTipNotificationId,
          _smartPacingMiddayId,
          _smartPacingEveningId,
          ..._seriesIds(_endOfDaySeriesId),
          ..._seriesIds(_middaySeriesId),
          ..._seriesIds(_eveningSeriesId),
          for (final alarm in allAlarms)
            if (alarm.isEnabled) _snoozeNotificationId(alarm.id),
        };
        for (final req in pending) {
          if (!keep.contains(req.id)) {
            await _notificationsPlugin.cancel(id: req.id);
          }
        }
      } catch (_) {}

      // 2. Also explicitly cancel deterministic & legacy IDs for all known alarms
      for (final alarm in allAlarms) {
        final detId = _deterministicNotificationId(alarm.id);
        await _notificationsPlugin.cancel(id: detId);
        await cancelAlarmFollowUps(alarm.id);
        await _notificationsPlugin.cancel(id: alarm.id.hashCode);
      }
    } catch (_) {
      // In test or unsupported environments where plugin platform instance isn't registered
      return;
    }

    // Deduplicate alarms by (hour, minute) so identical time slots never fire twice
    final Set<String> scheduledTimeSlots = {};

    for (final alarm in allAlarms) {
      if (alarm.isEnabled) {
        final slotKey = '${alarm.hour}:${alarm.minute}';
        if (!scheduledTimeSlots.add(slotKey)) {
          continue;
        }

        final id = _deterministicNotificationId(alarm.id);
        final title = _t('notif_alarm_title');
        final body = _t('notif_alarm_body').replaceAll('{label}', alarm.label);

        final now = tz.TZDateTime.now(tz.local);
        var scheduledDate = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          alarm.hour,
          alarm.minute,
        );

        // If time has passed today, schedule for tomorrow
        if (scheduledDate.isBefore(now)) {
          scheduledDate = scheduledDate.add(const Duration(days: 1));
        }

        final alarmTitle = _t('notif_alarm_big_title');
        final alarmBody = _t('notif_alarm_big_body');
        final androidDetails = _androidAlarmDetails(
          alarm,
          styleInformation: BigTextStyleInformation(
            alarmBody,
            contentTitle: alarmTitle,
          ),
        );

        final soundFileName = '${_bundledSoundName(alarm)}.wav';

        final darwinDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentBadge: true,
          presentSound: true,
          sound: soundFileName,
          interruptionLevel: InterruptionLevel.timeSensitive,
          categoryIdentifier: 'alarm_category',
        );

        final notificationDetails = NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        );

        try {
          // Schedule daily alarm notification
          await _notificationsPlugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: scheduledDate,
            notificationDetails: notificationDetails,
            androidScheduleMode: AndroidScheduleMode.alarmClock,
            matchDateTimeComponents: DateTimeComponents.time, // Daily repeat
            payload: 'alarm_${alarm.id}',
          );
        } catch (e) {
          try {
            // Fallback to exactAllowWhileIdle if alarmClock fails
            await _notificationsPlugin.zonedSchedule(
              id: id,
              title: title,
              body: body,
              scheduledDate: scheduledDate,
              notificationDetails: notificationDetails,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              matchDateTimeComponents: DateTimeComponents.time,
              payload: 'alarm_${alarm.id}',
            );
          } catch (_) {
            // Fail silently
          }
        }
      }
    }
  }

  // Send End of Day Notification immediately with live values (e.g. while app is open)
  Future<void> sendEndOfDayNotificationNow() async {
    if (kIsWeb || _provider == null) return;
    if (!_provider!.isEndOfDayEnabled) return;

    final consumed = _provider!.todayConsumed;
    final remaining = _provider!.dailyRemainingMl;
    final goal = _provider!.dailyGoal;
    final isEn = _provider!.language == 'en';

    final String title = isEn ? 'End of Day Hydration Summary 🌙💧' : 'Gün Sonu Su Özeti 🌙💧';
    final String body;
    if (isEn) {
      if (consumed == 0) {
        body = 'You haven\'t logged any water today! Your daily goal: $goal ml. Remember to stay hydrated! 💧';
      } else if (remaining <= 0) {
        body = 'Congratulations! 🏆 You reached your $goal ml daily water goal! Great job.';
      } else {
        body = 'Remaining to reach your goal: $remaining ml (Drank: $consumed / $goal ml). Remember to hydrate before bed! 💧';
      }
    } else {
      if (consumed == 0) {
        body = 'Bugün henüz hiç su kaydı girmediniz! Günlük hedefiniz: $goal ml. Vücudunuzu susuz bırakmayın! 💧';
      } else if (remaining <= 0) {
        body = 'Tebrikler! 🏆 Bugün $goal ml su hedefinizi başarıyla tamamladınız! Harika bir iş çıkardınız.';
      } else {
        body = 'Bugün hedefinize ulaşmak için kalan miktar: $remaining ml (İçilen: $consumed / $goal ml). Yatmadan önce su içmeyi unutmayın! 💧';
      }
    }

    final androidDetails = AndroidNotificationDetails(
      _summaryChannelId,
      _summaryChannelName,
      channelDescription: _summaryChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
      ),
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'sound_water_drop.wav',
      interruptionLevel: InterruptionLevel.active,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    try {
      await _notificationsPlugin.show(
        id: _endOfDayNotificationId,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: 'summary_end_of_day',
      );
    } catch (_) {}
  }

  // Schedule daily End of Day Summary Notification
  Future<void> scheduleEndOfDayNotification({
    required bool isEnabled,
    required int hour,
    required int minute,
    required int remainingMl,
    required int consumedMl,
    required int dailyGoalMl,
  }) async {
    if (kIsWeb) return;

    // Always cancel existing end-of-day notification first
    try {
      await _notificationsPlugin.cancel(id: _endOfDayNotificationId);
    } catch (_) {}
    await _cancelSeries(_endOfDaySeriesId);

    if (!isEnabled) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // If time has passed today, schedule for tomorrow
    final bool isScheduledForTomorrow = scheduledDate.isBefore(now);
    if (isScheduledForTomorrow) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    // CRITICAL FIX: When scheduling for tomorrow, today's water numbers must not be baked into tomorrow's summary!
    // At the start of tomorrow, consumed is 0 and remaining is the full daily goal.
    // When the user drinks water tomorrow, this notification is dynamically rescheduled with live numbers.
    final int effectiveConsumed = isScheduledForTomorrow ? 0 : consumedMl;
    final int effectiveRemaining = isScheduledForTomorrow ? dailyGoalMl : remainingMl;
    final bool isEn = (_provider?.language ?? 'tr') == 'en';

    final String title = isEn ? 'End of Day Hydration Summary 🌙💧' : 'Gün Sonu Su Özeti 🌙💧';
    final String body;
    if (isEn) {
      if (effectiveConsumed == 0) {
        body = 'You haven\'t logged any water today! Your daily goal: $dailyGoalMl ml. Remember to stay hydrated! 💧';
      } else if (effectiveRemaining <= 0) {
        body = 'Congratulations! 🏆 You reached your $dailyGoalMl ml daily water goal! Great job.';
      } else {
        body = 'Remaining to reach your goal: $effectiveRemaining ml (Drank: $effectiveConsumed / $dailyGoalMl ml). Remember to hydrate before bed! 💧';
      }
    } else {
      if (effectiveConsumed == 0) {
        body = 'Bugün henüz hiç su kaydı girmediniz! Günlük hedefiniz: $dailyGoalMl ml. Vücudunuzu susuz bırakmayın! 💧';
      } else if (effectiveRemaining <= 0) {
        body = 'Tebrikler! 🏆 Bugün $dailyGoalMl ml su hedefinizi başarıyla tamamladınız! Harika bir iş çıkardınız.';
      } else {
        body = 'Bugün hedefinize ulaşmak için kalan miktar: $effectiveRemaining ml (İçilen: $effectiveConsumed / $dailyGoalMl ml). Yatmadan önce su içmeyi unutmayın! 💧';
      }
    }

    final androidDetails = AndroidNotificationDetails(
      _summaryChannelId,
      _summaryChannelName,
      channelDescription: _summaryChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
      ),
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'sound_water_drop.wav',
      interruptionLevel: InterruptionLevel.active,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    // CRITICAL: matchDateTimeComponents must NOT be DateTimeComponents.time!
    // Dynamic metric notifications must be scheduled one-shot so stale numbers don't repeat across days.
    try {
      await _notificationsPlugin.zonedSchedule(
        id: _endOfDayNotificationId,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'summary_end_of_day',
      );
    } catch (_) {
      try {
        await _notificationsPlugin.zonedSchedule(
          id: _endOfDayNotificationId,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'summary_end_of_day',
        );
      } catch (_) {}
    }

    await _scheduleSeries(
      seriesId: _endOfDaySeriesId,
      firstDate: scheduledDate,
      title: title,
      body: isEn
          ? 'How is your water today? Your daily goal is $dailyGoalMl ml. 💧'
          : 'Bugün su durumun nasıl? Günlük hedefin $dailyGoalMl ml. 💧',
      details: notificationDetails,
      payload: 'summary_end_of_day',
    );
  }

  Future<void> _cancelSeries(int seriesId) async {
    for (final id in _seriesIds(seriesId)) {
      try {
        await _notificationsPlugin.cancel(id: id);
      } catch (_) {}
    }
  }

  // The days after [firstDate], with text that holds whatever was logged
  Future<void> _scheduleSeries({
    required int seriesId,
    required tz.TZDateTime firstDate,
    required String title,
    required String body,
    required NotificationDetails details,
    required String payload,
  }) async {
    for (var day = 1; day < _reminderDaysAhead; day++) {
      try {
        await _notificationsPlugin.zonedSchedule(
          id: seriesId + day,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime(
            tz.local,
            firstDate.year,
            firstDate.month,
            firstDate.day + day,
            firstDate.hour,
            firstDate.minute,
          ),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
      } catch (_) {}
    }
  }

  // Schedule smart adaptive pacing reminders based on daytime progress
  Future<void> scheduleSmartPacingNotifications({
    required bool isEnabled,
    required int consumedMl,
    required int dailyGoalMl,
  }) async {
    if (kIsWeb) return;

    try {
      await _notificationsPlugin.cancel(id: _smartPacingMiddayId);
      await _notificationsPlugin.cancel(id: _smartPacingEveningId);
    } catch (_) {}
    await _cancelSeries(_middaySeriesId);
    await _cancelSeries(_eveningSeriesId);

    if (!isEnabled) return;

    final now = tz.TZDateTime.now(tz.local);
    final percent = dailyGoalMl > 0 ? ((consumedMl * 100) / dailyGoalMl).round() : 0;
    final isEn = (_provider?.language ?? 'tr') == 'en';

    // Goal already met: today's two nudges are skipped, the queue starts tomorrow
    final bool goalMet = dailyGoalMl > 0 && consumedMl >= dailyGoalMl;

    // Slot 1: Midday Pacing (14:00)
    var middayDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, 14, 0);
    final bool isMiddayTomorrow = goalMet || middayDate.isBefore(now);
    if (isMiddayTomorrow) {
      middayDate = middayDate.add(const Duration(days: 1));
    }

    // Slot 2: Evening Pacing (18:30)
    var eveningDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, 18, 30);
    final bool isEveningTomorrow = goalMet || eveningDate.isBefore(now);
    if (isEveningTomorrow) {
      eveningDate = eveningDate.add(const Duration(days: 1));
    }

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'sound_water_drop.wav',
    );

    final String middayTitle = isEn ? '💧 Midday Hydration Check' : '💧 Gün Ortası Hidrasyon Kontrolü';
    final String middayBody;
    if (isEn) {
      middayBody = isMiddayTomorrow
          ? 'Midday is here! Take a fresh glass of water to keep your energy high and stay hydrated! 🧊'
          : 'It is 14:00! You have reached $percent% of your daily goal. Grab a glass of water to keep your energy high! 🧊';
    } else {
      middayBody = isMiddayTomorrow
          ? 'Günün ortası geldi! Enerjini yüksek tutmak ve susuz kalmamak için bir bardak taze su al! 🧊'
          : 'Saat 14:00 oldu! Günlük hedefin %$percent seviyesinde. Öğleden sonraki enerjini yüksek tutmak için bir bardak taze su al! 🧊';
    }

    final middayDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _tipsChannelId,
        _tipsChannelName,
        channelDescription: _tipsChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(
          middayBody,
          contentTitle: middayTitle,
        ),
      ),
      iOS: darwinDetails,
    );

    final String eveningTitle = isEn ? '⏰ Pre-Evening Water Time' : '⏰ Akşam Öncesi Su Zamanı';
    final String eveningBody;
    if (isEn) {
      eveningBody = isEveningTomorrow
          ? 'Evening is approaching! Don\'t forget to drink water and complete your daily target for restful sleep! 💧'
          : 'The day is wrapping up and you are at $percent% of your goal. Hydrate well before your evening rest! 💧';
    } else {
      eveningBody = isEveningTomorrow
          ? 'Akşam yaklaşıyor! Günlük hedefini tamamlamak ve rahat uyumak için su içmeyi unutma! 💧'
          : "Günün bitmesine az kaldı ve hedefin %$percent'inde. Akşam rahat uyumak ve susuz kalmamak için hedefini tamamlamaya başla! 💧";
    }

    final eveningDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _tipsChannelId,
        _tipsChannelName,
        channelDescription: _tipsChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(
          eveningBody,
          contentTitle: eveningTitle,
        ),
      ),
      iOS: darwinDetails,
    );

    // CRITICAL: Do NOT use matchDateTimeComponents: DateTimeComponents.time here!
    // Pacing reminders must be one-shot and dynamically updated whenever the user logs water.
    try {
      await _notificationsPlugin.zonedSchedule(
        id: _smartPacingMiddayId,
        title: middayTitle,
        body: middayBody,
        scheduledDate: middayDate,
        notificationDetails: middayDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'smart_pacing_midday',
      );

      await _notificationsPlugin.zonedSchedule(
        id: _smartPacingEveningId,
        title: eveningTitle,
        body: eveningBody,
        scheduledDate: eveningDate,
        notificationDetails: eveningDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'smart_pacing_evening',
      );
    } catch (_) {}

    // Generic texts: the ones above may quote today's percentage
    NotificationDetails seriesDetails(String title, String body) =>
        NotificationDetails(
          android: AndroidNotificationDetails(
            _tipsChannelId,
            _tipsChannelName,
            channelDescription: _tipsChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
            styleInformation: BigTextStyleInformation(body, contentTitle: title),
          ),
          iOS: darwinDetails,
        );

    final middaySeriesBody = isEn
        ? 'Midday is here! Take a fresh glass of water to keep your energy high! 🧊'
        : 'Günün ortası geldi! Enerjini yüksek tutmak için bir bardak taze su al! 🧊';
    final eveningSeriesBody = isEn
        ? 'Evening is approaching! Don\'t forget to complete your daily water target. 💧'
        : 'Akşam yaklaşıyor! Günlük su hedefini tamamlamayı unutma! 💧';

    await _scheduleSeries(
      seriesId: _middaySeriesId,
      firstDate: middayDate,
      title: middayTitle,
      body: middaySeriesBody,
      details: seriesDetails(middayTitle, middaySeriesBody),
      payload: 'smart_pacing_midday',
    );
    await _scheduleSeries(
      seriesId: _eveningSeriesId,
      firstDate: eveningDate,
      title: eveningTitle,
      body: eveningSeriesBody,
      details: seriesDetails(eveningTitle, eveningSeriesBody),
      payload: 'smart_pacing_evening',
    );
  }

  // Schedule a test alarm with delay to test lockscreen / background wakeup
  Future<void> scheduleTestAlarm(Duration delay) async {
    if (kIsWeb) return;

    final scheduledDate = tz.TZDateTime.now(tz.local).add(delay);
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'sound_water_drop.wav',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    try {
      await _notificationsPlugin.zonedSchedule(
        id: 999,
        title: _t('notif_alarm_title'),
        body: _t('notif_test_body'),
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        payload: 'alarm_test_id',
      );
    } catch (_) {
      try {
        await _notificationsPlugin.zonedSchedule(
          id: 999,
          title: _t('notif_alarm_title'),
          body: _t('notif_test_body'),
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: 'alarm_test_id',
        );
      } catch (_) {
        await postTestNotification();
      }
    }
  }

  // Helper to post a direct test notification
  Future<void> postTestNotification() async {
    if (kIsWeb) return;

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
    );

    const DarwinNotificationDetails darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'sound_water_drop.wav',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _notificationsPlugin.show(
      id: 999,
      title: _t('notif_test_title'),
      body: _t('notif_test_body'),
      notificationDetails: details,
      payload: 'alarm_test_id',
    );
  }

  // Send Sleep & Water tip notification directly to phone notification shade (not full screen)
  Future<bool> sendSleepTipNotification({int? consumedMl, int? remainingMl, int? dailyGoalMl}) async {
    if (kIsWeb) return true;

    bool hasPerm = await checkPermissionStatus();
    if (!hasPerm) {
      hasPerm = await requestPermission();
    }
    if (!hasPerm) {
      await openNotificationSettings();
      return false;
    }

    final consumed = consumedMl ?? _provider?.todayConsumed ?? 0;
    final remaining = remainingMl ?? _provider?.dailyRemainingMl ?? 0;
    final goal = dailyGoalMl ?? _provider?.dailyGoal ?? 2200;
    final isEn = (_provider?.language ?? 'tr') == 'en';

    final String body;
    if (isEn) {
      if (consumed == 0) {
        body = 'You haven\'t logged any water today! Your target is $goal ml. Remember to hydrate before bed for quality sleep. 🌙💤';
      } else if (remaining <= 0) {
        body = 'Congratulations! 🏆 You reached your $goal ml goal today! Avoid excess fluids right before sleep for restful rest. 🌙💤';
      } else {
        body = 'You drank $consumed ml water today ($remaining ml remaining). Remember to get enough hydration before bedtime! 🌙💧';
      }
    } else {
      if (consumed == 0) {
        body = 'Bugün henüz hiç su kaydetmediniz! Hedefiniz: $goal ml. Kaliteli bir uyku için yatmadan önce su almayı unutmayın. 🌙💤';
      } else if (remaining <= 0) {
        body = 'Tebrikler! 🏆 Bugün $goal ml hedefinizi tamamladınız! Gece rahat uyumak için yatmadan hemen önce aşırı sıvı tüketmeyin. 🌙💤';
      } else {
        body = 'Bugün $consumed ml su içtiniz ($remaining ml kaldı). Kaliteli bir uyku için yatmadan önce ihtiyacınız kadar su almayı unutmayın! 🌙💧';
      }
    }

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      _tipsChannelId,
      _tipsChannelName,
      channelDescription: _tipsChannelDesc,
      icon: '@mipmap/ic_launcher',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: false,
      styleInformation: BigTextStyleInformation(body),
    );

    const DarwinNotificationDetails darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: true,
      presentSound: true,
      sound: 'sound_water_drop.wav',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    try {
      await _notificationsPlugin.show(
        id: _sleepTipNotificationId,
        title: isEn ? 'Healthy Sleep & Water Tip 🌙💤' : 'Sağlıklı Uyku ve Su İpucu 🌙💤',
        body: body,
        notificationDetails: details,
        payload: 'sleep_tip_notification',
      );
      return true;
    } catch (e) {
      debugPrint('sendSleepTipNotification error: $e');
      return false;
    }
  }

  // Check if system notifications are enabled
  Future<bool> checkPermissionStatus() async {
    if (kIsWeb) return true;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final status = await _notificationsPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.areNotificationsEnabled();
        return status ?? false;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final status = await _notificationsPlugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.checkPermissions();
        return status?.isEnabled ?? true;
      }
    } catch (_) {
      return true;
    }
    return true;
  }

  // Request notifications permission from the user
  Future<bool> requestPermission() async {
    if (kIsWeb) return true;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        final notifStatus = await androidImpl?.requestNotificationsPermission();
        await androidImpl?.requestExactAlarmsPermission();
        // Android 14+ needs a separate grant for the full-screen alarm
        await androidImpl?.requestFullScreenIntentPermission();
        return notifStatus ?? false;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        final notifStatus = await iosImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return notifStatus ?? false;
      }
    } catch (_) {
      return true;
    }
    return true;
  }

  // Open OS Notification Settings page when permission was previously denied
  Future<void> openNotificationSettings() async {
    if (kIsWeb) return;
    try {
      const channel = MethodChannel('com.antigravity.hydroReminder/alarm_haptics');
      await channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  // Open Apple Shortcuts App directly (shortcuts://)
  Future<void> openShortcutsApp() async {
    if (kIsWeb) return;
    try {
      const channel = MethodChannel('com.antigravity.hydroReminder/alarm_haptics');
      await channel.invokeMethod('openShortcutsApp');
    } catch (_) {}
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (kIsWeb) return;
    try {
      await _notificationsPlugin.cancelAll();
    } catch (_) {}
  }

  // Cancel single alarm by ID
  Future<void> cancelAlarm(dynamic id) async {
    if (kIsWeb) return;
    try {
      await _notificationsPlugin.cancel(id: _deterministicNotificationId(id));
      await _notificationsPlugin.cancel(id: id.hashCode);
      await cancelAlarmFollowUps(id);
      await cancelSnooze(id);
    } catch (_) {}
  }

  // Schedule single alarm
  Future<void> scheduleAlarm(AlarmSetting alarm) async {
    if (kIsWeb) return;
    await syncNotifications([alarm]);
  }

  // Reschedule all alarms
  Future<void> rescheduleAllAlarms(List<AlarmSetting> alarms) async {
    if (kIsWeb) return;
    await syncNotifications(alarms);
  }

  // Show or Update Ongoing Live Hydration Panel Notification / iOS Live Activity
  Future<void> updateOngoingProgressNotification({
    required bool isEnabled,
    required int todayConsumed,
    required int dailyGoal,
    required int percentage,
    required int preset1,
    required int preset2,
    required int preset3,
    int streakDays = 0,
    String mascotType = 'cat',
    String mascotEmoji = '💧',
    String mascotTitle = 'HydroSoft',
    String mascotSubtitle = 'Bugün düzenli su içmeyi unutma!',
    String widgetTheme = 'ocean',
  }) async {
    if (kIsWeb) return;
    if (!isEnabled) {
      await cancelOngoingNotification();
      if (Platform.isIOS) {
        await WidgetService().endLiveActivity();
      }
      return;
    }

    // On iOS: Dismiss any stale dull standard banner and run ActivityKit Live Activity
    if (Platform.isIOS) {
      try {
        await _notificationsPlugin.cancel(id: _ongoingNotificationId);
      } catch (_) {}

      final safeGoal = dailyGoal > 0 ? dailyGoal : 2500;
      final percentClamped = percentage.clamp(0, 100);
      final remaining = (safeGoal - todayConsumed).clamp(0, safeGoal);

      await WidgetService().syncLiveActivity(
        todayConsumed: todayConsumed,
        dailyGoal: safeGoal,
        dailyRemaining: remaining,
        percentage: percentClamped,
        streakDays: streakDays,
        mascotType: mascotType,
        mascotEmoji: mascotEmoji,
        mascotTitle: mascotTitle,
        mascotSubtitle: mascotSubtitle,
        widgetTheme: widgetTheme,
      );
      return;
    }

    // On Android: Keep showing rich ongoing notification drawer card with action buttons
    try {
      final safeGoal = dailyGoal > 0 ? dailyGoal : 2500;
      final percentClamped = percentage.clamp(0, 100);
      final remaining = (safeGoal - todayConsumed).clamp(0, safeGoal);
      final status = WaterProvider.getHydrationStatus(percentage / 100.0);
      final statusEmoji = status['emoji'] ?? '💧';
      final p1Emoji = WaterProvider.getPresetMeta(preset1)['emoji'] ?? '🥛';
      final p2Emoji = WaterProvider.getPresetMeta(preset2)['emoji'] ?? '🥤';
      final p3Emoji = WaterProvider.getPresetMeta(preset3)['emoji'] ?? '🫙';

      final androidDetails = AndroidNotificationDetails(
        _ongoingChannelId,
        _ongoingChannelName,
        channelDescription: _ongoingChannelDesc,
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        showProgress: true,
        maxProgress: safeGoal,
        progress: todayConsumed.clamp(0, safeGoal),
        showWhen: false,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            'action_log_$preset1',
            '$p1Emoji +$preset1 ml',
            showsUserInterface: true,
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            'action_log_$preset2',
            '$p2Emoji +$preset2 ml',
            showsUserInterface: true,
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            'action_log_$preset3',
            '$p3Emoji +$preset3 ml',
            showsUserInterface: true,
            cancelNotification: false,
          ),
        ],
      );

      final notificationDetails = NotificationDetails(android: androidDetails);

      final isEn = (_provider?.language ?? 'tr') == 'en';
      final panelTitle = isEn
          ? '$statusEmoji HydroSoft • Goal: $safeGoal ml ($percentClamped%)'
          : '$statusEmoji HydroSoft • Hedef: $safeGoal ml (%$percentClamped)';
      final panelBody = isEn
          ? 'Today: $todayConsumed ml  |  Remaining: $remaining ml'
          : 'Bugün: $todayConsumed ml  |  Kalan: $remaining ml';

      await _notificationsPlugin.show(
        id: _ongoingNotificationId,
        title: panelTitle,
        body: panelBody,
        notificationDetails: notificationDetails,
        payload: 'ongoing_panel',
      );
    } catch (e) {
      debugPrint('Error updating ongoing notification: $e');
    }
  }

  // Cancel Ongoing Live Notification & Live Activity
  Future<void> cancelOngoingNotification() async {
    if (kIsWeb) return;
    try {
      await _notificationsPlugin.cancel(id: _ongoingNotificationId);
    } catch (_) {}
    if (Platform.isIOS) {
      try {
        await WidgetService().endLiveActivity();
      } catch (_) {}
    }
  }
}
