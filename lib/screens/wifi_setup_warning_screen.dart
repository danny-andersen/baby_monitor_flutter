import 'package:flutter/material.dart';

class WifiSetupWarningScreen extends StatelessWidget {
  final VoidCallback onContinue;

  const WifiSetupWarningScreen({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),

          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),

              child: Column(
                mainAxisSize: MainAxisSize.min,

                children: [
                  const Icon(Icons.wifi_off, size: 64, color: Colors.orange),

                  const SizedBox(height: 16),

                  const Text(
                    "Baby Cam Configuration Required",
                    textAlign: TextAlign.center,

                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    "The Baby Cam could not connect to any configured WiFi network and has started in configuration mode.\n\n"
                    "You can now enter or update the WiFi network settings for the device.",
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  FilledButton(
                    onPressed: onContinue,

                    child: const Text("Configure WiFi"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
