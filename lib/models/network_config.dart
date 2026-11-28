class NetworkConfig {
  final String ssid;
  final String audioUrl;
  final String statusUrl;
  final String cameraUrl;
  final String cameraHealth;
  final String videoIp;

  const NetworkConfig({
    required this.ssid,
    required this.audioUrl,
    required this.statusUrl,
    required this.cameraUrl,
    required this.cameraHealth,
    required this.videoIp,
  });

  factory NetworkConfig.empty() {
    return const NetworkConfig(
      ssid: '',
      audioUrl: '',
      statusUrl: '',
      cameraUrl: '',
      cameraHealth: '',
      videoIp: '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ssid': ssid,
      'audioUrl': audioUrl,
      'statusUrl': statusUrl,
      'cameraUrl': cameraUrl,
      'cameraHealth': cameraHealth,
      'videoIp': videoIp,
    };
  }

  factory NetworkConfig.fromJson(Map<String, dynamic> json) {
    return NetworkConfig(
      ssid: json['ssid'] ?? '',
      audioUrl: json['audioUrl'] ?? '',
      statusUrl: json['statusUrl'] ?? '',
      cameraUrl: json['cameraUrl'] ?? '',
      cameraHealth: json['cameraHealth'] ?? '',
      videoIp: json['videoIp'] ?? '',
    );
  }
}
