import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

// UUIDs are now the only constants needed here
const String serviceUUID = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";
const String characteristicUUID = "beb5483e-36e1-4688-b7f5-ea07361b26a8";

class ControlScreen extends StatefulWidget {
  final BluetoothDevice device;
  const ControlScreen({super.key, required this.device});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}
class _ControlScreenState extends State<ControlScreen> {
  BluetoothCharacteristic? _writeCharacteristic;
  String _lastCommand = "";

  bool _isPowerOn = false;
  int _speedLevel = 3;
  final int _maxSpeed = 5;
  final int _minSpeed = 1;

  @override
  void initState() {
    super.initState();
    discoverServices();
  }

  void discoverServices() async {
    if (widget.device.remoteId.toString() == '00:00:00:00:00:00') {
      return;
    }

    List<BluetoothService> services = await widget.device.discoverServices();
    for (var service in services) {
      if (service.uuid.toString() == serviceUUID) {
        for (var characteristic in service.characteristics) {
          if (characteristic.uuid.toString() == characteristicUUID) {
            setState(() {
              _writeCharacteristic = characteristic;
            });
            sendCommand("V$_speedLevel");
            return;
          }
        }
      }
    }
  }

  void sendCommand(String command) {
    if (_writeCharacteristic != null) {
      if (command == 'H' || command == 'Q') {
         _writeCharacteristic!.write(utf8.encode(command), withoutResponse: true);
         return;
      }
      if (command != _lastCommand) {
        _writeCharacteristic!.write(utf8.encode(command), withoutResponse: true);
        _lastCommand = command;
      }
    }
  }

  // Joystick listener is removed

