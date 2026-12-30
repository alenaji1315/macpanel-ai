import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/performance_insight.dart';
import '../models/shortcut_item.dart';
import '../models/system_metrics.dart';
import 'mock_agent_service.dart';

enum AgentConnectionStatus {
  demo,
  connecting,
  pairing,
  connected,
  reconnecting,
  error,
}

/// Manages either simulated demo data or a live authenticated WebSocket session
/// with the Python macOS desktop agent (docs/protocol.md v1).
class AgentClient extends ChangeNotifier {
  AgentClient({bool autoStartDemo = true})
      : _mock = MockAgentService(autoStart: autoStartDemo) {
    _mock.addListener(_onMockUpdate);
  }

  static const int _historyLength = 30;
  static const int _maxReconnectAttempts = 5;
  static const List<int> availableIntervalsMs = [500, 1000, 2000, 5000];

  final MockAgentService _mock;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  AgentConnectionStatus _status = AgentConnectionStatus.demo;
  String? _lastError;
  String? _liveMacName;
  String? _deviceId;
  String? _token;
  String _lastHost = '127.0.0.1';
  int _lastPort = 8765;
  bool _lastUseTls = false;
  String _lastDeviceName = 'Android Panel';
  int _intervalMs = 1000;
  int _reconnectAttempts = 0;
  int _sampleCount = 0;
  DateTime? _lastUpdatedAt;
  bool _manualDisconnect = false;
  int _commandSeq = 0;
  double? _liveVolume;
  bool? _liveMuted;
  void Function(String message, {bool isError})? onFeedback;
  void Function(List<Map<String, dynamic>> layouts)? onLayoutsLoaded;

  SystemMetrics? _liveMetrics;
  PerformanceInsights? _liveInsights;
  List<ProcessSummary> _liveProcesses = const [];
  List<ShortcutItem> _shortcuts = ShortcutItem.defaults();
  bool _loadingProcesses = false;
  final List<double> _liveCpuHistory = [];
  final List<double> _liveMemoryHistory = [];
  final List<double> _liveDownloadHistory = [];
  final List<double> _liveUploadHistory = [];

  AgentConnectionStatus get status => _status;
  String? get lastError => _lastError;
  bool get isDemoMode =>
      _status == AgentConnectionStatus.demo || _liveMetrics == null;
  bool get isConnected => _status == AgentConnectionStatus.connected;
  bool get isStreaming =>
      isConnected ||
      (_status == AgentConnectionStatus.demo && _mock.isStreaming);
  String get macName => _liveMacName ?? _mock.macName;
  String get lastHost => _lastHost;
  int get lastPort => _lastPort;
  bool get lastUseTls => _lastUseTls;
  int get intervalMs => _intervalMs;
  int get sampleCount => _sampleCount;
  DateTime? get lastUpdatedAt => _lastUpdatedAt;
  String? get pairedDeviceId => _deviceId;

  SystemMetrics get metrics =>
      (!isDemoMode && _liveMetrics != null) ? _liveMetrics! : _mock.metrics;

  List<double> get cpuHistory =>
      (!isDemoMode && _liveCpuHistory.length >= 2)
          ? List.unmodifiable(_liveCpuHistory)
          : _mock.cpuHistory;

  List<double> get memoryHistory =>
      (!isDemoMode && _liveMemoryHistory.length >= 2)
          ? List.unmodifiable(_liveMemoryHistory)
          : _mock.memoryHistory;

  List<double> get downloadHistory =>
      (!isDemoMode && _liveDownloadHistory.length >= 2)
          ? List.unmodifiable(_liveDownloadHistory)
          : _mock.downloadHistory;

  List<double> get uploadHistory =>
      (!isDemoMode && _liveUploadHistory.length >= 2)
          ? List.unmodifiable(_liveUploadHistory)
          : _mock.uploadHistory;

