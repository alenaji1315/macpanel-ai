import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/system_metrics.dart';

/// Simulated Mac agent data source for Demo Mode.
class MockAgentService extends ChangeNotifier {
  MockAgentService({bool autoStart = true, int intervalMs = 1000})
      : _intervalMs = intervalMs.clamp(250, 10000) {
    _seedHistory();
    _currentMetrics = _buildMetrics(
      cpuPercent: 28.4,
      gpuPercent: 18.0,
      memoryPercent: 61.5,
      downloadBps: 2.4 * 1024 * 1024,
      uploadBps: 420 * 1024,
    );
    if (autoStart) {
      start();
    }
  }

  static const int _historyLength = 30;
  static const int _totalRamBytes = 16 * 1024 * 1024 * 1024;
  static const int _totalStorageBytes = 500 * 1024 * 1024 * 1024;
  static const int _usedStorageBytes = 242 * 1024 * 1024 * 1024;

  final Random _random = Random(42);
  Timer? _timer;
  int _intervalMs;

  late SystemMetrics _currentMetrics;
  final List<double> _cpuHistory = [];
  final List<double> _memoryHistory = [];
  final List<double> _downloadHistory = [];
  final List<double> _uploadHistory = [];

  bool _isStreaming = false;
  double _volume = 64;
  bool _isMuted = false;
  bool _isPlaying = true;
  String _nowPlayingTitle = 'Lo-Fi Coding Mix';
  String _nowPlayingArtist = 'Apple Music · Mac';
  int _trackIndex = 0;

  static const List<(String, String)> _demoTracks = [
    ('Lo-Fi Coding Mix', 'Apple Music · Mac'),
    ('Skyline Drift', 'Spotify · Mac'),
    ('Ambient Focus Waves', 'Apple Music · Mac'),
  ];

  final String macName = 'MacBook Pro';
  final bool isDemoMode = true;

  int get intervalMs => _intervalMs;
  SystemMetrics get metrics => _currentMetrics;
  List<double> get cpuHistory => List.unmodifiable(_cpuHistory);
  List<double> get memoryHistory => List.unmodifiable(_memoryHistory);
  List<double> get downloadHistory => List.unmodifiable(_downloadHistory);
  List<double> get uploadHistory => List.unmodifiable(_uploadHistory);
  bool get isStreaming => _isStreaming;
  double get volume => _volume;
  bool get isMuted => _isMuted;
  bool get isPlaying => _isPlaying;
  String get nowPlayingTitle => _nowPlayingTitle;
  String get nowPlayingArtist => _nowPlayingArtist;

  String get aiInsightText {
    final cpu = _currentMetrics.cpu.percent;
    final mem = _currentMetrics.memory.percent;
    if (cpu >= 70) {
      return 'CPU load is elevated (${cpu.toStringAsFixed(0)}%). Consider closing idle background apps.';
    }
    if (mem >= 75) {
      return 'Memory usage is high (${mem.toStringAsFixed(0)}%). Browser tabs or Docker may be growing.';
    }
    return 'Your Mac is running smoothly. Thermals and memory pressure look balanced.';
  }

  void _seedHistory() {
    _cpuHistory
      ..clear()
      ..addAll([
        22, 25, 29, 24, 31, 27, 26, 30, 34, 29,
        24, 28, 33, 27, 25, 29, 32, 26, 29, 28.4,
      ]);
    _memoryHistory
      ..clear()
      ..addAll([
        58, 58.4, 59, 59.2, 60, 60.4, 60.1, 61, 61.5, 61.2,
        60.8, 61.1, 61.9, 62.1, 61.6, 61.2, 61.8, 61.4, 61.7, 61.5,
      ]);
    _downloadHistory
      ..clear()
      ..addAll([
        1.2, 1.8, 1.5, 2.3, 2.9, 2.1, 1.7, 2.6, 3.2, 2.8,
        2.0, 2.5, 3.0, 2.4, 1.9, 2.7, 3.1, 2.2, 2.6, 2.4,
      ].map((mb) => mb * 1024 * 1024));
    _uploadHistory
      ..clear()
      ..addAll([
        0.25, 0.31, 0.42, 0.38, 0.55, 0.48, 0.34, 0.45, 0.62, 0.51,
        0.39, 0.44, 0.58, 0.40, 0.33, 0.47, 0.52, 0.36, 0.44, 0.42,
      ].map((mb) => mb * 1024 * 1024));
  }