  void _changeSpeed(int delta) {
    int newSpeed = _speedLevel + delta;
    if (newSpeed >= _minSpeed && newSpeed <= _maxSpeed) {
      setState(() {
        _speedLevel = newSpeed;
      });
      sendCommand("V$_speedLevel");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.platformName.isNotEmpty ? widget.device.platformName : "Controller"),
        actions: [
          StreamBuilder<BluetoothConnectionState>(
            stream: widget.device.connectionState,
            initialData: BluetoothConnectionState.disconnected,
            builder: (c, snapshot) {
              String text = snapshot.data.toString().split('.').last.toUpperCase();
              IconData icon = snapshot.data == BluetoothConnectionState.connected
                  ? Icons.bluetooth_connected
                  : Icons.bluetooth_disabled;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(children: [Icon(icon), const SizedBox(width: 8), Text(text)]),
              );
            },
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // --- NEW D-PAD LAYOUT ---
            AbsorbPointer(
              absorbing: !_isPowerOn,
              child: Opacity(
                opacity: _isPowerOn ? 1.0 : 0.4,
                child: Column(
                  children: [
                    ControlButton(icon: Icons.arrow_upward, command: "F", sendCommand: sendCommand),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ControlButton(icon: Icons.arrow_back, command: "L", sendCommand: sendCommand),
                        const SizedBox(width: 80), // Spacer
                        ControlButton(icon: Icons.arrow_forward, command: "R", sendCommand: sendCommand),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ControlButton(icon: Icons.arrow_downward, command: "B", sendCommand: sendCommand),
                  ],
                ),
              ),
            ),
            
            Text(
              _isPowerOn ? "SPEED: $_speedLevel" : "POWER OFF",
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  iconSize: 60,
                  color: _isPowerOn ? Colors.white : Colors.grey,
                  onPressed: _isPowerOn ? () => _changeSpeed(-1) : null,
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.power_settings_new),
                      iconSize: 70,
                      color: _isPowerOn ? Colors.greenAccent : Colors.redAccent,
                      onPressed: () {
                        setState(() {
                          _isPowerOn = !_isPowerOn;
                          if (!_isPowerOn) {
                            sendCommand('S');
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTapDown: (_) {
                        if (_isPowerOn) sendCommand('H');
                      },
                      onTapUp: (_) {
                        if (_isPowerOn) sendCommand('Q');
                      },
                      onTapCancel: () {
                        if (_isPowerOn) sendCommand('Q');
                      },
                      child: Icon(
                        Icons.volume_up,
                        size: 60,
                        color: _isPowerOn ? Colors.amber : Colors.grey,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  iconSize: 60,
                  color: _isPowerOn ? Colors.white : Colors.grey,
                  onPressed: _isPowerOn ? () => _changeSpeed(1) : null,
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// --- NEW REUSABLE WIDGET FOR CONTROL BUTTONS ---
class ControlButton extends StatelessWidget {
  final IconData icon;
  final String command;
  final Function(String) sendCommand;

  const ControlButton({
    super.key,
    required this.icon,
    required this.command,
    required this.sendCommand,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => sendCommand(command),
      onTapUp: (_) => sendCommand('S'),
      onTapCancel: () => sendCommand('S'),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.blueGrey[700],
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 40),
      ),
    );
  }
}
//Older code is below
// import 'dart:convert';
// import 'dart:math'; // ADDED: For joystick calculations
// import 'package:flutter/material.dart';
// import 'package:flutter_blue_plus/flutter_blue_plus.dart';
// import 'package:flutter_joystick/flutter_joystick.dart';

// // The UUIDs we defined in the ESP32 code
// const String serviceUUID = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";
// const String characteristicUUID = "beb5483e-36e1-4688-b7f5-ea07361b26a8";

// class ControlScreen extends StatefulWidget {
//   final BluetoothDevice device;
//   const ControlScreen({super.key, required this.device});

//   @override
//   State<ControlScreen> createState() => _ControlScreenState();
// }
// class _ControlScreenState extends State<ControlScreen> {
//   BluetoothCharacteristic? _writeCharacteristic;
//   String _lastCommand = "";

//   bool _isPowerOn = false;
//   int _speedLevel = 3;
//   final int _maxSpeed = 5;
//   final int _minSpeed = 1;

//   @override
//   void initState() {
//     super.initState();
//     discoverServices();
//   }

//   void discoverServices() async {
//     if (widget.device.remoteId.toString() == '00:00:00:00:00:00') {
//       return;
//     }

//     List<BluetoothService> services = await widget.device.discoverServices();
//     for (var service in services) {
//       if (service.uuid.toString() == serviceUUID) {
//         for (var characteristic in service.characteristics) {
//           if (characteristic.uuid.toString() == characteristicUUID) {
//             setState(() {
//               _writeCharacteristic = characteristic;
//             });
//             sendCommand("V$_speedLevel");
//             return;
//           }
//         }
//       }
//     }
//   }

//   void sendCommand(String command) {
//     // We remove the _lastCommand check for the horn to allow rapid on/off
//     if (_writeCharacteristic != null) {
//       if (command == 'H' || command == 'Q') {
//          _writeCharacteristic!.write(utf8.encode(command), withoutResponse: true);
//          return;
//       }
//       if (command != _lastCommand) {
//         _writeCharacteristic!.write(utf8.encode(command), withoutResponse: true);
//         _lastCommand = command;
//       }
//     }
//   }

//   void _joystickListener(StickDragDetails details) {
//     if (!_isPowerOn) return;

//     double distance = sqrt(details.x * details.x + details.y * details.y);
//     double angle = atan2(details.y, details.x);

//     if (distance < 0.2) {
//       sendCommand('S');
//       return;
//     }
    
//     if (angle < 0) angle += 2 * pi;
//     double degrees = angle * 180 / pi;

//     if ((degrees >= 0 && degrees < 45) || (degrees >= 315 && degrees <= 360)) {
//         sendCommand('R');
//     } else if (degrees >= 45 && degrees < 135) {
//         sendCommand('F');
//     } else if (degrees >= 135 && degrees < 225) {
//         sendCommand('L');
//     } else if (degrees >= 225 && degrees < 315) {
//         sendCommand('B');
//     }
//   }

//   void _changeSpeed(int delta) {
//     int newSpeed = _speedLevel + delta;
//     if (newSpeed >= _minSpeed && newSpeed <= _maxSpeed) {
//       setState(() {
//         _speedLevel = newSpeed;
//       });
//       sendCommand("V$_speedLevel");
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text(widget.device.platformName.isNotEmpty ? widget.device.platformName : "Controller"),
//         actions: [
//           StreamBuilder<BluetoothConnectionState>(
//             stream: widget.device.connectionState,
//             initialData: BluetoothConnectionState.disconnected,
//             builder: (c, snapshot) {
//               String text = snapshot.data.toString().split('.').last.toUpperCase();
//               IconData icon = snapshot.data == BluetoothConnectionState.connected
//                   ? Icons.bluetooth_connected
//                   : Icons.bluetooth_disabled;
//               return Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                 child: Row(children: [Icon(icon), const SizedBox(width: 8), Text(text)]),
//               );
//             },
//           )
//         ],
//       ),
//       body: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//           children: [
//             AbsorbPointer(
//               absorbing: !_isPowerOn,
//               child: Opacity(
//                 opacity: _isPowerOn ? 1.0 : 0.4,
//                 child: Joystick(
//                   mode: JoystickMode.all,
//                   listener: _joystickListener,
//                   onStickDragEnd: () {
//                     if (!_isPowerOn) return;
//                     sendCommand('S');
//                   },
//                 ),
//               ),
//             ),
            
//             Text(
//               _isPowerOn ? "SPEED: $_speedLevel" : "POWER OFF",
//               style: Theme.of(context).textTheme.headlineMedium,
//             ),
            
//             // --- NEW, ALIGNED BUTTON LAYOUT ---
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//               crossAxisAlignment: CrossAxisAlignment.center,
//               children: [
//                 // Speed Down Button
//                 IconButton(
//                   icon: const Icon(Icons.remove_circle_outline),
//                   iconSize: 60,
//                   color: _isPowerOn ? Colors.white : Colors.grey,
//                   onPressed: _isPowerOn ? () => _changeSpeed(-1) : null,
//                 ),

//                 // Column for Power and Horn buttons
//                 Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     IconButton(
//                       icon: const Icon(Icons.power_settings_new),
//                       iconSize: 70,
//                       color: _isPowerOn ? Colors.greenAccent : Colors.redAccent,
//                       onPressed: () {
//                         setState(() {
//                           _isPowerOn = !_isPowerOn;
//                           if (!_isPowerOn) {
//                             sendCommand('S');
//                           }
//                         });
//                       },
//                     ),
//                     const SizedBox(height: 20), // Spacing between power and horn
//                     GestureDetector(
//                       onTapDown: (_) {
//                         if (_isPowerOn) sendCommand('H');
//                       },
//                       onTapUp: (_) {
//                         if (_isPowerOn) sendCommand('Q');
//                       },
//                       onTapCancel: () {
//                         if (_isPowerOn) sendCommand('Q');
//                       },
//                       child: Icon(
//                         Icons.volume_up,
//                         size: 60,
//                         color: _isPowerOn ? Colors.amber : Colors.grey,
//                       ),
//                     ),
//                   ],
//                 ),

//                 // Speed Up Button
//                 IconButton(
//                   icon: const Icon(Icons.add_circle_outline),
//                   iconSize: 60,
//                   color: _isPowerOn ? Colors.white : Colors.grey,
//                   onPressed: _isPowerOn ? () => _changeSpeed(1) : null,
//                 ),
//               ],
//             )
//           ],
//         ),
//       ),
//     );
//   }
// }