import 'package:permission_handler/permission_handler.dart';

class BluetoothService {
  static Future<void> requestPermissions() async {
    print('requesting Bluetooth permissions...');

    final bluetoothStatus = await Permission.bluetooth.status;
    final bluetoothServiceStatus = await Permission.bluetooth.serviceStatus;

    print('Bluetooth status: $bluetoothStatus');
    print('Bluetooth service status: $bluetoothServiceStatus');

    final bluetoothShouldShowRationale =
        await Permission.bluetooth.shouldShowRequestRationale;
    print('Bluetooth should show rationale: $bluetoothShouldShowRationale');

    final bluetoothAdvertise = await Permission.bluetoothAdvertise.status;
    final bluetoothScan = await Permission.bluetoothScan.status;
    final bluetoothConnect = await Permission.bluetoothConnect.status;

    print('Bluetooth advertise status: $bluetoothAdvertise');
    print('Bluetooth scan status: $bluetoothScan');
    print('Bluetooth connect status: $bluetoothConnect');

    if (bluetoothStatus.isDenied) {
      final newStatuses = await [
        Permission.bluetoothAdvertise,
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();
      print('Bluetooth permission request new status: $newStatuses');
    } else if (bluetoothStatus.isPermanentlyDenied) {
      print('Bluetooth permission is permanently denied.');
      final result = await openAppSettings();

      if (result) {
        print('Opened app settings successfully.');
      } else {
        print('Failed to open app settings.');
      }
    } else if (bluetoothStatus.isRestricted) {
      print('Bluetooth permission is restricted.');
    } else if (bluetoothStatus.isLimited) {
      print('Bluetooth permission is limited.');
    } else if (bluetoothStatus.isGranted) {
      print('Bluetooth permission is granted.');
    }
  }
}
