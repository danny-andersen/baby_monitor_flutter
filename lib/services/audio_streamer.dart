import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'audio_track_player.dart';

class AudioStreamer {
  static const int sampleRate = 16000;
  static const int levelWindowSamples = 1600;

  final List<double> _levelBuffer = [];
  String audioUrl;
  bool audioEnabled = true;
  double _displayLevel = 0.0;
  HttpClient? _client;

  final AudioTrackPlayer _player = AudioTrackPlayer();
  final StreamController<double> _volumeController =
      StreamController.broadcast();
  final StreamController<String> _statusController =
      StreamController.broadcast();

  Stream<double> get volumeStream => _volumeController.stream;
  String _currentStatus = "";

  StreamSubscription? _subscription;

  AudioStreamer(this.audioUrl);

  Future<void> start() async {
    if (audioUrl.isEmpty) {
      return;
    }

    _client = HttpClient();

    await _player.start();

    _connect();
  }

  String get currentStatus => _currentStatus;

  void setStatus(String status) {
    _currentStatus = status;

    _statusController.add(status);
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

      setStatus("Audio connected");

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
      setStatus("Connection failed");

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
    final mono = Int16List.view(Uint8List.fromList(bytes).buffer);

    _updateVolumeWindow(mono);

    if (!audioEnabled) {
      setStatus("Audio muted");
      return;
    } else {
      setStatus("");
    }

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

  void _updateVolumeWindow(Int16List samples) {
    for (final sample in samples) {
      _levelBuffer.add(sample.toDouble());
    }

    while (_levelBuffer.length >= levelWindowSamples) {
      final window = _levelBuffer.sublist(0, levelWindowSamples);

      _levelBuffer.removeRange(0, levelWindowSamples);

      _calculateLevel(window);
    }
  }

  void _calculateLevel(List<double> window) {
    //--------------------------------
    // Remove DC offset
    //--------------------------------

    double mean = 0;

    for (final sample in window) {
      mean += sample;
    }

    mean /= window.length;

    //--------------------------------
    // RMS
    //--------------------------------

    double sumSquares = 0;

    for (final sample in window) {
      final centred = sample - mean;

      sumSquares += centred * centred;
    }

    final rms = sqrt(sumSquares / window.length);

    //--------------------------------
    // dBFS
    //--------------------------------

    double dbfs;

    if (rms <= 0.0) {
      dbfs = -60.0;
    } else {
      dbfs = 20.0 * log(rms / 32768.0) / ln10;
    }

    //--------------------------------
    // Convert to 0-1
    //--------------------------------

    double level = (dbfs + 60.0) / 40.0;

    level = level.clamp(0.0, 1.0);

    //--------------------------------
    // Fast attack
    //--------------------------------

    final alpha = level > _displayLevel ? 0.8 : 0.4;

    _displayLevel += alpha * (level - _displayLevel);

    _volumeController.add(_displayLevel);

    // print(
    //   "rms=$rms "
    //   "dbfs=${dbfs.toStringAsFixed(1)} "
    //   "level=${_displayLevel.toStringAsFixed(2)}",
    // );
  }

  void dispose() {
    stop();

    _volumeController.close();

    _statusController.close();
  }
}
