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
    try {
      final response = await http
          .get(_endpoint('/wifi/list'))
          .timeout(normalTimeout);

      if (response.statusCode != 200) {
        throw Exception("Failed to retrieve configured networks");
      }

      final list = jsonDecode(response.body) as List;

      return list.map((e) => WifiNetwork.fromJson(e)).toList();
    } catch (e) {
      // print("Error fetching configured networks: $e");
      rethrow;
    }
  }

  Future<List<WifiNetwork>> visibleNetworks() async {
    try {
      final response = await http
          .get(_endpoint('/wifi/scan'))
          .timeout(scanTimeout);

      if (response.statusCode != 200) {
        throw Exception("WiFi scan failed");
      }

      final list = jsonDecode(response.body) as List;

      return list.map((e) => WifiNetwork.fromJson(e)).toList();
    } catch (e) {
      // print("Error scanning for visible networks: $e");
      rethrow;
    }
  }

  Future<void> addNetwork({
    required String ssid,
    required String password,
  }) async {
    try {
      await http.post(
        _endpoint("/wifi/add"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"ssid": ssid, "password": password}),
      );
    } catch (e) {
      // print("Error adding network: $e");
      rethrow;
    }
  }

  Future<void> deleteNetwork(String ssid) async {
    try {
      await http.post(
        _endpoint("/wifi/delete"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"ssid": ssid}),
      );
    } catch (e) {
      // print("Error deleting network: $e");
      rethrow;
    }
  }

  Future<BabyCamStatus> getStatus() async {
    try {
      final response = await http
          .get(_endpoint('/status'))
          .timeout(normalTimeout);

      if (response.statusCode != 200) {
        throw Exception("Failed to retrieve status");
      }
      return BabyCamStatus.fromJson(jsonDecode(response.body));
    } catch (e) {
      // print("Error fetching status: $e");
      rethrow;
    }
  }
}
