import 'package:flutter/material.dart';
import 'package:flutter_foreground_service/bluetooth_service.dart';
import 'package:flutter_foreground_service/foreground_service.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

void main() {
  FlutterForegroundTask.initCommunicationPort();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  void initState() {
    super.initState();

    ForegroundService.refreshStatus();

    // Add a callback to receive data sent from the TaskHandler.
    FlutterForegroundTask.addTaskDataCallback(
      ForegroundService.onReceiveTaskData,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestPermissions();
    });
  }

  void _requestPermissions() async {
    // Request permissions and initialize the service.
    await ForegroundService.requestPermissions();
    ForegroundService.initService();

    // Request Bluetooth permissions.
    await BluetoothService.requestPermissions();
  }

  @override
  void dispose() {
    // Remove a callback to receive data sent from the TaskHandler.
    FlutterForegroundTask.removeTaskDataCallback(
      ForegroundService.onReceiveTaskData,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 20,
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: ForegroundService.isServiceRunning,
              builder: (context, value, child) {
                return Card.outlined(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Service status: ${value ? 'running' : 'stopped'}',
                      style: TextStyle(
                        fontSize:
                            Theme.of(context).textTheme.titleLarge?.fontSize ??
                            16,
                      ),
                    ),
                  ),
                );
              },
            ),

            ElevatedButton(
              onPressed: () {
                ForegroundService.startService();
              },
              child: Text('Start foreground service'),
            ),
            ElevatedButton(
              onPressed: () {
                ForegroundService.stopService();
              },
              child: Text('Stop foreground service'),
            ),
            ElevatedButton(
              onPressed: () {
                ForegroundService.updateService();
              },
              child: Text('Update foreground service'),
            ),
          ],
        ),
      ),
    );
  }
}
