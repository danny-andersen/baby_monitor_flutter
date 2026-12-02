import 'package:flutter/material.dart';

import '../services/babycam_config_service.dart';
import 'config_networks_tab.dart';
import 'status_tab.dart';
import 'visible_networks_tab.dart';

class WifiConfigScreen extends StatefulWidget {
  const WifiConfigScreen({super.key});

  @override
  State<WifiConfigScreen> createState() => _WifiConfigScreenState();
}

class _WifiConfigScreenState extends State<WifiConfigScreen> {
  late final BabyCamConfigService service;

  @override
  void initState() {
    super.initState();

    service = BabyCamConfigService("http://192.168.4.1");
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
              Tab(text: "Networks"),

              Tab(text: "Visible APs"),

              Tab(text: "Status"),
            ],
          ),
        ),

        body: TabBarView(
          children: [
            ConfiguredNetworksTab(service: service),

            VisibleNetworksTab(service: service),

            StatusTab(service: service),
          ],
        ),
      ),
    );
  }
}
