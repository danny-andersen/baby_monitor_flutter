import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/babycam_status.dart';

class RemoteStatusService {
  Future<BabyCamStatus> fetchStatus(String statusUrl) async {
    try {
      final response = await http
          .get(Uri.parse(statusUrl))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        throw Exception("Status request failed");
      }

      // print("Fetched remote status response: ${response.body}");
      final json = jsonDecode(response.body);

      return BabyCamStatus.fromJson(json);
    } catch (e) {
      // print("Error fetching remote status: $e");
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
      // print("Error checking camera availability: $e");
      return false;
    }
  }

  Future<void> requestPowerOn(String statusUrl) async {
    final url = "${statusUrl}video?req=1";

    // print("Requesting power on: $url");

    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 5));

      // print("Power on response code: ${response.statusCode}");

      // print("Power on response body: '${response.body}'");
    } catch (e, stack) {
      print("Error requesting power on: $e");
      print(stack);
    }
  }

  Future<void> requestPowerOff(String statusUrl) async {
    print("Requesting power off for URL: $statusUrl");
    // try {
    //   await http
    //       .get(Uri.parse("$statusUrl/video?req=0"))
    //       .timeout(const Duration(seconds: 5));
    // } catch (e) {
    //   print("Error requesting power off: $e");
    // }
  }
}