  double get volume =>
      (isConnected && _liveVolume != null) ? _liveVolume! : _mock.volume;
  bool get isMuted =>
      (isConnected && _liveMuted != null) ? _liveMuted! : _mock.isMuted;
  bool get isPlaying => _mock.isPlaying;
  String get nowPlayingTitle => _mock.nowPlayingTitle;
  String get nowPlayingArtist => _mock.nowPlayingArtist;

  static const List<ProcessSummary> _demoProcesses = [
    ProcessSummary(pid: 412, name: 'Google Chrome', cpuPercent: 12.4, memoryPercent: 18.2, memoryMb: 2980, status: 'running'),
    ProcessSummary(pid: 889, name: 'Code', cpuPercent: 6.1, memoryPercent: 11.5, memoryMb: 1884, status: 'sleeping'),
    ProcessSummary(pid: 174, name: 'WindowServer', cpuPercent: 8.3, memoryPercent: 4.1, memoryMb: 672, status: 'running'),
    ProcessSummary(pid: 1024, name: 'Terminal', cpuPercent: 1.8, memoryPercent: 1.2, memoryMb: 196, status: 'sleeping'),
    ProcessSummary(pid: 1188, name: 'Python (MacPanel Agent)', cpuPercent: 0.9, memoryPercent: 0.6, memoryMb: 98, status: 'running'),
    ProcessSummary(pid: 512, name: 'Finder', cpuPercent: 0.4, memoryPercent: 0.9, memoryMb: 147, status: 'sleeping'),
    ProcessSummary(pid: 620, name: 'Spotify', cpuPercent: 2.1, memoryPercent: 3.4, memoryMb: 556, status: 'sleeping'),
  ];

  bool get isLoadingProcesses => _loadingProcesses;

  List<ShortcutItem> get shortcuts => List.unmodifiable(_shortcuts);

  List<ProcessSummary> get runningProcesses =>
      (!isDemoMode && _liveProcesses.isNotEmpty)
          ? List.unmodifiable(_liveProcesses)
          : _demoProcesses;

  PerformanceInsights get insights =>
      (!isDemoMode && _liveInsights != null)
          ? _liveInsights!
          : PerformanceInsights.fromDemoMetrics(metrics);

  String get aiInsightText => insights.summary;

  void _onMockUpdate() {
    if (_status == AgentConnectionStatus.demo) {
      _sampleCount += 1;
      _lastUpdatedAt = _mock.metrics.timestamp;
      notifyListeners();
    }
  }

  void setIntervalMs(int value) {
    final clamped = value.clamp(250, 10000);
    if (_intervalMs == clamped) return;
    _intervalMs = clamped;
    _mock.setIntervalMs(clamped);
    if (_status == AgentConnectionStatus.connected) {
      _send('metrics.subscribe', {'interval_ms': _intervalMs});
    }
    notifyListeners();
  }

  void toggleStreaming() {
    if (_status == AgentConnectionStatus.demo) {
      _mock.toggleStreaming();
    } else if (_status == AgentConnectionStatus.connected) {
      _send('metrics.once', {});
    }
  }

  void setVolume(double value, {bool commit = true}) {
    final clamped = value.clamp(0.0, 100.0);
    if (isConnected) {
      _liveVolume = clamped;
      if (clamped > 0 && _liveMuted == true) {
        _liveMuted = false;
      }
      if (commit) {
        sendControl('volume.set', {'level': clamped.round()});
      }
      notifyListeners();
    } else {
      _mock.setVolume(clamped);
    }
  }

  void toggleMute() {
    if (isConnected) {
      final nextMuted = !isMuted;
      _liveMuted = nextMuted;
      sendControl('volume.mute', {'muted': nextMuted});
      notifyListeners();
    } else {
      _mock.toggleMute();
    }
  }

  void togglePlayPause() {
    if (isConnected) {
      sendControl('media.play_pause');
    } else {
      _mock.togglePlayPause();
    }
  }

  void nextTrack() {
    if (isConnected) {
      sendControl('media.next');
    } else {
      _mock.nextTrack();
    }
  }

