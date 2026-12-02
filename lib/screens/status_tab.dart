import 'package:flutter/material.dart';

import '../models/babycam_status.dart';
import '../services/babycam_config_service.dart';

class StatusTab extends StatelessWidget {
  final BabyCamConfigService service;

  const StatusTab({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BabyCamStatus>(
      future: service.getStatus(),

      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final s = snapshot.data!;

        return ListView(
          children: [
            Card(
              child: ListTile(
                title: const Text("Battery"),
                subtitle: Text(
                  "${s.batteryPerc}%  (${s.batteryVolts.toStringAsFixed(2)}V)",
                ),
                trailing: Icon(
                  s.charging ? Icons.battery_charging_full : Icons.battery_full,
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
                subtitle: Text(s.cameraStatus),
              ),
            ),

            Card(
              child: ListTile(
                title: const Text("Microphone"),
                subtitle: Text(s.microphone ? "Enabled" : "Disabled"),
              ),
            ),

            Card(
              child: ListTile(
                title: const Text("Light Level"),
                subtitle: Text("${s.lightLevel}"),
              ),
            ),
          ],
        );
      },
    );
  }
}
