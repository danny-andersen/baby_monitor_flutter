import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/remote_status.dart';

class RemoteStatusService {
  Future<RemoteStatus> fetchStatus(String statusUrl) async {
    try {
      final response = await http
          .get(Uri.parse(statusUrl))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        throw Exception("Status request failed");
      }

      print("Fetched remote status response: ${response.body}");
      final json = jsonDecode(response.body);

      return RemoteStatus.fromJson(json);
    } catch (e) {
      print("Error fetching remote status: $e");
      rethrow;
    }
  }

  Future<bool> cameraAvailable(String healthUrl) async {
    try {
      final response = await http
          .get(Uri.parse(healthUrl))
          .timeout(const Duration(seconds: 3));

      if (response.statusCode != 200) {
        return false;
      }

      final json = jsonDecode(response.body);

      return json["camera_ok"] == true;
    } catch (e) {
      print("Error checking camera availability: $e");
      return false;
    }
  }

  Future<void> requestPowerOn(String statusUrl) async {
    await http.get(Uri.parse("$statusUrl/video?req=1"));
  }

  Future<void> requestPowerOff(String statusUrl) async {
    await http.get(Uri.parse("$statusUrl/video?req=0"));
  }
}
