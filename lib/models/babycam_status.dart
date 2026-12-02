class BabyCamStatus {
  final double batteryVolts;
  final int batteryPerc;
  final bool charging;

  final String cameraStatus;
  final String videoAddr;

  final bool video;
  final bool videoSw;

  final bool microphone;
  final bool micSw;

  final bool infraredLed;

  final int lightLevel;

  final String ssid;
  final String ip;

  final bool bleOn;

  const BabyCamStatus({
    required this.batteryVolts,
    required this.batteryPerc,
    required this.charging,
    required this.cameraStatus,
    required this.videoAddr,
    required this.video,
    required this.videoSw,
    required this.microphone,
    required this.micSw,
    required this.infraredLed,
    required this.lightLevel,
    required this.ssid,
    required this.ip,
    required this.bleOn,
  });

  factory BabyCamStatus.fromJson(Map<String, dynamic> json) {
    return BabyCamStatus(
      batteryVolts: (json["battery_volts"] ?? 0.0).toDouble(),

      batteryPerc: json["battery_perc"] ?? 0,

      charging: json["charging"] == 1,

      cameraStatus: json["camera_status"] ?? "",

      videoAddr: json["video_addr"] ?? "",

      video: json["video"] == true,

      videoSw: json["video_sw"] == true,

      microphone: json["microphone"] == true,

      micSw: json["mic_sw"] == true,

      infraredLed: json["infrared_led"] == true,

      lightLevel: json["light_level"] ?? 0,

      ssid: json["ssid"] ?? "",

      ip: json["ip"] ?? "",

      bleOn: json["ble_on"] == true,
    );
  }
}
