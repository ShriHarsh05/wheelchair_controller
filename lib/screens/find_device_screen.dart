import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wheelchair/screens/control_screen.dart';

class FindDevicesScreen extends StatefulWidget {
  const FindDevicesScreen({super.key});

  @override
  State<FindDevicesScreen> createState() => _FindDevicesScreenState();
}

class _FindDevicesScreenState extends State<FindDevicesScreen> {
  @override
  void initState() {
    super.initState();
    _requestPermissionsAndScan();
  }

  Future<void> _requestPermissionsAndScan() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find ESP32 Device')),
      body: StreamBuilder<List<ScanResult>>(
        stream: FlutterBluePlus.scanResults,
        initialData: const [],
        builder: (c, snapshot) {
          var results = snapshot.data!; // Shows all found devices
          return ListView.builder(
            itemCount: results.length,
            itemBuilder: (context, index) {
              ScanResult r = results[index];
              String deviceName = r.device.platformName.isNotEmpty 
                  ? r.device.platformName 
                  : "Unknown Device";
              return ListTile(
                title: Text(deviceName),
                subtitle: Text(r.device.remoteId.toString()),
                onTap: () async {
                  try {
                    await FlutterBluePlus.stopScan();
                    await r.device.connect();
                  }
                  catch (e) {
                    print("Connection Failed: $e");
                    return; // Don't navigate if connection fails
                  }
                  if (context.mounted)
                  {
                    Navigator.of(context).push(MaterialPageRoute(builder: (context) {
                      return ControlScreen(device: r.device);
                    }));
                  }
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _requestPermissionsAndScan,
        child: const Icon(Icons.search),
      ),
    );
  }
}