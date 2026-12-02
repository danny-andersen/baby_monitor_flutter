import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/wifi_network.dart';
import '../models/babycam_status.dart';

class BabyCamConfigService {
  final String baseUrl;

  BabyCamConfigService(this.baseUrl);

  Future<List<WifiNetwork>> configuredNetworks() async {
    final response = await http.get(Uri.parse("$baseUrl/wifi/list"));

    final list = jsonDecode(response.body) as List;

    return list.map((e) => WifiNetwork.fromJson(e)).toList();
  }

  Future<List<WifiNetwork>> visibleNetworks() async {
    final response = await http.get(Uri.parse("$baseUrl/wifi/scan"));

    final list = jsonDecode(response.body) as List;
    list.sort((a, b) => b.rssi.compareTo(a.rssi));
    return list.map((e) => WifiNetwork.fromJson(e)).toList();
  }

  Future<void> addNetwork({
    required String ssid,
    required String password,
  }) async {
    await http.post(
      Uri.parse("$baseUrl/wifi/add"),

      headers: {"Content-Type": "application/json"},

      body: jsonEncode({"ssid": ssid, "password": password}),
    );
  }

  Future<void> deleteNetwork(String ssid) async {
    await http.post(
      Uri.parse("$baseUrl/wifi/delete"),

      headers: {"Content-Type": "application/json"},

      body: jsonEncode({"ssid": ssid}),
    );
  }

  Future<BabyCamStatus> getStatus() async {
    final response = await http.get(Uri.parse("$baseUrl/status"));

    return BabyCamStatus.fromJson(jsonDecode(response.body));
  }
}
