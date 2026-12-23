import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:collection';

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

  static const int blockSamples = 1024;
  static const int blockBytes = blockSamples * 2;

  static const int prebufferBlocks = 6;
  static const int maxQueueBlocks = 16;
  static const int fadeSamples = 160;

  double gain = 3.0;

  final List<int> _pendingPcm = [];
  final Queue<Int16List> _playbackQueue = Queue<Int16List>();

  bool _playbackStarted = false;
  bool _needFadeIn = true;
  bool _writerActive = false;
  int _playbackGeneration = 0;
  bool _prebuffering = true;
  int _queueUnderruns = 0;
  int _droppedBlocks = 0;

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

  void setAudioEnabled(bool enabled) {
    if (audioEnabled == enabled) return;

    audioEnabled = enabled;

    _resetPlaybackBuffer();

    if (enabled) {
      _startPlaybackIfReady();
    }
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

    _resetPlaybackBuffer();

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

    _pendingPcm.addAll(bytes);

    while (_pendingPcm.length >= blockBytes) {
      final raw = _pendingPcm.sublist(0, blockBytes);
      _pendingPcm.removeRange(0, blockBytes);

      final mono = Int16List(blockSamples);

      for (int i = 0; i < blockSamples; i++) {
        final lo = raw[i * 2];
        final hi = raw[i * 2 + 1];

        final unsigned = lo | (hi << 8);

        mono[i] = unsigned >= 0x8000 ? unsigned - 0x10000 : unsigned;
      }

      // Always update the meter, even when muted.
      _updateVolumeWindow(mono);

      if (!audioEnabled) {
        setStatus("Audio muted");
        continue;
      } else {
        setStatus("");
      }

      final stereo = _processPlaybackPcm(mono);

      if (_playbackQueue.length >= maxQueueBlocks) {
        _playbackQueue.removeFirst();
        _droppedBlocks++;

        print("Audio blocks dropped: $_droppedBlocks");
      }
      _playbackQueue.addLast(stereo);
    }

    _startPlaybackIfReady();
  }

  void _startPlaybackIfReady() {
    if (!_running || !audioEnabled || !microphoneEnabled) {
      return;
    }

    if (_writerActive) return;

    if (_prebuffering) {
      if (_playbackQueue.length < prebufferBlocks) {
        return;
      }

      // print(
      //   "Audio prebuffer complete: "
      //   "${_playbackQueue.length} blocks",
      // );

      _prebuffering = false;
      _needFadeIn = true;
    }

    _drainPlaybackQueue();
  }

  Future<void> _drainPlaybackQueue() async {
    if (_writerActive) return;

    _writerActive = true;
    final generation = _playbackGeneration;

    try {
      while (_running &&
          audioEnabled &&
          microphoneEnabled &&
          generation == _playbackGeneration) {
        if (_playbackQueue.isEmpty) {
          _queueUnderruns++;

          print(
            "Playback queue empty "
            "(count=$_queueUnderruns)",
          );

          _prebuffering = true;
          _needFadeIn = true;
          break;
        }

        final block = _playbackQueue.removeFirst();

        if (_needFadeIn) {
          _applyFadeIn(block);
          _needFadeIn = false;
        }

        await _player.write(block);
      }
    } catch (e) {
      print("Audio playback error: $e");

      _prebuffering = true;
      _needFadeIn = true;
    } finally {
      _writerActive = false;

      if (_running &&
          audioEnabled &&
          microphoneEnabled &&
          generation == _playbackGeneration &&
          _playbackQueue.length >= (_prebuffering ? prebufferBlocks : 1)) {
        _startPlaybackIfReady();
      }
    }
  }

  void _applyFadeIn(Int16List stereo) {
    final frames = min(fadeSamples, stereo.length ~/ 2);

    if (frames <= 1) return;

    for (int i = 0; i < frames; i++) {
      final factor = i / (frames - 1);

      stereo[i * 2] = (stereo[i * 2] * factor).round();

      stereo[i * 2 + 1] = (stereo[i * 2 + 1] * factor).round();
    }
  }

  Int16List _processPlaybackPcm(Int16List mono) {
    double mean = 0.0;

    for (final sample in mono) {
      mean += sample;
    }

    mean /= mono.length;

    final stereo = Int16List(mono.length * 2);

    for (int i = 0; i < mono.length; i++) {
      // Remove DC offset.
      double sample = mono[i].toDouble() - mean;

      // Apply playback gain.
      sample *= gain;

      // Saturate rather than wrap.
      final int output = sample.round().clamp(-32768, 32767).toInt();

      stereo[i * 2] = output;
      stereo[i * 2 + 1] = output;
    }

    return stereo;
  }

  void _resetPlaybackBuffer() {
    _playbackGeneration++;

    _pendingPcm.clear();
    _playbackQueue.clear();

    _playbackStarted = false;
    _needFadeIn = true;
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
