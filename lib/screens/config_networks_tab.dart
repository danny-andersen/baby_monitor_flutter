import 'package:flutter/material.dart';

import '../models/wifi_network.dart';
import '../services/babycam_config_service.dart';

class ConfiguredNetworksTab extends StatefulWidget {
  final BabyCamConfigService service;

  const ConfiguredNetworksTab({super.key, required this.service});

  @override
  State<ConfiguredNetworksTab> createState() => _ConfiguredNetworksTabState();
}

class _ConfiguredNetworksTabState extends State<ConfiguredNetworksTab> {
  late Future<List<WifiNetwork>> _networks;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _networks = widget.service.configuredNetworks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await _showNetworkDialog();

          setState(_reload);
        },

        child: const Icon(Icons.add),
      ),

      body: FutureBuilder<List<WifiNetwork>>(
        future: _networks,

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),

                  const SizedBox(height: 12),

                  Text(snapshot.error.toString(), textAlign: TextAlign.center),

                  const SizedBox(height: 12),

                  ElevatedButton(
                    onPressed: () {
                      setState(_reload);
                    },
                    child: const Text("Retry"),
                  ),
                ],
              ),
            );
          }
          final networks = snapshot.data!;

          if (networks.isEmpty) {
            return const Center(child: Text("No saved WiFi networks"));
          }

          return ListView.builder(
            itemCount: networks.length,

            itemBuilder: (context, index) {
              final network = networks[index];

              return Card(
                child: ListTile(
                  title: Text(network.ssid),

                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),

                        onPressed: () async {
                          await _showNetworkDialog(existing: network);

                          setState(_reload);
                        },
                      ),

                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),

                        onPressed: () async {
                          await widget.service.deleteNetwork(network.ssid);

                          setState(_reload);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showNetworkDialog({WifiNetwork? existing}) async {
    final ssidController = TextEditingController(text: existing?.ssid ?? "");

    final passwordController = TextEditingController();

    await showDialog(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: Text(existing == null ? "Add Network" : "Edit Network"),

          content: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              TextField(
                controller: ssidController,

                decoration: const InputDecoration(labelText: "SSID"),
              ),

              TextField(
                controller: passwordController,

                decoration: const InputDecoration(labelText: "Password"),

                obscureText: true,
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child: const Text("Cancel"),
            ),

            FilledButton(
              onPressed: () async {
                if (existing != null) {
                  await widget.service.deleteNetwork(existing.ssid);
                }
                await widget.service.addNetwork(
                  ssid: ssidController.text,

                  password: passwordController.text,
                );

                if (mounted) {
                  Navigator.pop(context);
                }
              },

              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }
}
