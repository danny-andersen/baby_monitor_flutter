import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/monitor_provider.dart';

import '../widgets/audio_meter.dart';
import '../widgets/battery_widget.dart';
import '../widgets/camera_error_widget.dart';
import '../widgets/camera_view.dart';
import '../widgets/power_button.dart';
import '../widgets/speaker_button.dart';

class MonitorScreen extends StatelessWidget {
  const MonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final provider = MonitorProvider();
        provider.start();
        return provider;
      },
      child: const _MonitorView(),
    );
  }
}

class _MonitorView extends StatelessWidget {
  const _MonitorView();

  @override
  Widget build(BuildContext context) {
    return Consumer<MonitorProvider>(
      builder: (context, monitor, _) {
        return Scaffold(
          backgroundColor: Colors.grey.shade300,

          body: SafeArea(
            child: Row(
              children: [
                //---------------------------------
                // Left control pane
                //---------------------------------

                SizedBox(
                  width: 220,

                  child: Column(
                    children: [
                      Expanded(
                        child: AudioMeter(streamer: monitor.audioStreamer),
                      ),

                      BatteryWidget(
                        level: monitor.remoteStatus.batteryLevel,

                        charging: monitor.remoteStatus.charging == 1,
                      ),

                      const SizedBox(height: 10),

                      SpeakerButton(
                        enabled: monitor.audioEnabled,

                        onTap: () {
                          monitor.toggleAudio();
                        },
                      ),

                      const SizedBox(height: 10),

                      PowerButton(
                        onTap: () {
                          _showShutdownDialog(context, monitor);
                        },
                      ),

                      const SizedBox(height: 10),
                    ],
                  ),
                ),

                //---------------------------------
                // Video area
                //---------------------------------
                Expanded(
                  child: monitor.cameraUp
                      ? CameraView(url: monitor.cameraUrl)
                      : CameraErrorWidget(
                          status: monitor.cameraStatus.isEmpty
                              ? 'Connecting to remote device\n\nPlease wait...'
                              : monitor.cameraStatus,
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showShutdownDialog(BuildContext context, MonitorProvider monitor) {
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Shutdown'),
          content: const Text('Shutdown Monitor?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);

                await monitor.requestPowerOffCamera();
              },
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }
}
