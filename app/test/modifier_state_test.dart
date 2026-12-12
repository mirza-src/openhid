import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openhid/protocol/hid_codes.dart';
import 'package:openhid/transport/hid_transport.dart';
import 'package:openhid/transport/transport_manager.dart';

class FakeHidTransport implements HidTransport {
  final _statusCtrl = StreamController<TransportStatus>.broadcast();
  final _ledCtrl = StreamController<LedState>.broadcast();

  final List<Uint8List> keyboardReports = [];
  final List<Uint8List> mouseReports = [];
  final List<Uint8List> consumerReports = [];
  int releaseAllCount = 0;

  @override
  TransportType get type => TransportType.hostReceiver;

  @override
  Stream<TransportStatus> get statusStream => _statusCtrl.stream;

  @override
  Stream<LedState> get ledStream => _ledCtrl.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<bool> sendKeyboardReport(Uint8List payload8) async {
    keyboardReports.add(payload8);
    return true;
  }

  @override
  Future<bool> sendMouseReport(Uint8List payload5) async {
    mouseReports.add(payload5);
    return true;
  }

  @override
  Future<bool> sendConsumerReport(Uint8List payload2) async {
    consumerReports.add(payload2);
    return true;
  }

  @override
  Future<bool> releaseAll() async {
    releaseAllCount++;
    return true;
  }

  @override
  Future<void> dispose() async {
    await _statusCtrl.close();
    await _ledCtrl.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('One-shot modifier auto-clears after a key press & release', () async {
    final fake = FakeHidTransport();
    final mgr = TransportManager(initialTransport: fake);

    final t0 = DateTime(2026, 1, 1, 12, 0, 0, 0);
    mgr.handleModifierPointerDown(HidCodes.modLCtrl);
    mgr.handleModifierPointerUp(
      HidCodes.modLCtrl,
      now: t0.add(const Duration(milliseconds: 50)),
    );
    expect(mgr.modifierMode(HidCodes.modLCtrl), ModifierMode.oneShot);
    expect(mgr.activeModifierMask, HidCodes.modLCtrl);

    mgr.keyDown(HidCodes.keyC);
    expect(fake.keyboardReports.last, Uint8List.fromList([0x01, 0x00, 0x06, 0, 0, 0, 0, 0]));

    mgr.keyUp(HidCodes.keyC);
    expect(mgr.modifierMode(HidCodes.modLCtrl), ModifierMode.off);
    expect(mgr.activeModifierMask, 0);
    expect(fake.keyboardReports.last, Uint8List(8));

    mgr.dispose();
  });

  test('Double-tap locks modifier and persists across keys until tapped again', () async {
    final fake = FakeHidTransport();
    final mgr = TransportManager(initialTransport: fake);

    // First quick tap -> oneShot
    mgr.handleModifierPointerDown(HidCodes.modLShift);
    mgr.handleModifierPointerUp(HidCodes.modLShift);
    expect(mgr.modifierMode(HidCodes.modLShift), ModifierMode.oneShot);

    // Second quick tap -> locked
    mgr.handleModifierPointerDown(HidCodes.modLShift);
    mgr.handleModifierPointerUp(HidCodes.modLShift);
    expect(mgr.modifierMode(HidCodes.modLShift), ModifierMode.locked);

    mgr.keyDown(HidCodes.keyA);
    mgr.keyUp(HidCodes.keyA);
    // Still locked!
    expect(mgr.modifierMode(HidCodes.modLShift), ModifierMode.locked);
    expect(mgr.activeModifierMask, HidCodes.modLShift);

    // Tap again -> off
    mgr.handleModifierPointerDown(HidCodes.modLShift);
    mgr.handleModifierPointerUp(HidCodes.modLShift);
    expect(mgr.modifierMode(HidCodes.modLShift), ModifierMode.off);

    mgr.dispose();
  });

  test('releaseAll clears held keys, modifiers, and calls transport.releaseAll', () async {
    final fake = FakeHidTransport();
    final mgr = TransportManager(initialTransport: fake);

    mgr.handleModifierPointerDown(HidCodes.modLAlt);
    mgr.keyDown(HidCodes.tab);
    await mgr.releaseAll();

    expect(mgr.activeModifierMask, 0);
    expect(mgr.isKeyPressed(HidCodes.tab), isFalse);
    expect(fake.releaseAllCount, 1);

    mgr.dispose();
  });
}
