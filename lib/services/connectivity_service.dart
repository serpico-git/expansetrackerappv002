import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

// This class monitors the network status and exposes it as a stream.
class ConnectivityService {
  // A singleton instance to ensure only one monitor runs globally.
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;

  // Private constructor
  ConnectivityService._internal() {
    // 1. Start listening for network changes immediately upon creation.
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _updateConnectionStatus,
    );

    // 2. IMPORTANT: Get the initial status and push it to the stream immediately.
    _checkInitialConnection();
  }

  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _connectionChangeController =
      StreamController.broadcast();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  // Exposes the connection status as a stream. True = Online, False = Offline.
  Stream<bool> get connectionStatus => _connectionChangeController.stream;

  // Public method to get the current status immediately
  Future<bool> isOnline() async {
    final result = await _connectivity.checkConnectivity();
    // Consider mobile or wifi as online
    return result.contains(ConnectivityResult.mobile) ||
        result.contains(ConnectivityResult.wifi);
  }

  // New method to check and push the initial status
  void _checkInitialConnection() async {
    bool isConnected = await isOnline();
    _connectionChangeController.add(isConnected);
  }

  // Converts the ConnectivityResult list into a simple boolean and pushes it to the stream.
  void _updateConnectionStatus(List<ConnectivityResult> results) {
    // Note: connectivity_plus 7.x.x changed its return type from ConnectivityResult to List<ConnectivityResult>
    bool isConnected =
        results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
    _connectionChangeController.add(isConnected);
  }

  void dispose() {
    _connectivitySubscription.cancel();
    _connectionChangeController.close();
  }
}
