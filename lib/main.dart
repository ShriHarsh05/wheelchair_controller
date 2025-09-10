
import 'package:flutter/material.dart';
import 'package:wheelchair/screens/find_device_screen.dart'; // This line is commented out
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESP32 Wheelchair Control',
      theme: ThemeData.dark(),
      // It MUST be this to prevent the crash
      home: const FindDevicesScreen(),
    );
  }
}