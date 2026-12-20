import 'dart:async';
import 'dart:convert';

import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/ble_device_info.dart';
import '../services/ble_uuids.dart';
import '../services/decrypt_helper.dart';

class BleService {
  static final Guid serviceGuid = Guid(serviceUuid);
  static final Guid configGuid = Guid(ipCharUuid);

  Future<BleDeviceInfo?> discoverUrls() async {
    BluetoothDevice? target;

    final subscription = FlutterBluePlus.onScanResults.listen((results) {
      for (final result in results) {
        target = result.device;
      }
    });

    try {
      await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.location,
      ].request();
      await FlutterBluePlus.startScan(
        withServices: [serviceGuid],
        timeout: const Duration(seconds: 5),
      );

      await Future.delayed(const Duration(seconds: 5));

      await FlutterBluePlus.stopScan();

      if (target == null) {
        return null;
      }
      await target!.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 10),
      );

      try {
        final services = await target!.discoverServices();

        for (final service in services) {
          if (service.uuid != serviceGuid) {
            continue;
          }

          for (final characteristic in service.characteristics) {
            if (characteristic.uuid != configGuid) {
              continue;
            }

            final data = await characteristic.read();
            final encryptedText = utf8.decode(data);

            final json = await BleCrypto.decryptPayload(
              encryptedText,
              aesKeyHex,
            );
            // print("Decrypted BLE payload: $json");
            return BleDeviceInfo(
              ssid: json["ssid"] ?? "",
              password: json["password"] ?? "",
              ip: json["ip"] ?? "",
            );
          }
        }
      } catch (e) {
        // print("Error during BLE service characteristic read: $e");
      } finally {
        await target!.disconnect();
      }
    } catch (e) {
      // print("Error during BLE service scan and connect: $e");
    } finally {
      await subscription.cancel();

      await FlutterBluePlus.stopScan();
    }

    return null;
  }
}
