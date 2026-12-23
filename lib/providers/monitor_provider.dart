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
  Future<void>? _activeBleScan;
  int _generationOfBLEInfo = 0;
  //Whether the provider is currently running (start() has been called)
  bool _running = false;
  BabyCamStatus remoteStatus = BabyCamStatus.empty();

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
  bool wifiSetupWarningShown = false;
  bool showWifiSetupWarning = false;
  int cameraRefreshCounter = 0;
  bool _cameraReloadPending = false;
  DateTime? _lastCameraRestart;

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

    // print("Monitor paused");
  }

  Future<void> resume() async {
    if (_running) {
      return;
    }

    // print("Monitor resumed");

    _running = true;

    _startRemotePolling();
    //Check the camera immediately on resume, since it may have changed while the app was in the background
    checkCamera();
    _startCameraWatchdog();

    // if (remoteStatus.micSw == 1 &&
    //     audioUrl.isNotEmpty &&
    //     !audioStreamer.isRunning) {
    //   await audioStreamer.start();
    // }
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
      // print("Verified cached status URL: $status");

      updateRemoteStatus(status);

      return true;
    } catch (e) {
      // print("Error occurred while verifying cached URLs: $e");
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

    // print("Loaded cached config: $cachedSsid, $audioUrl, $statusUrl, $cameraUrl, $cameraHealth, $videoIp",);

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
      cameraUp = false;
      if (!audioStreamer.isRunning) {
        //If audio stream is already running, don't change the status message, since it may be a temporary network blip
        audioStreamer.setStatus("Audio stream unavailable");
      }
      updateRemoteStatus(BabyCamStatus.empty());
      // print("Remote status failed ($e): Attempting to refresh URLs from BLE");
      doBLEScan();
    }

    _statusRequestActive = false;
  }

  void updateRemoteStatus(BabyCamStatus status) {
    remoteStatus = status;

    updateCameraUrl(status.videoAddr);
    updateCameraStatus(status.cameraStatus);

    audioStreamer.setMicrophoneEnabled(status.micSw);
    if (status.micSw == 0) {
      if (audioStreamer.isRunning) {
        audioStreamer.stop();
        audioStreamer.setStatus("Microphone switched off");
      }
    } else if (status.micSw == -1) {
      if (!audioStreamer.isRunning) {
        //If audio stream is already running, don't change the status message, since it may be a temporary network blip
        //The audio streamer will automatically stop if the audio stream is unavailable, so we don't need to do that here
        audioStreamer.setStatus("Audio unavailable");
      }
    } else if (status.micSw == 1 &&
        !audioStreamer.isRunning &&
        audioUrl.isNotEmpty &&
        !requiresWifiSetup) {
      //Only start the audio streamer if we are not in Wi-Fi setup mode, since the audio URL may be invalid during setup
      //Note that is will also start the streamer
      if (audioStreamer.audioUrl != audioUrl) {
        audioStreamer.changeAudioUrl(audioUrl);
      } else if (!audioStreamer.isRunning) {
        audioStreamer.start();
      }
    }
    notifyListeners();
  }

  void toggleAudio() {
    audioEnabled = !audioEnabled;

    audioStreamer.setAudioEnabled(audioEnabled);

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
        cameraHealth.isEmpty ||
        remoteStatus.videoAddr == "0.0.0.0" ||
        remoteStatus.videoSw != 1 ||
        remoteStatus.cameraStatus.contains("powered off")) {
      return;
    }

    _cameraRequestActive = true;

    final checkedUrl = cameraHealth;

    try {
      final available = await _statusService.cameraAvailable(checkedUrl);

      // Ignore an old response if the camera IP changed.
      if (checkedUrl != cameraHealth) return;

      if (available) {
        if (!cameraUp || _cameraReloadPending) {
          final now = DateTime.now();

          if (_lastCameraRestart != null &&
              now.difference(_lastCameraRestart!) <
                  const Duration(seconds: 5)) {
            return;
          }

          _lastCameraRestart = now;

          debugPrint("Camera recovered - recreating WebView");

          cameraRefreshCounter++;
          cameraUp = true;
          _cameraReloadPending = false;

          notifyListeners();
        }
      } else {
        if (cameraUp) {
          debugPrint("Camera unavailable");

          cameraUp = false;
          cameraStatus = "unavailable";
          _cameraReloadPending = true;

          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint("Camera health check failed: $e");

      if (cameraUp) {
        cameraUp = false;
        cameraStatus = "unavailable";
        _cameraReloadPending = true;
        notifyListeners();
      }
    } finally {
      _cameraRequestActive = false;
    }
  }

  void cameraWebViewError() {
    if (!cameraUp) return;

    debugPrint("Camera WebView failed");

    cameraUp = false;
    cameraStatus = "unavailable";

    _cameraReloadPending = true;

    notifyListeners();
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

    cameraUp = false;
    _cameraReloadPending = true;
    cameraRefreshCounter++;

    await saveCurrentConfig();

    notifyListeners();
  }

  void updateCameraStatus(String status) {
    if (remoteStatus.videoSw == 0) {
      cameraStatus = "Remote camera is switched off";
    } else if (status.startsWith("is")) {
      cameraStatus = "Remote camera $status";
    } else {
      cameraStatus = "Remote camera is $status";
    }

    if (cameraStatus.contains("powered off") &&
        !cameraStatus.contains("battery") &&
        remoteStatus.videoSw == 1 &&
        !requiresWifiSetup) {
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

  Future<void> doBLEScan() async {
    if (lastBleRequest != null &&
        DateTime.now().difference(lastBleRequest!).inSeconds < 15) {
      return;
    }
    if (_activeBleScan != null) {
      // print("Waiting for existing BLE scan");

      return _activeBleScan;
    }
    // print("Starting BLE scan to refresh URLs");
    lastBleRequest = DateTime.now();
    _activeBleScan = refreshUrlsFromBle();
    try {
      await _activeBleScan;
    } finally {
      _activeBleScan = null;
    }
  }

  Future<void> refreshUrlsFromBle() async {
    final generation = _generationOfBLEInfo;

    final info = await bleService.discoverUrls();

    if (info == null || generation != _generationOfBLEInfo) {
      //No data or a new BLE scan has started since this one began, so ignore the results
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
      // print("Connecting to discovered Wi-Fi network: ${info.ssid}");
      await wifiService.connect(info.ssid, info.password);
      currentSSID = info.ssid;
    }

    if (info.ssid.startsWith("BABY-CAM")) {
      requiresWifiSetup = true;
      if (!wifiSetupWarningShown) {
        showWifiSetupWarning = true;
      }
    } else {
      requiresWifiSetup = false;
      showWifiSetupWarning = false;
      wifiSetupWarningShown = false;
    }

    audioUrl = "http://${info.ip}:8081/";
    statusUrl = "http://${info.ip}:8080/";

    notifyListeners();
  }

  void acknowledgeWifiSetupWarning() {
    if (!requiresWifiSetup) {
      return;
    }
    wifiSetupWarningShown = true;
    showWifiSetupWarning = false;
    notifyListeners();
  }

  Future<void> reset() async {
    // print("Resetting monitor provider");

    //----------------------------------
    // Stop everything
    //----------------------------------

    await pause();
    await audioStreamer.stop();

    if (_activeBleScan != null) {
      // print("Waiting for BLE scan to finish");

      await _activeBleScan;
    }
    //----------------------------------
    // Reset state
    //----------------------------------

    requiresWifiSetup = false;
    wifiSetupWarningShown = false;
    showWifiSetupWarning = false;
    cameraUrl = "";
    cameraHealth = "";
    audioUrl = "";
    statusUrl = "";
    audioLevel = 0;
    cachedSsid = '';
    remoteStatus = BabyCamStatus.empty();
    //Increment the generation of BLE info so that any in-progress BLE scans will be ignored
    _generationOfBLEInfo++;
    //----------------------------------
    // Restart from scratch
    //----------------------------------

    await start();

    notifyListeners();
  }

  void wifiConfigurationCompleted() {
    requiresWifiSetup = false;
    wifiSetupWarningShown = false;
    showWifiSetupWarning = false;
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
