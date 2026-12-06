import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/monitor_provider.dart';

import 'monitor_screen.dart';
import 'wifi_config_screen.dart';
import 'wifi_setup_warning_screen.dart';

class AppScreen extends StatefulWidget {
  const AppScreen({super.key});

  @override
  State<AppScreen> createState() => _AppScreenState();
}

class _AppScreenState extends State<AppScreen> with WidgetsBindingObserver {
  late final MonitorProvider monitorProvider;

  @override
  void initState() {
    super.initState();

    monitorProvider = MonitorProvider();

    monitorProvider.start();

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        monitorProvider.resume();
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        monitorProvider.pause();
        break;

      case AppLifecycleState.detached:
        monitorProvider.pause();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: monitorProvider,

      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Baby Monitor',
        theme: ThemeData.dark(),

        home: Consumer<MonitorProvider>(
          builder: (context, monitor, _) {
            if (monitor.showWifiSetupWarning) {
              return WifiSetupWarningScreen(
                onContinue: monitor.acknowledgeWifiSetupWarning,
              );
            }
            if (monitor.requiresWifiSetup) {
              return WifiConfigScreen(statusUrl: monitor.statusUrl);
            }

            return const MonitorScreen();
          },
        ),
      ),
    );
  }
}
