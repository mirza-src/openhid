import 'dart:async';
import 'dart:typed_data';

enum TransportType { androidBtHid, esp32Ble, hostReceiver }

enum HidConnectionState { disconnected, scanning, connecting, connected }

class LedState {
  final bool numLock;
  final bool capsLock;
  final bool scrollLock;

  const LedState({
    this.numLock = false,
    this.capsLock = false,
    this.scrollLock = false,
  });

  factory LedState.fromMask(int mask) => LedState(
        numLock: (mask & 0x01) != 0,
        capsLock: (mask & 0x02) != 0,
        scrollLock: (mask & 0x04) != 0,
      );

  @override
  bool operator ==(Object other) =>
      other is LedState &&
      other.numLock == numLock &&
      other.capsLock == capsLock &&
      other.scrollLock == scrollLock;

  @override
  int get hashCode => Object.hash(numLock, capsLock, scrollLock);
}

class RemoteTarget {
  final String id;
  final String name;
  final TransportType transport;
  final String? subtitle;
  final int? rssi;
  final String? host;
  final int? port;

  const RemoteTarget({
    required this.id,
    required this.name,
    required this.transport,
    this.subtitle,
    this.rssi,
    this.host,
    this.port,
  });
}

class TransportStatus {
  final HidConnectionState state;
  final String? targetName;
  final String? targetId;
  final String? error;

  const TransportStatus({
    required this.state,
    this.targetName,
    this.targetId,
    this.error,
  });
}

abstract class HidTransport {
  TransportType get type;
  Stream<TransportStatus> get statusStream;
  Stream<LedState> get ledStream;

  Future<void> initialize();
  Future<void> disconnect();
  Future<bool> sendKeyboardReport(Uint8List payload8);
  Future<bool> sendMouseReport(Uint8List payload5);
  Future<bool> sendConsumerReport(Uint8List payload2);
  Future<bool> releaseAll();
  Future<void> dispose();
}
