import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ForegroundServiceTaskHandler extends TaskHandler {
  static const String END_TIME_MS = 'endTimeMs';

  final SharedPreferencesAsync prefs = SharedPreferencesAsync();

  DateTime? _endTime;
  bool hasNotificationBeenDismissed = false;

  void _updateNotification() {
    if (_endTime == null || hasNotificationBeenDismissed) return;
    final remaining = _endTime!.difference(DateTime.now());
    final m = remaining.inMinutes;
    final s = remaining.inSeconds % 60;

    FlutterForegroundTask.updateService(
      notificationText: 'Stops in ${m}m ${s.toString().padLeft(2, '0')}s',
    );
  }

  // Called when the task is started.
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    print('onStart(starter: ${starter.name})');

    final int? endTimeMs = await prefs.getInt(END_TIME_MS);

    if (endTimeMs != null) {
      _endTime = DateTime.fromMillisecondsSinceEpoch(endTimeMs);
      hasNotificationBeenDismissed = false;
    }

    _updateNotification();
  }

  // Called based on the eventAction set in ForegroundTaskOptions.
  @override
  void onRepeatEvent(DateTime timestamp) {
    print('onRepeatEvent: ${timestamp.toString()}');

    // If the end time has been reached, stop the service
    if (_endTime != null && timestamp.isAfter(_endTime!)) {
      print('Stopping service...');
      _sendSignalToStopService();
    }

    // Either way, update the notification with the remaining time
    _updateNotification();
  }

  // Called when the task is destroyed.
  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    print('onDestroy(isTimeout: $isTimeout)');
  }

  // Called when data is sent using `FlutterForegroundTask.sendDataToTask`.
  @override
  Future<void> onReceiveData(Object data) async {
    print('onReceiveData: $data');

    if (data is! Map) return;

    switch (data['action']) {
      case 'addTime':
        final int extraSeconds = data['seconds'];

        print('Adding 10 extra seconds...');
        await _addExtraTime(extraSeconds);
        break;
      case 'stop':
        print('Terminating service early...');
        _sendSignalToStopService();
        break;
    }
  }

  // Called when the notification button is pressed.
  @override
  void onNotificationButtonPressed(String id) {
    print('onNotificationButtonPressed: $id');

    FlutterForegroundTask.sendDataToMain({'action': id});
  }

  // Called when the notification itself is pressed.
  @override
  void onNotificationPressed() {
    print('onNotificationPressed');
  }

  // Called when the notification itself is dismissed.
  @override
  void onNotificationDismissed() {
    print('onNotificationDismissed');
    hasNotificationBeenDismissed = true;
  }

  Future<void> _addExtraTime(int extraSeconds) async {
    _endTime = (_endTime ?? DateTime.now()).add(
      Duration(seconds: extraSeconds),
    );

    await prefs.setInt(END_TIME_MS, _endTime!.millisecondsSinceEpoch);
    _updateNotification();
  }

  void _sendSignalToStopService() {
    FlutterForegroundTask.sendDataToMain({'action': 'stop'});
  }
}
