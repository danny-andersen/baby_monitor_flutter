class RemoteStatus {
  final int batteryLevel;
  final int charging;
  final bool micSw;
  final bool videoSw;
  final String videoAddr;
  final String cameraStatus;

  const RemoteStatus({
    required this.batteryLevel,
    required this.charging,
    required this.micSw,
    required this.videoSw,
    required this.videoAddr,
    required this.cameraStatus,
  });

  factory RemoteStatus.fromJson(Map<String, dynamic> json) {
    return RemoteStatus(
      batteryLevel: json["battery_level"] ?? 0,
      charging: json["charging"] ?? 0,
      micSw: json["mic_sw"] ?? true,
      videoSw: json["video_sw"] ?? true,
      videoAddr: json["video_addr"] ?? "",
      cameraStatus: json["camera_status"] ?? "unknown",
    );
  }
}
