import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:multicast_dns/multicast_dns.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../protocol/hid_reports.dart';
import 'hid_transport.dart';

class HostReceiverTransport implements HidTransport {
  static const String mdnsService = '_openhid._tcp.local';

  final _statusCtrl = StreamController<TransportStatus>.broadcast();
  final _ledCtrl = StreamController<LedState>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  bool _authenticated = false;

  @override
  TransportType get type => TransportType.hostReceiver;

  @override
  Stream<TransportStatus> get statusStream => _statusCtrl.stream;

  @override
  Stream<LedState> get ledStream => _ledCtrl.stream;

  @override
  Future<void> initialize() async {}

  Future<List<RemoteTarget>> discoverHosts({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final results = <String, RemoteTarget>{};
    final client = MDnsClient();
    try {
      await client.start();
      await for (final PtrResourceRecord ptr in client
          .lookup<PtrResourceRecord>(ResourceRecordQuery.serverPointer(mdnsService))
          .timeout(timeout, onTimeout: (sink) => sink.close())) {
        await for (final SrvResourceRecord srv in client
            .lookup<SrvResourceRecord>(ResourceRecordQuery.service(ptr.domainName))
            .timeout(const Duration(seconds: 1), onTimeout: (sink) => sink.close())) {
          await for (final IPAddressResourceRecord ip in client
              .lookup<IPAddressResourceRecord>(ResourceRecordQuery.addressIPv4(srv.target))
              .timeout(const Duration(seconds: 1), onTimeout: (sink) => sink.close())) {
            final cleanName = ptr.domainName.replaceAll('.$mdnsService', '');
            final id = '${ip.address.address}:${srv.port}';
            results[id] = RemoteTarget(
              id: id,
              name: cleanName,
              transport: TransportType.hostReceiver,
              subtitle: id,
              host: ip.address.address,
              port: srv.port,
            );
          }
        }
      }
    } catch (_) {
      // mDNS can fail on restricted Wi-Fi networks; manual host entry remains available.
    } finally {
      client.stop();
    }
    return results.values.toList();
  }

  Future<String> connect({
    required String host,
    required int port,
    required String pin,
    String? deviceName,
  }) async {
    await disconnect();
    _statusCtrl.add(TransportStatus(
      state: HidConnectionState.connecting,
      targetId: '$host:$port',
      targetName: host,
    ));

    final uri = Uri.parse('ws://$host:$port/ws');
    final channel = WebSocketChannel.connect(uri);
    await channel.ready;
    _channel = channel;

    final authCompleter = Completer<String>();
    _sub = channel.stream.listen(
      (msg) {
        if (!_authenticated && msg is String) {
          try {
            final map = jsonDecode(msg) as Map<String, dynamic>;
            if (map['type'] == 'ok') {
              _authenticated = true;
              final remoteHost = map['host'] as String? ?? host;
              final remoteOs = map['os'] as String? ?? '';
              final label = remoteOs.isNotEmpty ? '$remoteHost ($remoteOs)' : remoteHost;
              _statusCtrl.add(TransportStatus(
                state: HidConnectionState.connected,
                targetId: '$host:$port',
                targetName: label,
              ));
              if (!authCompleter.isCompleted) {
                authCompleter.complete(label);
              }
            }
          } catch (e) {
            if (!authCompleter.isCompleted) authCompleter.completeError(e);
          }
        } else if (msg is List<int>) {
          if (msg.length >= 2 && msg[0] == HidReports.frameLedState) {
            _ledCtrl.add(LedState.fromMask(msg[1]));
          }
        }
      },
      onError: (Object err) {
        if (!authCompleter.isCompleted) authCompleter.completeError(err);
        _authenticated = false;
        _statusCtrl.add(TransportStatus(
          state: HidConnectionState.disconnected,
          error: err.toString(),
        ));
      },
      onDone: () {
        final code = channel.closeCode;
        final errMsg = code == 4001 ? 'Invalid PIN' : null;
        if (!authCompleter.isCompleted) {
          authCompleter.completeError(Exception(errMsg ?? 'Connection closed'));
        }
        _authenticated = false;
        _statusCtrl.add(TransportStatus(
          state: HidConnectionState.disconnected,
          error: errMsg,
        ));
      },
    );

    final localName = deviceName ?? Platform.operatingSystem;
    channel.sink.add(jsonEncode({
      'type': 'auth',
      'pin': pin,
      'device': localName,
    }));

    return authCompleter.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () async {
        await disconnect();
        throw TimeoutException('Host receiver did not respond to auth handshake');
      },
    );
  }

  Future<bool> _sendBinary(Uint8List frame) async {
    final ch = _channel;
    if (ch == null || !_authenticated) return false;
    try {
      ch.sink.add(frame);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> sendKeyboardReport(Uint8List payload8) {
    final frame = Uint8List(9);
    frame[0] = HidReports.frameKeyboard;
    frame.setRange(1, 9, payload8);
    return _sendBinary(frame);
  }

  @override
  Future<bool> sendMouseReport(Uint8List payload5) {
    final frame = Uint8List(6);
    frame[0] = HidReports.frameMouse;
    frame.setRange(1, 6, payload5);
    return _sendBinary(frame);
  }

  @override
  Future<bool> sendConsumerReport(Uint8List payload2) {
    final frame = Uint8List(3);
    frame[0] = HidReports.frameConsumer;
    frame.setRange(1, 3, payload2);
    return _sendBinary(frame);
  }

  @override
  Future<bool> releaseAll() => _sendBinary(HidReports.frameReleaseAllReport());

  @override
  Future<void> disconnect() async {
    if (_authenticated) {
      await releaseAll();
    }
    _authenticated = false;
    await _sub?.cancel();
    _sub = null;
    await _channel?.sink.close();
    _channel = null;
    _statusCtrl.add(const TransportStatus(state: HidConnectionState.disconnected));
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _statusCtrl.close();
    await _ledCtrl.close();
  }
}
