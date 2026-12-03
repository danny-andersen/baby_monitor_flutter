import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/babycam_status.dart';
import '../services/remote_status_service.dart';
import '../services/ble_service.dart';
import '../services/wifi_service.dart';
import '../services/preferences_service.dart';
import '../models/network_config.dart';
import '../services/audio_streamer.dart';

class MonitorProvider extends ChangeNotifier {
  final RemoteStatusService _statusService = RemoteStatusService();

  //------------------------------------
  // State
  //------------------------------------

  bool audioEnabled = true;
  bool cameraUp = false;
  String cameraStatus = "";
  String cameraUrl = "";
  String cameraHealth = "";
  String audioUrl = "";
  String statusUrl = "";
  String videoIp = "0.0.0.0";
  String currentSSID = "";
  double audioLevel = 0;
  String cachedSsid = '';
  String? discoveredPassword;
  //time of last  ble request to fetch urls
  DateTime? lastBleRequest;
  //Whether the provider is currently running (start() has been called)
  bool _running = false;
  BabyCamStatus remoteStatus = const BabyCamStatus(
    batteryVolts: 0.0,
    batteryPerc: 0,
    charging: false,
    cameraStatus: "",
    videoAddr: "",
    videoSSID: "",
    videoPower: false,
    videoSw: false,
    drainPower: false,
    micSw: false,
    infraredLed: false,
    lightLevel: 0,
    ssid: "",
    ip: "",
    bleOn: false,
  );

  //Services
  final BleService bleService = BleService();
  final WifiService wifiService = WifiService();
  late final AudioStreamer audioStreamer;

  //------------------------------------
  // Timers
  //------------------------------------

  Timer? _statusTimer;
  Timer? _cameraTimer;
  bool _statusRequestActive = false;
  bool _cameraRequestActive = false;
  bool requiresWifiSetup = false;

  final PreferencesService preferences = PreferencesService();

  MonitorProvider() {
    audioStreamer = AudioStreamer('');

    audioStreamer.volumeStream.listen(updateAudioLevel);
  }

  //------------------------------------
  // Startup
  //------------------------------------

  Future<void> start() async {
    if (_running) {
      return;
    }
    _running = true;

    requestPermissions();
    await loadCachedConfiguration();

    final valid = await verifyCachedUrls();

    if (!valid) {
      await refreshUrlsFromBle();
    }

    _startRemotePolling();

    _startCameraWatchdog();
  }

  Future<void> pause() async {
    if (!_running) {
      return;
    }

    _running = false;

    _statusTimer?.cancel();
    _cameraTimer?.cancel();

    //Leave the audio streamer running so that the user can still hear audio while the app is in the background
    // await audioStreamer.stop();

    print("Monitor paused");
  }

  Future<void> resume() async {
    if (_running) {
      return;
    }

    print("Monitor resumed");

    _running = true;

    _startRemotePolling();
    _startCameraWatchdog();

    if (audioUrl.isNotEmpty) {
      await audioStreamer.start();
    }
  }

  Future<bool> requestPermissions() async {
    final result = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    return result.values.every((status) => status.isGranted);
  }

  Future<bool> verifyCachedUrls() async {
    if (statusUrl.isEmpty) {
      return false;
    }

    try {
      final status = await _statusService.fetchStatus(statusUrl);
      print("Verified cached status URL: $status");

      updateRemoteStatus(status);

      return true;
    } catch (e) {
      print("Error occurred while verifying cached URLs: $e");
      return false;
    }
  }

  Future<void> loadCachedConfiguration() async {
    final config = await preferences.loadNetworkConfig();

    cachedSsid = config.ssid;
    audioUrl = config.audioUrl;
    statusUrl = config.statusUrl;
    cameraUrl = config.cameraUrl;
    cameraHealth = config.cameraHealth;
    videoIp = config.videoIp;

    print(
      "Loaded cached config: $cachedSsid, $audioUrl, $statusUrl, $cameraUrl, $cameraHealth, $videoIp",
    );

    if (audioUrl.isNotEmpty) {
      audioStreamer.changeAudioUrl(audioUrl);
    }

    notifyListeners();
  }
  //------------------------------------
  // Remote Status Polling
  //------------------------------------

