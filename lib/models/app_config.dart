class AppConfig {
  final bool audioEnabled;

  final double speakerGain;

  final int pollIntervalSeconds;

  final int cameraWatchdogSeconds;

  const AppConfig({
    required this.audioEnabled,
    required this.speakerGain,
    required this.pollIntervalSeconds,
    required this.cameraWatchdogSeconds,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      audioEnabled: json["audioEnabled"] ?? true,

      speakerGain: (json["speakerGain"] ?? 3.0).toDouble(),

      pollIntervalSeconds: json["pollIntervalSeconds"] ?? 2,

      cameraWatchdogSeconds: json["cameraWatchdogSeconds"] ?? 2,
    );
  }
}
