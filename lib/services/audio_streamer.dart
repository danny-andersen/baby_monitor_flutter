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
  bool microphoneEnabled = true;
  double _displayLevel = 0.0;
  HttpClient? _client;

  DateTime _lastPacketTime = DateTime.now();
  Timer? _watchdog;

  bool _running = false;
  bool _connected = false;
  bool _connecting = false;
  bool _disposed = false;
  Timer? _reconnectTimer;
  bool get isRunning => _running;
  bool get isConnected => _connected;

  final AudioTrackPlayer _player = AudioTrackPlayer();
  final StreamController<double> _volumeController =
      StreamController.broadcast();

  Stream<double> get volumeStream => _volumeController.stream;
  String _currentStatus = "Audio stream unavailable";

  StreamSubscription? _subscription;

  AudioStreamer(this.audioUrl);

  Future<void> start() async {
    if (_running) {
      return;
    }
    if (audioUrl.isEmpty) {
      setStatus("No audio URL");
      _volumeController.add(0.0);
      return;
    }
    if (!microphoneEnabled) {
      setStatus("Audio switched off");
      _volumeController.add(0.0);
      return;
    }
    if (_disposed) {
      _volumeController.add(0.0);
      return;
    }
    _running = true;

    setStatus("Starting audio...");
    // print("Starting audio streamer with URL: $audioUrl");

    await _player.start();

    _scheduleReconnect();
  }

  String get currentStatus => _currentStatus;

  void setStatus(String status) {
    _currentStatus = status;
  }

  void setMicrophoneEnabled(int enabled) {
    microphoneEnabled = enabled == 1;
    if (enabled == 0) {
      setStatus("Microphone switched off");
    } else if (enabled == -1) {
      setStatus("Audio stream unavailable");
    }
  }

  Future<void> stop() async {
    if (!isRunning) {
      return;
    }
    // print("Stopping audio");
    _watchdog?.cancel();
    _watchdog = null;

    _running = false;
    _connected = false;
    _connecting = false;

    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    await _subscription?.cancel();
    _subscription = null;

    _client?.close(force: true);
    _client = null;

    await _player.stop();

    setStatus("Audio stopped");
    _volumeController.add(0.0);
  }

  Future<void> changeAudioUrl(String newUrl) async {
    if (newUrl.isEmpty) {
      return;
    }
    await stop();
    audioUrl = newUrl;
    await start();
  }

  Future<void> _connect() async {
    if (!microphoneEnabled) {
      _volumeController.add(0.0);
      return;
    }
    if (_disposed) {
      _volumeController.add(0.0);
      return;
    }

    if (_connecting || _connected || audioUrl.isEmpty) {
      return;
    }

    _connecting = true;
    // print("Attempting to connect to audio stream at $audioUrl");
    setStatus("Connecting to Remote Audio...");
    try {
      _client = HttpClient();

      final request = await _client!
          .getUrl(Uri.parse(audioUrl))
          .timeout(const Duration(seconds: 3));

      final response = await request.close().timeout(
        const Duration(seconds: 3),
      );

      _connected = true;
      _connecting = false;

      _lastPacketTime = DateTime.now();

      _watchdog?.cancel();

      _watchdog = Timer.periodic(const Duration(seconds: 2), (_) {
        final age = DateTime.now().difference(_lastPacketTime);

        if (age > const Duration(seconds: 10)) {
          // print("Audio watchdog timeout");
          _volumeController.add(0.0);
          _watchdog?.cancel();
          _watchdog = null;
          if (microphoneEnabled) {
            setStatus("Audio stream connection lost,\n reconnecting...");
            _forceReconnect();
          }
        }
      });
      // print("Connected to audio stream at $audioUrl");
      setStatus("Audio connected");

      _subscription = response.listen(
        _processChunk,

        onDone: () {
          _connected = false;
          _connecting = false;
          _volumeController.add(0.0);
          setStatus("Audio connection closed");
          // print("Audio stream connection closed");
          _scheduleReconnect();
        },

        onError: (error) {
          _connected = false;
          _connecting = false;
          _volumeController.add(0.0);
          setStatus("Audio connection failed");
          // print("Audio stream connection error:\n $error");
          _scheduleReconnect();
        },
      );
    } catch (e) {
      _connected = false;
      _connecting = false;
      _volumeController.add(0.0);
      setStatus("Audio connection failed");
      // print("Failed to connect to audio stream at $audioUrl $e");
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  Future<void> _forceReconnect() async {
    if (_connecting) {
      return;
    }
    // print("Force reconnect");
    _connected = false;
    await _subscription?.cancel();
    _subscription = null;
    _client?.close(force: true);
    _client = null;

    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (!_running || _disposed || !microphoneEnabled) {
      _volumeController.add(0.0);
      return;
    }

    if (_reconnectTimer != null && _reconnectTimer!.isActive) {
      return;
    }

    _connected = false;

    setStatus("Reconnecting to audio");

    // print("Scheduling reconnect to audio stream at $audioUrl in 3 seconds");

    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      _reconnectTimer = null;

      if (_running && !_disposed && microphoneEnabled) {
        _connect();
      }
    });
  }

  void _processChunk(List<int> bytes) {
    _lastPacketTime = DateTime.now();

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
    _disposed = true;
    stop();
    _volumeController.close();
  }
}
