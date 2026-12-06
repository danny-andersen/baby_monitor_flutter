import 'package:flutter/material.dart';

import '../models/babycam_status.dart';
import '../services/babycam_config_service.dart';

class StatusTab extends StatefulWidget {
  final BabyCamConfigService service;

  const StatusTab({super.key, required this.service});

  @override
  State<StatusTab> createState() => _StatusTabState();
}

class _StatusTabState extends State<StatusTab> {
  late Future<BabyCamStatus> _status;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _status = widget.service.getStatus();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BabyCamStatus>(
      future: _status,

      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                const Icon(Icons.warning_amber, size: 48, color: Colors.orange),

                const SizedBox(height: 12),

                Text(
                  "Unable to retrieve Baby Cam status\n\n${snapshot.error}",
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                ElevatedButton(
                  onPressed: () {
                    (context as Element).markNeedsBuild();
                  },
                  child: const Text("Retry"),
                ),
              ],
            ),
          );
        }
        final s = snapshot.data!;

        return Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              setState(_reload);
            },

            child: const Icon(Icons.refresh),
          ),

          body: ListView(
            children: [
              Card(
                child: ListTile(
                  title: const Text("Battery"),
                  subtitle: Text(
                    "${s.batteryPerc}%  (${s.batteryVolts.toStringAsFixed(2)}V)",
                  ),
                  trailing: Icon(
                    s.charging
                        ? Icons.battery_charging_full
                        : Icons.battery_full,
                  ),
                ),
              ),

              Card(
                child: ListTile(
                  title: const Text("WiFi"),
                  subtitle: Text("SSID: ${s.ssid}\nIP: ${s.ip}"),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text("Camera"),
                  subtitle: Text(
                    s.videoSw == 1
                        ? "Camera ${s.cameraStatus}, Power: ${s.videoPower == 1 ? 'On' : 'Off'}, SSID:${s.videoSSID} IP: ${s.videoAddr}"
                        : s.videoSw == 0
                        ? "Camera is switched off"
                        : "Camera is unavailable",
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text("Drain Power"),
                  subtitle: Text(
                    s.drainPower == 1
                        ? "On"
                        : s.drainPower == 0
                        ? "Off"
                        : "Unknown",
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text("Microphone"),
                  subtitle: Text(
                    s.micSw == 1
                        ? "On"
                        : s.micSw == 0
                        ? "Off"
                        : "Unknown",
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text("Light Level"),
                  subtitle: Text(
                    "${s.lightLevel} (${s.lightLevel > 75
                        ? 'Bright'
                        : s.lightLevel > 50
                        ? 'Moderate'
                        : s.lightLevel > 25
                        ? 'Dim'
                        : 'Dark'}), Infrared LED ${s.infraredLed == 1
                        ? 'On'
                        : s.infraredLed == 0
                        ? 'Off'
                        : 'Unknown'}",
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text("Bluetooth (BLE)"),
                  subtitle: Text(
                    s.bleOn == 1
                        ? "Enabled"
                        : s.bleOn == 0
                        ? "Disabled"
                        : "Unknown",
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