  void prevTrack() {
    if (isConnected) {
      sendControl('media.prev');
    } else {
      _mock.prevTrack();
    }
  }

  /// Execute an allowlisted macOS action when paired, or prompt to connect.
  void executeAction(String action, String label,
      [Map<String, dynamic> params = const {}]) {
    if (isConnected) {
      sendControl(action, params);
    } else {
      onFeedback?.call(
        'Not connected — tap "Connect" on Slide 1 (USB or Wi-Fi).',
        isError: true,
      );
    }
  }

  void sendControl(String action, [Map<String, dynamic> params = const {}]) {
    if (!isConnected) return;
    _commandSeq += 1;
    _send(
      'control.execute',
      {'action': action, 'params': params},
      id: 'ctrl-$_commandSeq',
    );
  }

  void saveRemoteLayout(Map<String, dynamic> layoutJson) {
    if (!isConnected) {
      onFeedback?.call('Pair with your Mac to save layouts to SQLite.');
      return;
    }
    _commandSeq += 1;
    _send('layout.save', {'layout': layoutJson}, id: 'lay-$_commandSeq');
  }

  void fetchRemoteLayouts() {
    if (!isConnected) {
      onFeedback?.call('Pair with your Mac to load saved layouts.');
      return;
    }
    _commandSeq += 1;
    _send('layout.list', {}, id: 'lay-$_commandSeq');
  }

  void requestInsights() {
    if (!isConnected) return;
    _commandSeq += 1;
    _send('insights.get', {}, id: 'ins-$_commandSeq');
  }

  void requestProcesses({String sortBy = 'memory', int limit = 60}) {
    if (!isConnected) {
      onFeedback?.call('Demo mode — pair with your Mac to view live processes.');
      return;
    }
    _loadingProcesses = true;
    _commandSeq += 1;
    _send(
      'processes.list',
      {'sort_by': sortBy, 'limit': limit},
      id: 'proc-$_commandSeq',
    );
    notifyListeners();
  }

  void closeProcess(int pid, {bool force = false}) {
    if (!isConnected) {
      onFeedback?.call(
        'Pair with your Mac first to close running processes.',
        isError: true,
      );
      return;
    }
    sendControl('process.kill', {'pid': pid, 'force': force});
  }

  void fetchShortcuts() {
    if (!isConnected) return;
    _commandSeq += 1;
    _send('shortcuts.list', {}, id: 'sc-$_commandSeq');
  }

  void saveShortcuts(List<ShortcutItem> items) {
    _shortcuts = List<ShortcutItem>.from(items);
    if (isConnected) {
      _commandSeq += 1;
      _send(
        'shortcuts.save',
        {'shortcuts': [for (final s in _shortcuts) s.toJson()]},
        id: 'sc-$_commandSeq',
      );
    }
    notifyListeners();
  }

  Future<void> pairAndConnect({
    required String host,
    required int port,
    required String pairCode,
    String deviceName = 'Android Panel',
    bool useTls = false,
  }) async {
    _cancelReconnect();
    _manualDisconnect = false;
    _reconnectAttempts = 0;
    _lastHost = host.trim();
    _lastPort = port;
    _lastUseTls = useTls;
    _lastDeviceName =
        deviceName.trim().isEmpty ? 'Android Panel' : deviceName.trim();
    await _openSocket(pairCode: pairCode.trim(), isReconnect: false);
  }

