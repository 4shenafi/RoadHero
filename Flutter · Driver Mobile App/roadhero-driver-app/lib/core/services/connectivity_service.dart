import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Global connectivity service. Provides a stream of online/offline status.
/// Used by cubits to decide whether to attempt network calls.
class ConnectivityService {
  final Connectivity _connectivity;
  late final StreamController<bool> _controller;
  StreamSubscription? _sub;

  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity() {
    _controller = StreamController<bool>.broadcast();
    _sub = _connectivity.onConnectivityChanged.listen((results) {
      final isOnline = results.any((r) => r != ConnectivityResult.none);
      _controller.add(isOnline);
    });
  }

  /// Stream of connectivity changes. `true` = online, `false` = offline.
  Stream<bool> get onConnectivityChanged => _controller.stream;

  /// Check current connectivity (one-shot).
  Future<bool> get isConnected async {
    final results = await _connectivity.checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  void dispose() {
    _sub?.cancel();
    _controller.close();
  }
}
