import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/network_config.dart';

class PreferencesService {
  static const _networkKey = 'network_config';

  Future<void> saveNetworkConfig(NetworkConfig config) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_networkKey, jsonEncode(config.toJson()));
  }

  Future<NetworkConfig> _loadDefaultConfig() async {
    final jsonString = await rootBundle.loadString(
      'assets/config/defaults.json',
    );

    final json = jsonDecode(jsonString);

    // print("Loaded default config: $jsonString");
    return NetworkConfig(
      ssid: json["ssid"] ?? '',
      audioUrl: json["audioUrl"] ?? '',
      statusUrl: json["statusUrl"] ?? '',
      cameraUrl: json["cameraUrl"] ?? '',
      cameraHealth: json["cameraHealth"] ?? '',
      videoIp: json["videoIp"] ?? '0.0.0.0',
    );
  }

  Future<NetworkConfig> loadNetworkConfig() async {
    final prefs = await SharedPreferences.getInstance();

    final data = prefs.getString(_networkKey);
    // print("Loaded network config from prefs: $data");

    if (data == null || data.isEmpty || data == '{}') {
      return await _loadDefaultConfig();
    }

    return NetworkConfig.fromJson(jsonDecode(data));
  }

  Future<void> clearNetworkConfig() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_networkKey);
  }
}
