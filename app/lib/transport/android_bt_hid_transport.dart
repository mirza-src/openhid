import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'hid_transport.dart';

class AndroidBtHidTransport implements HidTransport {
  static const MethodChannel _method = MethodChannel('com.openhid.app/hid');
  static const EventChannel _events = EventChannel('com.openhid.app/hid_events');

  final _statusCtrl = StreamController<TransportStatus>.broadcast();
  final _ledCtrl = StreamController<LedState>.broadcast();
  final _registeredCtrl = StreamController<bool>.broadcast();
  StreamSubscription<dynamic>? _eventSub;
  bool _registered = false;

  bool get isRegistered => _registered;
  Stream<bool> get registeredStream => _registeredCtrl.stream;

  @override
  TransportType get type => TransportType.androidBtHid;

  @override
  Stream<TransportStatus> get statusStream => _statusCtrl.stream;

  @override
  Stream<LedState> get ledStream => _ledCtrl.stream;

  @override
  Future<void> initialize() async {
    if (!Platform.isAndroid) return;
    _eventSub ??= _events.receiveBroadcastStream().listen(
      _onNativeEvent,
      onError: (Object err) {
        _statusCtrl.add(TransportStatus(
          state: HidConnectionState.disconnected,
          error: err.toString(),
        ));
      },
    );
    await syncStatus();
  }

  Future<void> syncStatus() async {
    if (!Platform.isAndroid) return;
    final status = await _method.invokeMethod<Map<dynamic, dynamic>>('getStatus');
    if (status == null) return;
    _registered = status['registered'] as bool? ?? false;
    _registeredCtrl.add(_registered);
    final stateStr = status['state'] as String? ?? 'disconnected';
    final state = switch (stateStr) {
      'connected' => HidConnectionState.connected,
      'connecting' => HidConnectionState.connecting,
      _ => HidConnectionState.disconnected,
    };
    _statusCtrl.add(TransportStatus(
      state: state,
      targetId: status['address'] as String?,
      targetName: status['name'] as String?,
    ));
  }

  void _onNativeEvent(dynamic raw) {
    if (raw is! Map) return;
    final type = raw['type'] as String?;
    switch (type) {
      case 'appStatus':
        _registered = raw['registered'] as bool? ?? false;
        _registeredCtrl.add(_registered);
        break;
      case 'connectionState':
        final stateStr = raw['state'] as String? ?? 'disconnected';
        final state = switch (stateStr) {
          'connected' => HidConnectionState.connected,
          'connecting' => HidConnectionState.connecting,
          _ => HidConnectionState.disconnected,
        };
        _statusCtrl.add(TransportStatus(
          state: state,
          targetId: raw['address'] as String?,
          targetName: raw['name'] as String?,
          error: raw['error'] as String?,
        ));
        break;
      case 'ledState':
        final mask = (raw['mask'] as num?)?.toInt() ?? 0;
        _ledCtrl.add(LedState.fromMask(mask));
        break;
      case 'error':
        _statusCtrl.add(TransportStatus(
          state: HidConnectionState.disconnected,
          error: raw['message'] as String? ?? 'Unknown Bluetooth HID error',
        ));
        break;
    }
  }

  Future<bool> isSupported() async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('isSupported') ?? false;
  }

  Future<bool> checkPermissions() async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('checkPermissions') ?? false;
  }

  Future<bool> requestPermissions() async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('requestPermissions') ?? false;
  }

  Future<bool> isBluetoothEnabled() async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('isBluetoothEnabled') ?? false;
  }

  Future<bool> requestEnableBluetooth() async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('requestEnableBluetooth') ?? false;
  }

  Future<bool> requestDiscoverable({int durationSeconds = 120}) async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>(
          'requestDiscoverable',
          {'durationSeconds': durationSeconds},
        ) ??
        false;
  }

  Future<bool> registerApp() async {
    if (!Platform.isAndroid) return false;
    await initialize();
    return await _method.invokeMethod<bool>('registerApp') ?? false;
  }

  Future<void> unregisterApp() async {
    if (!Platform.isAndroid) return;
    await _method.invokeMethod<bool>('unregisterApp');
  }

  Future<List<RemoteTarget>> getBondedDevices() async {
    if (!Platform.isAndroid) return const [];
    final rawList = await _method.invokeMethod<List<dynamic>>('getBondedDevices');
    if (rawList == null) return const [];
    return rawList.whereType<Map<dynamic, dynamic>>().map((m) {
      final address = m['address'] as String? ?? '';
      final name = m['name'] as String? ?? address;
      return RemoteTarget(
        id: address,
        name: name,
        transport: TransportType.androidBtHid,
        subtitle: address,
      );
    }).toList();
  }

  Future<bool> connect(String address) async {
    if (!Platform.isAndroid) return false;
    await initialize();
    return await _method.invokeMethod<bool>('connect', {'address': address}) ?? false;
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    if (!Platform.isAndroid) return;
    await _method.invokeMethod<bool>('setKeepScreenOn', {'enabled': enabled});
  }

  @override
  Future<void> disconnect() async {
    if (!Platform.isAndroid) return;
    await _method.invokeMethod<bool>('disconnect');
    _statusCtrl.add(const TransportStatus(state: HidConnectionState.disconnected));
  }

  @override
  Future<bool> sendKeyboardReport(Uint8List payload8) async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('sendKeyboardReport', {'bytes': payload8}) ??
        false;
  }

  @override
  Future<bool> sendMouseReport(Uint8List payload5) async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('sendMouseReport', {'bytes': payload5}) ??
        false;
  }

  @override
  Future<bool> sendConsumerReport(Uint8List payload2) async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('sendConsumerReport', {'bytes': payload2}) ??
        false;
  }

  @override
  Future<bool> releaseAll() async {
    if (!Platform.isAndroid) return false;
    return await _method.invokeMethod<bool>('releaseAll') ?? false;
  }

  @override
  Future<void> dispose() async {
    await _eventSub?.cancel();
    await _statusCtrl.close();
    await _ledCtrl.close();
    await _registeredCtrl.close();
  }
}