  SystemMetrics _buildMetrics({
    required double cpuPercent,
    required double gpuPercent,
    required double memoryPercent,
    required double downloadBps,
    required double uploadBps,
  }) {
    final clampedCpu = cpuPercent.clamp(6.0, 96.0);
    final clampedGpu = gpuPercent.clamp(2.0, 95.0);
    final clampedMem = memoryPercent.clamp(28.0, 92.0);
    final usedRam = (_totalRamBytes * (clampedMem / 100.0)).round();

    return SystemMetrics(
      cpu: CpuMetrics(
        percent: clampedCpu,
        perCore: [
          (clampedCpu + 11).clamp(4.0, 99.0),
          (clampedCpu + 6).clamp(4.0, 99.0),
          (clampedCpu - 2).clamp(4.0, 99.0),
          (clampedCpu - 6).clamp(4.0, 99.0),
          (clampedCpu + 3).clamp(4.0, 99.0),
          (clampedCpu - 9).clamp(4.0, 99.0),
          (clampedCpu - 12).clamp(4.0, 99.0),
          (clampedCpu + 1).clamp(4.0, 99.0),
        ],
        loadAvg: [
          double.parse((1.0 + clampedCpu / 32).toStringAsFixed(2)),
          double.parse((0.95 + clampedCpu / 36).toStringAsFixed(2)),
          double.parse((0.90 + clampedCpu / 40).toStringAsFixed(2)),
        ],
      ),
      gpu: GpuMetrics(percent: clampedGpu),
      memory: ByteUsageMetrics(
        percent: clampedMem,
        usedBytes: usedRam,
        totalBytes: _totalRamBytes,
      ),
      storage: const ByteUsageMetrics(
        percent: (_usedStorageBytes / _totalStorageBytes) * 100,
        usedBytes: _usedStorageBytes,
        totalBytes: _totalStorageBytes,
      ),
      network: NetworkMetrics(
        uploadBps: uploadBps.clamp(45 * 1024, 1.8 * 1024 * 1024),
        downloadBps: downloadBps.clamp(200 * 1024, 6.5 * 1024 * 1024),
      ),
      battery: const BatteryMetrics(percent: 82, pluggedIn: true),
      timestamp: DateTime.now(),
    );
  }

  void setIntervalMs(int value) {
    _intervalMs = value.clamp(250, 10000);
    if (_isStreaming) {
      _timer?.cancel();
      _timer = Timer.periodic(Duration(milliseconds: _intervalMs), (_) => tick());
    }
    notifyListeners();
  }

  void start() {
    if (_isStreaming) return;
    _isStreaming = true;
    _timer = Timer.periodic(Duration(milliseconds: _intervalMs), (_) {
      tick();
    });
    notifyListeners();
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    if (_isStreaming) {
      _isStreaming = false;
      notifyListeners();
    }
  }

  void toggleStreaming() {
    if (_isStreaming) {
      pause();
    } else {
      start();
    }
  }

  void tick() {
    final nextCpu = _currentMetrics.cpu.percent + (_random.nextDouble() * 12 - 5.6);
    final nextGpu = (_currentMetrics.gpu?.percent ?? 18.0) + (_random.nextDouble() * 10 - 4.8);
    final nextMem = _currentMetrics.memory.percent + (_random.nextDouble() * 2.4 - 1.15);
    final nextDown =
        _currentMetrics.network.downloadBps + (_random.nextDouble() * 1.1 - 0.5) * 1024 * 1024;
    final nextUp =
        _currentMetrics.network.uploadBps + (_random.nextDouble() * 0.28 - 0.13) * 1024 * 1024;

    _currentMetrics = _buildMetrics(
      cpuPercent: nextCpu,
      gpuPercent: nextGpu,
      memoryPercent: nextMem,
      downloadBps: nextDown,
      uploadBps: nextUp,
    );

    _push(_cpuHistory, _currentMetrics.cpu.percent);
    _push(_memoryHistory, _currentMetrics.memory.percent);
    _push(_downloadHistory, _currentMetrics.network.downloadBps);
    _push(_uploadHistory, _currentMetrics.network.uploadBps);
    notifyListeners();
  }

  void _push(List<double> series, double value) {
    series.add(value);
    if (series.length > _historyLength) {
      series.removeAt(0);
    }
  }

  void setVolume(double value) {
    _volume = value.clamp(0, 100);
    if (_volume > 0 && _isMuted) {
      _isMuted = false;
    }
    notifyListeners();
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    notifyListeners();
  }

  void togglePlayPause() {
    _isPlaying = !_isPlaying;
    notifyListeners();
  }

  void nextTrack() {
    _trackIndex = (_trackIndex + 1) % _demoTracks.length;
    _nowPlayingTitle = _demoTracks[_trackIndex].$1;
    _nowPlayingArtist = _demoTracks[_trackIndex].$2;
    notifyListeners();
  }

  void prevTrack() {
    _trackIndex = (_trackIndex - 1 + _demoTracks.length) % _demoTracks.length;
    _nowPlayingTitle = _demoTracks[_trackIndex].$1;
    _nowPlayingArtist = _demoTracks[_trackIndex].$2;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
