import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_service/task_handler.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The callback function should always be a top-level function.
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(ForegroundServiceTaskHandler());
}

class ForegroundService {
  static const String END_TIME_MS = 'endTimeMs';

  static final SharedPreferencesAsync prefs = SharedPreferencesAsync();

  static final ValueNotifier<bool> isServiceRunning = ValueNotifier(false);

  static Future<void> refreshStatus() async {
    isServiceRunning.value = await FlutterForegroundTask.isRunningService;
  }

  static void onReceiveTaskData(Object data) {
    print('onReceiveData: $data');

    if (data is! Map) return;

    switch (data['action']) {
      case 'addTime':
        sendSignalToAddExtraTime();
        break;

      case 'stop':
        stopService();
        break;
    }
  }

  static Future<void> requestPermissions() async {
    print('requesting permissions...');

    // Android 13+, you need to allow notification permission to display foreground service notification.
    //
    // iOS: If you need notification, ask for permission.
    final NotificationPermission notificationPermission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (notificationPermission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    if (Platform.isAndroid) {
      // Android 12+, there are restrictions on starting a foreground service.
      //
      // To restart the service on device reboot or unexpected problem, you need to allow below permission.
      if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
        // This function requires `android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` permission.
        await FlutterForegroundTask.requestIgnoreBatteryOptimization();
      }

      // Use this utility only if you provide services that require long-term survival,
      // such as exact alarm service, healthcare service, or Bluetooth communication.
      //
      // This utility requires the "android.permission.SCHEDULE_EXACT_ALARM" permission.
      // Using this permission may make app distribution difficult due to Google policy.
      // if (!await FlutterForegroundTask.canScheduleExactAlarms) {
      // When you call this function, will be gone to the settings page.
      // So you need to explain to the user why set it.
      //   await FlutterForegroundTask.openAlarmsAndRemindersSettings();
      // }
    }
  }

  static void initService() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'foreground_service',
        channelName: 'Foreground Service Notification',
        channelDescription:
            'This notification appears when the foreground service is running.',
        channelImportance: NotificationChannelImportance.DEFAULT,
        priority: NotificationPriority.DEFAULT,
        onlyAlertOnce: false,
        visibility: NotificationVisibility.VISIBILITY_PUBLIC,
        showWhen: true,
        showBadge: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(1000),
        autoRunOnBoot: true,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  static Future<ServiceRequestResult> startService() async {
    ServiceRequestResult result;

    const Duration runtime = Duration(seconds: 10);
    final DateTime endTime = DateTime.now().add(runtime);
    await prefs.setInt(END_TIME_MS, endTime.millisecondsSinceEpoch);

    if (await FlutterForegroundTask.isRunningService) {
      print('restarting service...');

      result = await FlutterForegroundTask.restartService();
    } else {
      print('starting service...');

      result = await FlutterForegroundTask.startService(
        // You can manually specify the foregroundServiceType for the service
        // to be started, as shown in the comment below.
        // serviceTypes: [
        //   ForegroundServiceTypes.dataSync,
        //   ForegroundServiceTypes.remoteMessaging,
        // ],
        serviceId: 256,
        notificationTitle: 'Foreground Service is running',
        notificationText: 'Service will stop in ${runtime.inSeconds} seconds',
        notificationIcon: null,
        notificationButtons: [
          const NotificationButton(id: 'addTime', text: 'Add 10s'),
          const NotificationButton(id: 'stop', text: 'Stop now'),
        ],
        notificationInitialRoute: '/',
        callback: startCallback,
      );
    }

    refreshStatus();
    return result;
  }

  static Future<ServiceRequestResult> stopService() async {
    print('stopping service...');

    ServiceRequestResult result = await FlutterForegroundTask.stopService();

    refreshStatus();
    return result;
  }

  static Future<ServiceRequestResult> updateService() async {
    print('updating service...');

    ServiceRequestResult result = await FlutterForegroundTask.updateService();

    refreshStatus();
    return result;
  }

  static void sendSignalToAddExtraTime([int seconds = 10]) {
    FlutterForegroundTask.sendDataToTask({
      'action': 'addTime',
      'seconds': seconds,
    });
  }
}
