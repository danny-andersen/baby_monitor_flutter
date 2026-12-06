import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/babycam_config_service.dart';
import '../providers/monitor_provider.dart';
import 'config_networks_tab.dart';
import 'status_tab.dart';
import 'visible_networks_tab.dart';

class WifiConfigScreen extends StatefulWidget {
  final String statusUrl;

  const WifiConfigScreen({super.key, required this.statusUrl});

  @override
  State<WifiConfigScreen> createState() => _WifiConfigScreenState();
}

class _WifiConfigScreenState extends State<WifiConfigScreen> {
  late final BabyCamConfigService service;

  @override
  void initState() {
    super.initState();

    service = BabyCamConfigService(widget.statusUrl);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,

      child: Scaffold(
        appBar: AppBar(
          title: const Text("Baby Cam WiFi Configuration"),

          bottom: const TabBar(
            tabs: [
              Tab(text: "Saved Networks"),

              Tab(text: "Visible APs"),

              Tab(text: "Status"),
            ],
          ),
        ),

        body: TabBarView(
          children: [
            ConfiguredNetworksTab(
              service: service,
              onConfigurationComplete: () async {
                context.read<MonitorProvider>().wifiConfigurationCompleted();
              },
            ),

            VisibleNetworksTab(service: service),

            StatusTab(service: service),
          ],
        ),
      ),
    );
  }
}
