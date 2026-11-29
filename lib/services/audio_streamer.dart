import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'audio_track_player.dart';

class AudioStreamer {
  static const int sampleRate = 16000;

  String audioUrl;

  bool audioEnabled = true;

  final AudioTrackPlayer _player = AudioTrackPlayer();

  final StreamController<double> _volumeController =
      StreamController.broadcast();

  final StreamController<String> _statusController =
      StreamController.broadcast();

  Stream<double> get volumeStream => _volumeController.stream;

  Stream<String> get statusStream => _statusController.stream;

  StreamSubscription? _subscription;

  HttpClient? _client;

  double _displayLevel = 0.0;

  AudioStreamer(this.audioUrl);

  Future<void> start() async {
    if (audioUrl.isEmpty) {
      return;
    }

    _client = HttpClient();

    await _player.start();

    _connect();
  }

  Future<void> stop() async {
    await _subscription?.cancel();

    _subscription = null;

    _client?.close();

    await _player.stop();
  }

  Future<void> changeAudioUrl(String newUrl) async {
    if (newUrl.isEmpty) {
      return;
    }

    if (audioUrl == newUrl) {
      return;
    }

    await stop();

    audioUrl = newUrl;

    await start();
  }

  Future<void> _connect() async {
    try {
      final request = await _client!.getUrl(Uri.parse(audioUrl));

      final response = await request.close();

      _statusController.add("Audio connected");

      _subscription = response.listen(
        _processChunk,

        onDone: () {
          _reconnect();
        },

        onError: (_) {
          _reconnect();
        },
      );
    } catch (e) {
      _statusController.add("Connection failed");

      _reconnect();
    }
  }

  Future<void> _reconnect() async {
    await Future.delayed(const Duration(seconds: 2));

    if (audioUrl.isNotEmpty) {
      await _connect();
    }
  }

  void _processChunk(List<int> bytes) {
    if (!audioEnabled) {
      return;
    }

    final mono = Int16List.view(Uint8List.fromList(bytes).buffer);

    _updateVolume(mono);

    final stereo = _monoToStereo(mono);

    _player.write(stereo);
  }

  Int16List _monoToStereo(Int16List mono) {
    final stereo = Int16List(mono.length * 2);

    for (int i = 0; i < mono.length; i++) {
      stereo[i * 2] = mono[i];

      stereo[i * 2 + 1] = mono[i];
    }

    return stereo;
  }

  void _updateVolume(Int16List samples) {
    double sum = 0;

    for (final sample in samples) {
      sum += sample * sample;
    }

    final rms = sqrt(sum / samples.length);

    double dbfs;

    if (rms <= 0) {
      dbfs = -60;
    } else {
      dbfs = 20 * log(rms / 32768) / ln10;
    }

    double level = ((dbfs + 60) / 40).clamp(0, 1);

    final alpha = level > _displayLevel ? 0.8 : 0.4;

    _displayLevel += alpha * (level - _displayLevel);

    _volumeController.add(_displayLevel);
  }

  void dispose() {
    stop();

    _volumeController.close();

    _statusController.close();
  }
}
