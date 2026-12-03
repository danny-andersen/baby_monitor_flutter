import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/monitor_provider.dart';

import '../widgets/audio_meter.dart';
import '../widgets/camera_error_widget.dart';
import '../widgets/camera_view.dart';
import '../widgets/monitor_controls.dart';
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

  IconData _batteryIcon(int level) {
    if (level >= 90) {
      return Icons.battery_full;
    }

    if (level >= 75) {
      return Icons.battery_6_bar;
    }

    if (level >= 50) {
      return Icons.battery_5_bar;
    }

    if (level >= 25) {
      return Icons.battery_3_bar;
    }

    return Icons.battery_alert;
  }

  @override
  Widget build(BuildContext context) {
    if (context.read<MonitorProvider>().requiresWifiSetup) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WifiConfigScreen(
            statusUrl: context.read<MonitorProvider>().statusUrl,
          ),
        ),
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
          height: 280,

          child: Row(
            children: [
              Expanded(child: AudioMeter(streamer: monitor.audioStreamer)),

              SizedBox(
                width: MediaQuery.of(context).size.width * 0.22,

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [
                    //--------------------------------
                    // Battery
                    //--------------------------------

                    Expanded(
                      child: MonitorControlTile(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,

                              children: [
                                Icon(
                                  _batteryIcon(
                                    monitor.remoteStatus.batteryPerc,
                                  ),
                                  color: Colors.green,
                                  size: 38,
                                ),

                                if (monitor.remoteStatus.charging)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 4),
                                    child: Icon(
                                      Icons.bolt,
                                      color: Colors.amber,
                                      size: 38,
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 4),

                            Text(
                              "${monitor.remoteStatus.batteryPerc}%",

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    //--------------------------------
                    // Speaker
                    //--------------------------------
                    Expanded(
                      child: MonitorControlTile(
                        child: IconButton(
                          icon: Icon(
                            monitor.audioEnabled
                                ? Icons.volume_up
                                : Icons.volume_off,

                            color: Colors.white,
                            size: 40,
                          ),

                          onPressed: () {
                            monitor.toggleAudio();
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    //--------------------------------
                    // Settings
                    //--------------------------------
                    Expanded(
                      child: MonitorControlTile(
                        child: IconButton(
                          icon: const Icon(
                            Icons.settings,
                            color: Colors.white,
                            size: 40,
                          ),

                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WifiConfigScreen(
                                  statusUrl: monitor.statusUrl,
                                ),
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
          width: 250,
          child: Column(
            children: [
              //--------------------------------
              // Audio Meter
              //--------------------------------
              Expanded(child: AudioMeter(streamer: monitor.audioStreamer)),

              const SizedBox(height: 6),

              //--------------------------------
              // Controls row
              //--------------------------------
              SizedBox(
                height: 70,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [
                    Expanded(
                      child: MonitorControlTile(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,

                              children: [
                                Icon(
                                  _batteryIcon(
                                    monitor.remoteStatus.batteryPerc,
                                  ),
                                  color: Colors.green,
                                  size: 28,
                                ),

                                if (monitor.remoteStatus.charging)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Icon(
                                      Icons.bolt,
                                      color: Colors.amber,
                                      size: 20,
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 4),

                            Text(
                              "${monitor.remoteStatus.batteryPerc}%",

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 6),

                    Expanded(
                      child: MonitorControlTile(
                        child: IconButton(
                          icon: Icon(
                            monitor.audioEnabled
                                ? Icons.volume_up
                                : Icons.volume_off,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            monitor.toggleAudio();
                          },
                        ),
                      ),
                    ),

                    const SizedBox(width: 6),

                    Expanded(
                      child: MonitorControlTile(
                        child: IconButton(
                          icon: const Icon(Icons.settings, color: Colors.white),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WifiConfigScreen(
                                  statusUrl: monitor.statusUrl,
                                ),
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
        //--------------------------------
        // Camera
        //--------------------------------
        Expanded(child: _buildCameraArea(monitor)),
      ],
    );
  }
}
