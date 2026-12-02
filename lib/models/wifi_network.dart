class WifiNetwork {
  final String ssid;

  final int rssi;

  final int quality;

  final String encryption;

  const WifiNetwork({
    required this.ssid,
    required this.rssi,
    required this.quality,
    required this.encryption,
  });

  factory WifiNetwork.fromJson(Map<String, dynamic> json) {
    return WifiNetwork(
      ssid: json["ssid"] ?? "",
      rssi: json["rssi"] ?? -100,
      quality: json["quality"] ?? 0,
      encryption: json["encryption"] ?? "",
    );
  }
}