  void _startRemotePolling() {
    _statusTimer?.cancel();

    fetchRemoteStatus();

    _statusTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      fetchRemoteStatus();
    });
  }

  Future<void> fetchRemoteStatus() async {
    if (_statusRequestActive) {
      return;
    }

    if (statusUrl.isEmpty) {
      return;
    }

    _statusRequestActive = true;

    try {
      final status = await _statusService.fetchStatus(statusUrl);
      // print("Fetched remote status: $status");

      updateRemoteStatus(status);
    } catch (e) {
      batteryStatusError(e.toString());
    }

    _statusRequestActive = false;
  }

  void updateRemoteStatus(BabyCamStatus status) {
    remoteStatus = status;

    updateCameraUrl(status.videoAddr);
    updateCameraStatus(status.cameraStatus);

    audioStreamer.setMicrophoneEnabled(status.micSw);
    if (!status.micSw) {
      if (audioStreamer.isRunning) {
        audioStreamer.stop();
        audioStreamer.setStatus("Microphone switched off");
      }
    } else if (!audioStreamer.isRunning && audioUrl.isNotEmpty) {
      audioStreamer.changeAudioUrl(audioUrl);
      audioStreamer.start();
    }
    notifyListeners();
  }

  void toggleAudio() {
    print("Toggling audio from $audioEnabled to ${!audioEnabled}");
    audioEnabled = !audioEnabled;

    audioStreamer.audioEnabled = audioEnabled;

    notifyListeners();
  }

  void updateAudioLevel(double level) {
    audioLevel = level;

    notifyListeners();
  }

  void _startCameraWatchdog() {
    _cameraTimer?.cancel();

    _cameraTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      checkCamera();
    });
  }

  Future<void> checkCamera() async {
    if (_cameraRequestActive ||
        remoteStatus.videoAddr == "0.0.0.0" ||
        remoteStatus.videoSw == false ||
        remoteStatus.cameraStatus.contains("powered off")) {
      return;
    }

    if (cameraHealth.isEmpty) {
      return;
    }

    _cameraRequestActive = true;

    try {
      final available = await _statusService.cameraAvailable(cameraHealth);

      cameraUp = available;

      if (!available) {
        updateCameraStatus("unavailable");
      }

      notifyListeners();
    } finally {
      _cameraRequestActive = false;
    }
  }

  @override
  void dispose() {
    _statusTimer?.cancel();

    _cameraTimer?.cancel();

    super.dispose();
  }

  void refreshCamera() {
    cameraUp = false;

    notifyListeners();

    Future.delayed(const Duration(milliseconds: 200), () {
      cameraUp = true;

      notifyListeners();
    });
  }

  Future<void> updateCameraUrl(String ip) async {
    if (ip.isEmpty || ip == "0.0.0.0") {
      return;
    }

    if (ip == videoIp) {
      return;
    }

    videoIp = ip;

    cameraUrl = "http://$ip:8081/";

    cameraHealth = "http://$ip:8081/health";

    await saveCurrentConfig();

    notifyListeners();
  }

  void updateCameraStatus(String status) {
    if (!remoteStatus.videoSw) {
      cameraStatus = "Remote camera is switched off";
    } else if (status.startsWith("is")) {
      cameraStatus = "Remote camera $status";
    } else {
      cameraStatus = "Remote camera is $status";
    }

    if (cameraStatus.contains("powered off") &&
        !cameraStatus.contains("battery") &&
        remoteStatus.videoSw) {
      requestPowerOnCamera();
    }

    notifyListeners();
  }

  Future<void> requestPowerOnCamera() async {
    try {
      await _statusService.requestPowerOn(statusUrl);
    } catch (_) {}
  }

  Future<void> requestPowerOffCamera() async {
    try {
      await _statusService.requestPowerOff(statusUrl);
    } catch (_) {}
  }

  Future<void> batteryStatusError(String message) async {
    cameraUp = false;

    cameraStatus = "Remote device unavailable";

    notifyListeners();

    if (lastBleRequest != null &&
        DateTime.now().difference(lastBleRequest!).inSeconds < 15) {
      return;
    }
    print(
      "Attempting to refresh URLs from BLE due to battery status error: $message",
    );
    lastBleRequest = DateTime.now();
    await refreshUrlsFromBle();
  }

  Future<void> refreshUrlsFromBle() async {
    final info = await bleService.discoverUrls();

    if (info == null) {
      return;
    }

    cachedSsid = info.ssid;
    discoveredPassword = info.password;

    final config = NetworkConfig(
      ssid: info.ssid,
      audioUrl: audioUrl,
      statusUrl: statusUrl,
      cameraUrl: cameraUrl,
      cameraHealth: cameraHealth,
      videoIp: videoIp,
    );

    await preferences.saveNetworkConfig(config);

    if (currentSSID != info.ssid) {
      //Connect to the discovered Wi-Fi network - if we are already connected to the same SSID, this will be a no-op
      await wifiService.connect(info.ssid, info.password);
      currentSSID = info.ssid;
    }

    if (info.ssid.startsWith("BABY-CAM")) {
      requiresWifiSetup = true;
    }

    audioUrl = "http://${info.ip}:8081/";
    statusUrl = "http://${info.ip}:8080/";

    audioStreamer.changeAudioUrl(audioUrl);

    notifyListeners();
  }

  Future<void> saveCurrentConfig() async {
    final config = NetworkConfig(
      ssid: cachedSsid,
      audioUrl: audioUrl,
      statusUrl: statusUrl,
      cameraUrl: cameraUrl,
      cameraHealth: cameraHealth,
      videoIp: videoIp,
    );

    await preferences.saveNetworkConfig(config);
  }
}
