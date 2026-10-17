import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'auth_service.dart';
import 'transport.dart' as transport;

class RealtimeEvent {
  final String name;
  final dynamic data;
  const RealtimeEvent(this.name, this.data);
}

/// Live updates from the existing Socket.IO server. The server places each
/// authenticated socket in its user's room; MongoDB through the REST API
/// stays authoritative, so screens refresh from the API on these events.
class RealtimeService {
  static final instance = RealtimeService();
  static const _events = [
    'message:created',
    'message:sent',
    'message:status',
    'notification:created',
    'job:status',
    'bid:created',
    'bid:decision',
  ];

  final _controller = StreamController<RealtimeEvent>.broadcast();
  io.Socket? _socket;
  String? _userId;

  Stream<RealtimeEvent> get events => _controller.stream;
  bool get connected => _socket?.connected ?? false;

  /// Connects for the signed-in user; a different user reconnects.
  void connect() {
    final userId = AuthService.instance.user?['_id']?.toString();
    if (userId == null) return disconnect();
    if (_socket != null && _userId == userId) return;
    disconnect();
    _userId = userId;
    final bearer = transport.authHeaders()['Authorization'];
    final options = io.OptionBuilder()
        .setTransports(['websocket', 'polling'])
        .enableReconnection()
        .disableAutoConnect();
    if (bearer != null) {
      // Native clients authenticate with the session token; browsers use
      // the httpOnly cookie automatically.
      options
        ..setAuth({'token': bearer.replaceFirst('Bearer ', '')})
        ..setExtraHeaders({'Authorization': bearer});
    }
    final socket = io.io(AuthService.baseUrl, options.build());
    for (final name in _events) {
      socket.on(name, (data) => _controller.add(RealtimeEvent(name, data)));
    }
    // After a reconnect, missed events are recovered by refreshing from the API.
    socket.onReconnect(
        (_) => _controller.add(const RealtimeEvent('reconnect', null)));
    socket.connect();
    _socket = socket;
  }

  void disconnect() {
    _socket
      ?..clearListeners()
      ..dispose();
    _socket = null;
    _userId = null;
  }
}
