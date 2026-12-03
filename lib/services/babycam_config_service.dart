import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/wifi_network.dart';
import '../models/babycam_status.dart';

class BabyCamConfigService {
  late final Uri _baseUrl;
  BabyCamConfigService(String statusUrl) {
    _baseUrl = Uri.parse(statusUrl);
  }

  static const Duration normalTimeout = Duration(seconds: 5);

  static const Duration scanTimeout = Duration(seconds: 15);

  Uri _endpoint(String path) {
    return _baseUrl.replace(path: path, query: null);
  }

  Future<List<WifiNetwork>> configuredNetworks() async {
    final response = await http
        .get(_endpoint('/wifi/list'))
        .timeout(normalTimeout);

    if (response.statusCode != 200) {
      throw Exception("Failed to retrieve configured networks");
    }

    final list = jsonDecode(response.body) as List;

    return list.map((e) => WifiNetwork.fromJson(e)).toList();
  }

  Future<List<WifiNetwork>> visibleNetworks() async {
    final response = await http
        .get(_endpoint('/wifi/scan'))
        .timeout(scanTimeout);

    if (response.statusCode != 200) {
      throw Exception("WiFi scan failed");
    }

    final list = jsonDecode(response.body) as List;

    return list.map((e) => WifiNetwork.fromJson(e)).toList();
  }

  Future<void> addNetwork({
    required String ssid,
    required String password,
  }) async {
    await http.post(
      _endpoint("/wifi/add"),

      headers: {"Content-Type": "application/json"},

      body: jsonEncode({"ssid": ssid, "password": password}),
    );
  }

  Future<void> deleteNetwork(String ssid) async {
    await http.post(
      _endpoint("/wifi/delete"),

      headers: {"Content-Type": "application/json"},

      body: jsonEncode({"ssid": ssid}),
    );
  }

  Future<BabyCamStatus> getStatus() async {
    final response = await http
        .get(_endpoint('/status'))
        .timeout(normalTimeout);

    if (response.statusCode != 200) {
      throw Exception("Failed to retrieve status");
    }

    return BabyCamStatus.fromJson(jsonDecode(response.body));
  }
}
