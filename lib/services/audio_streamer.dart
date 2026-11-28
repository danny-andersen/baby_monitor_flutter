import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

class AudioStreamer {
  String audioUrl;

  bool audioEnabled = true;

  final HttpClient _client = HttpClient();

  StreamSubscription? _subscription;

  final StreamController<double> volumeController =
      StreamController.broadcast();

  Stream<double> get volumeStream => volumeController.stream;

  double _displayLevel = 0.0;

  final StreamController<String> statusController =
      StreamController.broadcast();

  AudioStreamer(this.audioUrl);

  final List<int> _meterBuffer = [];

  Future<void> start() async {
    statusController.add("Connecting");

    try {
      final request = await _client.getUrl(Uri.parse(audioUrl));

      final response = await request.close();

      statusController.add("Connected");

      _subscription = response.listen(
        _processChunk,

        onDone: reconnect,

        onError: (_) {
          reconnect();
        },
      );
    } catch (e) {
      statusController.add("Connection Failed");

      reconnect();
    }
  }

  Future<void> changeAudioUrl(String newUrl) async {
    if (newUrl.isEmpty) {
      return;
    }

    await stop();

    audioUrl = newUrl;

    await start();
  }

  void _processChunk(List<int> data) {
    if (!audioEnabled) {
      return;
    }

    final samples = Int16List.view(Uint8List.fromList(data).buffer);

    _meterBuffer.addAll(data);

    const samplesNeeded = 1600;

    while (_meterBuffer.length >= samplesNeeded * 2) {
      final pcm = Int16List.view(
        Uint8List.fromList(_meterBuffer.sublist(0, samplesNeeded * 2)).buffer,
      );

      _updateLevel(pcm);

      _meterBuffer.removeRange(0, samplesNeeded * 2);
    }

    _playSamples(samples);
  }

  void _updateLevel(Int16List samples) {
    double squares = 0;

    for (final s in samples) {
      squares += s * s;
    }

    final rms = sqrt(squares / samples.length);

    double dbfs;

    if (rms <= 0) {
      dbfs = -60.0;
    } else {
      dbfs = 20.0 * log(rms / 32768.0) / ln10;
    }

    double level = (dbfs + 60.0) / 40.0;

    level = level.clamp(0.0, 1.0);

    // Fast attack / slow decay
    final alpha = level > _displayLevel ? 0.8 : 0.4;

    _displayLevel += alpha * (level - _displayLevel);

    volumeController.add(_displayLevel);
  }

  void _playSamples(Int16List samples) {
    // AudioTrack write
    // using flutter_pcm_sound
  }

  Future<void> reconnect() async {
    statusController.add("Waiting for Audio");

    await Future.delayed(const Duration(seconds: 2));

    start();
  }

  Future<void> stop() async {
    await _subscription?.cancel();

    statusController.add("Stopped");
  }
}
