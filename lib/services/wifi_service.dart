import 'package:flutter/services.dart';

class WifiService {
  static const channel = MethodChannel("baby_monitor/wifi");

  Future<bool> connect(String ssid, String password) async {
    try {
      final result = await channel.invokeMethod("connectWifi", {
        "ssid": ssid,
        "password": password,
      });

      return result == true;
    } catch (_) {
      return false;
    }
  }

  Future<String> currentSsid() async {
    try {
      final ssid = await channel.invokeMethod("currentSsid");

      return ssid ?? "";
    } catch (e) {
      print("Error retrieving current SSID: $e");
      return "";
    }
  }
}
