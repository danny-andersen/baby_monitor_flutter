class BabyCamStatus {
  final double batteryVolts;
  final int batteryPerc;
  final bool charging;

  final String cameraStatus;
  final String videoAddr;
  final String videoSSID;
  //Note: For the attributes that are naturally boolean,
  //we use an int so that -1 represents "unknown" or "unavailable" state.
  //This is because the camera may not be reachable, and we want to distinguish between "off" and "unavailable".
  final int videoPower;
  final int videoSw;

  final int drainPower;
  final int micSw;

  final int infraredLed;
  final int lightLevel;

  final String ssid;
  final String ip;

  final int bleOn;

  const BabyCamStatus({
    required this.batteryVolts,
    required this.batteryPerc,
    required this.charging,
    required this.cameraStatus,
    required this.videoAddr,
    required this.videoSSID,
    required this.videoPower,
    required this.videoSw,
    required this.drainPower,
    required this.micSw,
    required this.infraredLed,
    required this.lightLevel,
    required this.ssid,
    required this.ip,
    required this.bleOn,
  });

  factory BabyCamStatus.empty() {
    return const BabyCamStatus(
      batteryVolts: 0.0,
      batteryPerc: 0,
      charging: false,
      cameraStatus: "unavailable",
      videoAddr: "",
      videoSSID: "",
      videoPower: -1,
      videoSw: -1,
      drainPower: -1,
      micSw: -1,
      infraredLed: -1,
      lightLevel: 0,
      ssid: "",
      ip: "",
      bleOn: -1,
    );
  }

  factory BabyCamStatus.fromJson(Map<String, dynamic> json) {
    return BabyCamStatus(
      batteryVolts: (json["battery_volts"] ?? 0.0).toDouble(),
      batteryPerc: json["battery_perc"] ?? 0,
      charging: json["charging"] == 1,

      cameraStatus: json["camera_status"] ?? "",
      videoAddr: json["video_addr"] ?? "",
      videoSSID: json["video_ssid"] ?? "",
      videoSw: json["video_sw"] == true ? 1 : 0,
      videoPower: json["video"] == true ? 1 : 0,

      drainPower: json["load_on"] == 1 ? 1 : 0,
      micSw: json["mic_sw"] == true ? 1 : 0,

      infraredLed: json["infrared_led"] == true ? 1 : 0,
      lightLevel: json["light_level"] ?? 0,

      ssid: json["ssid"] ?? "",
      ip: json["ip"] ?? "",

      bleOn: json["ble_on"] == true ? 1 : 0,
    );
  }
}
