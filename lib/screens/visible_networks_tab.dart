import 'package:flutter/material.dart';

import '../models/wifi_network.dart';
import '../services/babycam_config_service.dart';

class VisibleNetworksTab extends StatefulWidget {
  final BabyCamConfigService service;

  const VisibleNetworksTab({super.key, required this.service});

  @override
  State<VisibleNetworksTab> createState() => _VisibleNetworksTabState();
}

class _VisibleNetworksTabState extends State<VisibleNetworksTab> {
  late Future<List<WifiNetwork>> _networks;

  @override
  void initState() {
    super.initState();

    _reload();
  }

  void _reload() {
    _networks = widget.service.visibleNetworks();
  }

  IconData _signalIcon(int rssi) {
    if (rssi > -55) {
      return Icons.wifi;
    }

    if (rssi > -70) {
      return Icons.wifi_2_bar;
    }

    return Icons.wifi_1_bar;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(_reload);
        },

        child: const Icon(Icons.refresh),
      ),

      body: FutureBuilder<List<WifiNetwork>>(
        future: _networks,

        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final networks = snapshot.data!;

          networks.sort((a, b) => b.rssi.compareTo(a.rssi));

          return ListView.builder(
            itemCount: networks.length,

            itemBuilder: (context, index) {
              final network = networks[index];

              return Card(
                child: ListTile(
                  leading: Icon(_signalIcon(network.rssi)),

                  title: Text(network.ssid),

                  subtitle: Text(
                    "${network.rssi} dBm (${network.quality} > 75 ? 'Excellent' : ${network.quality} > 50 ? 'Good' : ${network.quality} > 25 ? 'Fair' : 'Weak'})",
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
