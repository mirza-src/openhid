import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../protocol/hid_reports.dart';
import 'hid_transport.dart';

class Esp32BleTransport implements HidTransport {
  static const String serviceUuid = '7a500001-c4b2-4e8a-9f1d-0e4268696401';
  static const String txCharUuid = '7a500002-c4b2-4e8a-9f1d-0e4268696401';
  static const String rxCharUuid = '7a500003-c4b2-4e8a-9f1d-0e4268696401';

  final _statusCtrl = StreamController<TransportStatus>.broadcast();
  final _ledCtrl = StreamController<LedState>.broadcast();

  BluetoothDevice? _device;
  BluetoothCharacteristic? _txChar;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<int>>? _rxSub;

  @override
  TransportType get type => TransportType.esp32Ble;

  @override
  Stream<TransportStatus> get statusStream => _statusCtrl.stream;

  @override
  Stream<LedState> get ledStream => _ledCtrl.stream;

  @override
  Future<void> initialize() async {}

  Future<List<RemoteTarget>> scan({Duration timeout = const Duration(seconds: 5)}) async {
    final found = <String, RemoteTarget>{};
    final sub = FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        final id = r.device.remoteId.str;
        final name = r.advertisementData.advName.isNotEmpty
            ? r.advertisementData.advName
            : (r.device.platformName.isNotEmpty ? r.device.platformName : 'OpenHID Bridge');
        found[id] = RemoteTarget(
          id: id,
          name: name,
          transport: TransportType.esp32Ble,
          subtitle: id,
          rssi: r.rssi,
        );
      }
    });

    try {
      await FlutterBluePlus.startScan(
        withServices: [Guid(serviceUuid)],
        timeout: timeout,
      );
      await Future<void>.delayed(timeout);
    } finally {
      await FlutterBluePlus.stopScan();
      await sub.cancel();
    }
    return found.values.toList();
  }

  Future<void> connect(RemoteTarget target) async {
    await disconnect();
    final device = BluetoothDevice.fromId(target.id);
    _statusCtrl.add(TransportStatus(
      state: HidConnectionState.connecting,
      targetId: target.id,
      targetName: target.name,
    ));

    try {
      await device.connect(timeout: const Duration(seconds: 10));
      _device = device;

      _connSub = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _txChar = null;
          _rxSub?.cancel();
          _statusCtrl.add(const TransportStatus(state: HidConnectionState.disconnected));
        }
      });

      final services = await device.discoverServices();
      final targetSvc = services.where(
        (s) => s.uuid == Guid(serviceUuid),
      ).firstOrNull;
      if (targetSvc == null) {
        throw Exception('OpenHID GATT service not found on ${target.name}');
      }

      _txChar = targetSvc.characteristics
          .where((c) => c.uuid == Guid(txCharUuid))
          .firstOrNull;
      final rxChar = targetSvc.characteristics
          .where((c) => c.uuid == Guid(rxCharUuid))
          .firstOrNull;

      if (_txChar == null) {
        throw Exception('OpenHID TX characteristic missing');
      }

      if (rxChar != null) {
        await rxChar.setNotifyValue(true);
        _rxSub = rxChar.onValueReceived.listen((bytes) {
          if (bytes.length >= 2 && bytes[0] == HidReports.frameLedState) {
            _ledCtrl.add(LedState.fromMask(bytes[1]));
          }
        });
      }

      _statusCtrl.add(TransportStatus(
        state: HidConnectionState.connected,
        targetId: target.id,
        targetName: target.name,
      ));
    } catch (e) {
      await disconnect();
      _statusCtrl.add(TransportStatus(
        state: HidConnectionState.disconnected,
        error: e.toString(),
      ));
      rethrow;
    }
  }

  Future<bool> _writeFrame(Uint8List frame) async {
    final tx = _txChar;
    if (tx == null) return false;
    try {
      await tx.write(
        frame,
        withoutResponse: tx.properties.writeWithoutResponse,
      );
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
    return _writeFrame(frame);
  }

  @override
  Future<bool> sendMouseReport(Uint8List payload5) {
    final frame = Uint8List(6);
    frame[0] = HidReports.frameMouse;
    frame.setRange(1, 6, payload5);
    return _writeFrame(frame);
  }

  @override
  Future<bool> sendConsumerReport(Uint8List payload2) {
    final frame = Uint8List(3);
    frame[0] = HidReports.frameConsumer;
    frame.setRange(1, 3, payload2);
    return _writeFrame(frame);
  }

  @override
  Future<bool> releaseAll() => _writeFrame(HidReports.frameReleaseAllReport());

  @override
  Future<void> disconnect() async {
    if (_txChar != null) {
      await releaseAll();
    }
    await _rxSub?.cancel();
    _rxSub = null;
    await _connSub?.cancel();
    _connSub = null;
    _txChar = null;
    final dev = _device;
    _device = null;
    if (dev != null) {
      try {
        await dev.disconnect();
      } catch (_) {}
    }
    _statusCtrl.add(const TransportStatus(state: HidConnectionState.disconnected));
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _statusCtrl.close();
    await _ledCtrl.close();
  }
}
