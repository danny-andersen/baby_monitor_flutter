import 'package:flutter/material.dart';

import 'screens/monitor_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const BabyMonitorApp());
}

class BabyMonitorApp extends StatelessWidget {
  const BabyMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Baby Monitor',
      theme: ThemeData.dark(),
      home: const MonitorScreen(),
    );
  }
}
