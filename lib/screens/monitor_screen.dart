import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/monitor_provider.dart';

import '../widgets/audio_meter.dart';
import '../widgets/battery_widget.dart';
import '../widgets/camera_error_widget.dart';
import '../widgets/camera_view.dart';
import '../widgets/speaker_button.dart';
import 'wifi_config_screen.dart';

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

class _MonitorView extends StatefulWidget {
  const _MonitorView();

  @override
  State<_MonitorView> createState() => _MonitorViewState();
}

class _MonitorViewState extends State<_MonitorView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final monitor = context.read<MonitorProvider>();

    switch (state) {
      case AppLifecycleState.resumed:
        monitor.resume();
        monitor.refreshCamera();
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        monitor.pause();
        break;

      case AppLifecycleState.detached:
        monitor.pause();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context.read<MonitorProvider>().requiresWifiSetup) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WifiConfigScreen()),
      );
    }

    return Consumer<MonitorProvider>(
      builder: (context, monitor, _) {
        final isLandscape =
            MediaQuery.of(context).orientation == Orientation.landscape;

        return Scaffold(
          backgroundColor: Colors.black,

          body: SafeArea(
            child: isLandscape
                ? _buildLandscapeLayout(monitor)
                : _buildPortraitLayout(monitor),
          ),
        );
      },
    );
  }

  Widget _buildCameraArea(MonitorProvider monitor) {
    return Container(
      color: Colors.black,

      child: Center(
        child: AspectRatio(
          aspectRatio: 860.0 / 610.0,

          child: monitor.cameraUp
              ? CameraView(url: monitor.cameraUrl)
              : CameraErrorWidget(
                  status: monitor.cameraStatus.isEmpty
                      ? 'Connecting to remote device\n\nPlease wait...'
                      : monitor.cameraStatus,
                ),
        ),
      ),
    );
  }

  Widget _buildPortraitLayout(MonitorProvider monitor) {
    return Column(
      children: [
        Expanded(flex: 4, child: _buildCameraArea(monitor)),

        SizedBox(
          height: 220,

          child: Row(
            children: [
              Expanded(child: AudioMeter(streamer: monitor.audioStreamer)),

              SizedBox(
                width: 140,

                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: BatteryWidget(
                          level: monitor.remoteStatus.batteryPerc,

                          charging: monitor.remoteStatus.charging,
                        ),
                      ),
                    ),

                    Expanded(
                      child: Center(
                        child: SpeakerButton(
                          enabled: monitor.audioEnabled,

                          onTap: () {
                            monitor.toggleAudio();
                          },
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: IconButton(
                          icon: const Icon(Icons.settings),

                          onPressed: () {
                            Navigator.push(
                              context,

                              MaterialPageRoute(
                                builder: (_) => const WifiConfigScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLandscapeLayout(MonitorProvider monitor) {
    return Row(
      children: [
        //--------------------------------
        // Control column
        //--------------------------------

        SizedBox(
          width: 180,

          child: Column(
            children: [
              Expanded(child: AudioMeter(streamer: monitor.audioStreamer)),

              BatteryWidget(
                level: monitor.remoteStatus.batteryPerc,

                charging: monitor.remoteStatus.charging,
              ),

              const SizedBox(height: 12),

              SpeakerButton(
                enabled: monitor.audioEnabled,

                onTap: () {
                  monitor.toggleAudio();
                },
              ),

              const SizedBox(height: 12),
              IconButton(
                icon: const Icon(Icons.settings),

                onPressed: () {
                  Navigator.push(
                    context,

                    MaterialPageRoute(builder: (_) => const WifiConfigScreen()),
                  );
                },
              ),
            ],
          ),
        ),

        //--------------------------------
        // Camera
        //--------------------------------
        Expanded(child: _buildCameraArea(monitor)),
      ],
    );
  }
}