  Future<void> _openSocket({
    required String pairCode,
    required bool isReconnect,
  }) async {
    await _closeSocket();
    _lastError = null;
    _status = isReconnect
        ? AgentConnectionStatus.reconnecting
        : AgentConnectionStatus.connecting;
    _mock.pause();
    notifyListeners();

    final scheme = _lastUseTls ? 'wss' : 'ws';
    final uri = Uri.parse('$scheme://$_lastHost:$_lastPort');

    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      await channel.ready;

      _status = AgentConnectionStatus.pairing;
      notifyListeners();

      _subscription = channel.stream.listen(
        (raw) => _handleMessage(
          raw,
          pairCode: pairCode,
          deviceName: _lastDeviceName,
        ),
        onError: (Object err) {
          _handleDisconnect('Connection error: $err', allowRetry: true);
        },
        onDone: () {
          if (!_manualDisconnect && _status != AgentConnectionStatus.demo) {
            _handleDisconnect('Disconnected from Mac agent.', allowRetry: true);
          }
        },
      );
    } catch (_) {
      _handleDisconnect('Could not reach $uri', allowRetry: isReconnect);
    }
  }

  Future<void> switchToDemo() async {
    _manualDisconnect = true;
    _cancelReconnect();
    await _closeSocket();
    _liveMetrics = null;
    _liveMacName = null;
    _liveCpuHistory.clear();
    _liveMemoryHistory.clear();
    _liveDownloadHistory.clear();
    _liveUploadHistory.clear();
    _lastError = null;
    _reconnectAttempts = 0;
    _status = AgentConnectionStatus.demo;
    _mock.start();
    notifyListeners();
  }

  void _send(String type, Map<String, dynamic> payload, {String? id}) {
    final channel = _channel;
    if (channel == null) return;
    final envelope = <String, dynamic>{
      'version': 1,
      'type': type,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'payload': payload,
    };
    if (id != null) {
      envelope['id'] = id;
    }
    channel.sink.add(jsonEncode(envelope));
  }

  void _handleMessage(
    dynamic raw, {
    required String pairCode,
    required String deviceName,
  }) {
    if (raw is! String) return;
    Map<String, dynamic> msg;
    try {
      msg = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final type = msg['type'] as String? ?? '';
    final payload = (msg['payload'] as Map<String, dynamic>? ?? const {});

    switch (type) {
      case 'agent.welcome':
        _liveMacName = payload['mac_name'] as String?;
        final authRequired = payload['auth_required'] as bool? ?? true;
        if (!authRequired) {
          _markConnected();
        } else if (_deviceId != null && _token != null && pairCode.isEmpty) {
          _send('auth.login', {'device_id': _deviceId, 'token': _token});
        } else if (pairCode.isNotEmpty) {
          _send('auth.pair_request', {
            'device_name': deviceName,
            'pair_code': pairCode,
          });
        } else {
          // One-tap native macOS Allow/Deny popup (no 6-digit code required!)
          _send('auth.approve_request', {'device_name': deviceName});
        }
        notifyListeners();
      case 'auth.approval_pending':
        _status = AgentConnectionStatus.pairing;
        final msg = payload['message'] as String? ??
            'Click Allow on your Mac popup to connect.';
        onFeedback?.call(msg);
        notifyListeners();
      case 'auth.pair_response':
        _deviceId = payload['device_id'] as String?;
        _token = payload['token'] as String?;
        _liveMacName = payload['mac_name'] as String? ?? _liveMacName;
        _markConnected();
        notifyListeners();
      case 'auth.ok':
        _liveMacName = payload['mac_name'] as String? ?? _liveMacName;
        _markConnected();
        notifyListeners();
      case 'metrics.update':
        final parsed = SystemMetrics.fromJson(payload);
        _liveMetrics = parsed;
        final rawInsights = payload['insights'];
        if (rawInsights is Map<String, dynamic>) {
          _liveInsights = PerformanceInsights.fromJson(
            rawInsights,
            fallbackProcesses: _liveInsights?.topProcesses ?? const [],
          );
        }
        _sampleCount += 1;
        _lastUpdatedAt = parsed.timestamp;
        _push(_liveCpuHistory, parsed.cpu.percent);
        _push(_liveMemoryHistory, parsed.memory.percent);
        _push(_liveDownloadHistory, parsed.network.downloadBps);
        _push(_liveUploadHistory, parsed.network.uploadBps);
        notifyListeners();
      case 'insights.update':
        _liveInsights = PerformanceInsights.fromJson(payload);
        notifyListeners();
      case 'processes.update':
        final rawList = (payload['processes'] as List<dynamic>? ?? const []);
        _liveProcesses = [
          for (final item in rawList)
            if (item is Map<String, dynamic>) ProcessSummary.fromJson(item),
        ];
        _loadingProcesses = false;
        notifyListeners();
      case 'control.ack':
        final action = payload['action'] as String? ?? '';
        final state = (payload['state'] as Map<String, dynamic>? ?? const {});
        if (state['volume'] is num) {
          _liveVolume = (state['volume'] as num).toDouble().clamp(0, 100);
        }
        if (state['muted'] is bool) {
          _liveMuted = state['muted'] as bool;
        }
        final message = state['message'] as String?;
        if (message != null && action != 'volume.get') {
          onFeedback?.call(message);
        }
        if (action == 'process.kill') {
          Future<void>.delayed(
            const Duration(milliseconds: 450),
            () {
              if (isConnected) requestProcesses();
            },
          );
        }
        notifyListeners();
      case 'shortcuts.update':
        final rawList = (payload['shortcuts'] as List<dynamic>? ?? const []);
        if (rawList.isNotEmpty) {
          _shortcuts = [
            for (final item in rawList)
              if (item is Map<String, dynamic>) ShortcutItem.fromJson(item),
          ];
          notifyListeners();
        }
      case 'layout.saved':
        onFeedback?.call('Layout synced to Mac SQLite database.');
      case 'layout.list_response':
        final rawLayouts = (payload['layouts'] as List<dynamic>? ?? const []);
        final layouts = [
          for (final item in rawLayouts)
            if (item is Map<String, dynamic>) item,
        ];
        onLayoutsLoaded?.call(layouts);
        onFeedback?.call('Loaded ${layouts.length} layout(s) from Mac.');
      case 'error':
        final code = payload['code'] as String? ?? 'ERROR';
        final message = payload['message'] as String? ?? 'Agent error.';
        _lastError = '$code: $message';
        if (code == 'INVALID_ACTION' ||
            code == 'INVALID_PARAM' ||
            code == 'CONTROL_FAILED') {
          onFeedback?.call(message, isError: true);
        } else if (code == 'INVALID_PAIR_CODE' ||
            code == 'UNAUTHORIZED' ||
            code == 'PAIR_DENIED') {
          _manualDisconnect = true;
          _cancelReconnect();
          _status = AgentConnectionStatus.error;
          unawaited(_closeSocket());
        }
        notifyListeners();
    }
  }

  void _markConnected() {
    _status = AgentConnectionStatus.connected;
    _lastError = null;
    _reconnectAttempts = 0;
    _send('metrics.subscribe', {'interval_ms': _intervalMs});
    sendControl('volume.get');
    fetchShortcuts();
    requestProcesses();
  }

  void _push(List<double> series, double value) {
    series.add(value);
    if (series.length > _historyLength) {
      series.removeAt(0);
    }
  }

  void _handleDisconnect(String reason, {required bool allowRetry}) {
    _lastError = reason;
    unawaited(_closeSocket());

    final canRetry = allowRetry &&
        !_manualDisconnect &&
        _deviceId != null &&
        _token != null &&
        _reconnectAttempts < _maxReconnectAttempts;

    if (canRetry) {
      _reconnectAttempts += 1;
      _status = AgentConnectionStatus.reconnecting;
      final delaySeconds = _reconnectAttempts * 2;
      _cancelReconnect();
      _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
        if (!_manualDisconnect) {
          unawaited(_openSocket(pairCode: '', isReconnect: true));
        }
      });
    } else {
      _status = AgentConnectionStatus.error;
    }
    notifyListeners();
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  Future<void> _closeSocket() async {
    final sub = _subscription;
    _subscription = null;
    await sub?.cancel();
    final channel = _channel;
    _channel = null;
    await channel?.sink.close();
  }

  @override
  void dispose() {
    _manualDisconnect = true;
    _cancelReconnect();
    _mock.removeListener(_onMockUpdate);
    _mock.dispose();
    unawaited(_closeSocket());
    super.dispose();
  }
}
