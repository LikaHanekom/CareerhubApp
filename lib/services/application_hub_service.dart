import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/signalr_client.dart';

import '../config/app_config.dart';

/// Thin wrapper around a SignalR HubConnection for the /applications
/// screen. Owns the connection lifecycle (connect/disconnect) and
/// forwards the 'ApplicationStatusUpdated' server event to whatever
/// callback the caller supplies — this class knows nothing about
/// Riverpod or the widget tree, so it can be unit tested or reused
/// independently of the provider that wraps it.
class ApplicationHubService {
  HubConnection? _hubConnection;

  /// Builds the connection, wires up event handlers, and starts it.
  /// Never throws: if the connection fails (server unreachable, hub not
  /// yet implemented on the API, etc.) this logs the failure and leaves
  /// the app in a working, real-time-free state rather than crashing.
  Future<void> connect(VoidCallback onApplicationUpdated) async {
    final hubUrl = '${AppConfig.apiBaseUrl}/hubs/applications';

    final hubConnection = HubConnectionBuilder()
        .withUrl(hubUrl)
        .withAutomaticReconnect()
        .build();

    hubConnection.on('ApplicationStatusUpdated', (List<Object?>? args) {
      onApplicationUpdated();
    });

    hubConnection.onclose(({error}) {
      debugPrint('ApplicationHubService: connection closed. $error');
    });

    hubConnection.onreconnecting(({error}) {
      debugPrint('ApplicationHubService: reconnecting... $error');
    });

    _hubConnection = hubConnection;

    try {
      await hubConnection.start();
      debugPrint('ApplicationHubService: connected to $hubUrl');
    } catch (e) {
      debugPrint('ApplicationHubService: connection failed: $e');
      debugPrint('ApplicationHubService: real-time updates are unavailable.');
      // Deliberately not re-thrown — a missing/unreachable hub should
      // degrade to "no real-time updates", not crash the screen.
    }
  }

  /// Stops the connection if one exists and clears the reference so a
  /// disposed service can't be accidentally reused.
  Future<void> disconnect() async {
    if (_hubConnection != null) {
      await _hubConnection!.stop();
      _hubConnection = null;
    }
  }
}