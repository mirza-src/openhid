import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/app_settings.dart';
import '../models/macro.dart';
import '../protocol/ascii_to_hid.dart';
import '../protocol/hid_codes.dart';
import '../protocol/hid_reports.dart';
import '../storage/settings_repository.dart';
import 'android_bt_hid_transport.dart';
import 'esp32_ble_transport.dart';
import 'hid_transport.dart';
import 'host_receiver_transport.dart';

enum ModifierMode { off, oneShot, locked, held }

class TransportManager extends ChangeNotifier {
  final SettingsRepository _settingsRepo;
  final AndroidBtHidTransport androidBtHid;
  final Esp32BleTransport esp32Ble;
  final HostReceiverTransport hostReceiver;

  late HidTransport _activeTransport;
  StreamSubscription<TransportStatus>? _statusSub;
  StreamSubscription<LedState>? _ledSub;
  StreamSubscription<bool>? _btRegisteredSub;

  AppSettings _settings = AppSettings.defaults();
  TransportStatus _status = const TransportStatus(state: HidConnectionState.disconnected);
  LedState _ledState = const LedState();

  // Keyboard 6KRO & modifier state machine
  final Map<int, ModifierMode> _modifierModes = {};
  final Map<int, DateTime> _lastModifierTap = {};
  final List<int> _pressedKeys = [];

  // Mouse state & sub-pixel accumulators
  int _mouseButtons = 0;
  bool _leftDragLocked = false;
  double _accumDx = 0;
  double _accumDy = 0;
  double _accumScrollX = 0;
  double _accumScrollY = 0;

  TransportManager({
    SettingsRepository? settingsRepo,
    AndroidBtHidTransport? androidBtHid,
    Esp32BleTransport? esp32Ble,
    HostReceiverTransport? hostReceiver,
    HidTransport? initialTransport,
  })  : _settingsRepo = settingsRepo ?? SettingsRepository(),
        androidBtHid = androidBtHid ?? AndroidBtHidTransport(),
        esp32Ble = esp32Ble ?? Esp32BleTransport(),
        hostReceiver = hostReceiver ?? HostReceiverTransport() {
    _activeTransport = initialTransport ??
        (Platform.isAndroid ? this.androidBtHid : this.hostReceiver);
    _bindTransport(_activeTransport);
  }

  AppSettings get settings => _settings;
  TransportType get activeType => _activeTransport.type;
  TransportStatus get status => _status;
  LedState get ledState => _ledState;
  bool get isConnected => _status.state == HidConnectionState.connected;
  bool get leftDragLocked => _leftDragLocked;
  int get mouseButtons => _mouseButtons;

  int get activeModifierMask {
    int mask = 0;
    _modifierModes.forEach((bit, mode) {
      if (mode != ModifierMode.off) mask |= bit;
    });
    return mask;
  }

  ModifierMode modifierMode(int modBit) =>
      _modifierModes[modBit] ?? ModifierMode.off;

  bool isKeyPressed(int keyCode) => _pressedKeys.contains(keyCode);

  Future<void> init() async {
    _settings = await _settingsRepo.load();
    await _activeTransport.initialize();
    if (Platform.isAndroid) {
      await androidBtHid.setKeepScreenOn(_settings.keepScreenOn);
    }
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await _settingsRepo.save(updated);
    if (Platform.isAndroid) {
      await androidBtHid.setKeepScreenOn(updated.keepScreenOn);
    }
    notifyListeners();
  }

  Future<void> addOrUpdateMacro(HidMacro macro) async {
    final list = List<HidMacro>.from(_settings.macros);
    final idx = list.indexWhere((m) => m.id == macro.id);
    if (idx >= 0) {
      list[idx] = macro;
    } else {
      list.add(macro);
    }
    await updateSettings(_settings.copyWith(macros: list));
  }

  Future<void> deleteMacro(String id) async {
    final list = _settings.macros.where((m) => m.id != id).toList();
    await updateSettings(_settings.copyWith(macros: list));
  }

  Future<void> saveHost(SavedHost host) async {
    final list = List<SavedHost>.from(_settings.savedHosts);
    final idx = list.indexWhere((h) => h.id == host.id);
    if (idx >= 0) {
      list[idx] = host;
    } else {
      list.insert(0, host);
    }
    await updateSettings(_settings.copyWith(savedHosts: list));
  }

  Future<void> removeSavedHost(String id) async {
    final list = _settings.savedHosts.where((h) => h.id != id).toList();
    await updateSettings(_settings.copyWith(savedHosts: list));
  }

  Future<void> selectTransport(TransportType type) async {
    if (_activeTransport.type == type) return;
    await releaseAll();
    await _activeTransport.disconnect();
    _activeTransport = switch (type) {
      TransportType.androidBtHid => androidBtHid,
      TransportType.esp32Ble => esp32Ble,
      TransportType.hostReceiver => hostReceiver,
    };
    _status = const TransportStatus(state: HidConnectionState.disconnected);
    _ledState = const LedState();
    _bindTransport(_activeTransport);
    await _activeTransport.initialize();
    notifyListeners();
  }

  void _bindTransport(HidTransport transport) {
    _statusSub?.cancel();
    _ledSub?.cancel();
    _btRegisteredSub?.cancel();
    _statusSub = transport.statusStream.listen((st) {
      _status = st;
      if (st.state == HidConnectionState.disconnected) {
        _clearLocalInputState();
      }
      notifyListeners();
    });
    _ledSub = transport.ledStream.listen((led) {
      _ledState = led;
      notifyListeners();
    });
    if (transport is AndroidBtHidTransport) {
      _btRegisteredSub = transport.registeredStream.listen((_) {
        notifyListeners();
      });
    }
  }

  void triggerHaptic() {
    if (_settings.hapticFeedback) {
      HapticFeedback.lightImpact();
    }
  }

  // --- Keyboard & Modifier State Machine ---

  void onModifierDown(int modBit) {
    final current = modifierMode(modBit);
    if (current != ModifierMode.locked) {
      _modifierModes[modBit] = ModifierMode.held;
      _lastModifierTap[modBit] = DateTime.now();
      _sendCurrentKeyboardReport();
      notifyListeners();
    }
  }

  void onModifierUp(int modBit, {DateTime? now}) {
    final current = modifierMode(modBit);
    if (current == ModifierMode.locked) {
      // Tap a locked modifier to unlock it
      _modifierModes[modBit] = ModifierMode.off;
      _sendCurrentKeyboardReport();
      notifyListeners();
      return;
    }

    final t = now ?? DateTime.now();
    final downAt = _lastModifierTap[modBit];
    final wasQuickTap = downAt != null && t.difference(downAt).inMilliseconds < 240;

    if (!wasQuickTap) {
      // Long hold + chord release -> turn off
      _modifierModes[modBit] = ModifierMode.off;
      _sendCurrentKeyboardReport();
      notifyListeners();
      return;
    }

    // Quick tap: toggle off -> oneShot -> locked on double-tap
    final prevUp = _prevQuickTapUp[modBit];
    _prevQuickTapUp[modBit] = t;
    if (prevUp != null && t.difference(prevUp).inMilliseconds < 350) {
      _modifierModes[modBit] = ModifierMode.locked;
      _prevQuickTapUp.remove(modBit);
    } else if (_wasOneShotBeforeDown.remove(modBit)) {
      _modifierModes[modBit] = ModifierMode.off;
    } else {
      _modifierModes[modBit] = ModifierMode.oneShot;
    }
    _sendCurrentKeyboardReport();
    notifyListeners();
  }

  final Map<int, DateTime> _prevQuickTapUp = {};
  final Set<int> _wasOneShotBeforeDown = {};

  /// Clean explicit modifier tap/hold entrypoints used by UI & unit tests.
  void handleModifierPointerDown(int modBit) {
    triggerHaptic();
    final prev = modifierMode(modBit);
    if (prev == ModifierMode.oneShot) {
      _wasOneShotBeforeDown.add(modBit);
    } else {
      _wasOneShotBeforeDown.remove(modBit);
    }
    if (prev == ModifierMode.locked) {
      _wasLockedBeforeDown.add(modBit);
    } else {
      _wasLockedBeforeDown.remove(modBit);
      _modifierModes[modBit] = ModifierMode.held;
      _lastModifierTap[modBit] = DateTime.now();
      _sendCurrentKeyboardReport();
      notifyListeners();
    }
  }

  final Set<int> _wasLockedBeforeDown = {};

  void handleModifierPointerUp(int modBit, {DateTime? now}) {
    final t = now ?? DateTime.now();
    if (_wasLockedBeforeDown.remove(modBit)) {
      _modifierModes[modBit] = ModifierMode.off;
      _sendCurrentKeyboardReport();
      notifyListeners();
      return;
    }

    final downAt = _lastModifierTap[modBit];
    final isQuickTap = downAt != null && t.difference(downAt).inMilliseconds < 240;
    if (!isQuickTap) {
      _modifierModes[modBit] = ModifierMode.off;
      _wasOneShotBeforeDown.remove(modBit);
      _sendCurrentKeyboardReport();
      notifyListeners();
      return;
    }

    final prevTap = _prevQuickTapUp[modBit];
    if (_wasOneShotBeforeDown.remove(modBit)) {
      if (prevTap != null && t.difference(prevTap).inMilliseconds < 350) {
        _modifierModes[modBit] = ModifierMode.locked;
        _prevQuickTapUp.remove(modBit);
      } else {
        _modifierModes[modBit] = ModifierMode.off;
        _prevQuickTapUp[modBit] = t;
      }
    } else {
      _modifierModes[modBit] = ModifierMode.oneShot;
      _prevQuickTapUp[modBit] = t;
    }
    _sendCurrentKeyboardReport();
    notifyListeners();
  }

  void keyDown(int keyCode) {
    triggerHaptic();
    if (!_pressedKeys.contains(keyCode) && _pressedKeys.length < 6) {
      _pressedKeys.add(keyCode);
      _sendCurrentKeyboardReport();
      notifyListeners();
    }
  }

  void keyUp(int keyCode) {
    final removed = _pressedKeys.remove(keyCode);
    if (removed) {
      // Clear any one-shot modifiers after a regular key finishes
      _modifierModes.updateAll((_, mode) =>
          mode == ModifierMode.oneShot ? ModifierMode.off : mode);
      _sendCurrentKeyboardReport();
      notifyListeners();
    }
  }

  Future<void> tapKey(int keyCode, {int extraModifiers = 0}) async {
    triggerHaptic();
    await sendChord(activeModifierMask | extraModifiers, keyCode);
    _modifierModes.updateAll((_, mode) =>
        mode == ModifierMode.oneShot ? ModifierMode.off : mode);
    notifyListeners();
  }

  Future<void> sendChord(int modifiers, int keyCode) async {
    final keys = keyCode == 0 ? <int>[] : <int>[keyCode];
    await _activeTransport
        .sendKeyboardReport(HidReports.encodeKeyboardPayload(modifiers, keys));
    await Future<void>.delayed(const Duration(milliseconds: 25));
    await _activeTransport
        .sendKeyboardReport(HidReports.encodeKeyboardPayload(0, const []));
  }

  Future<void> runMacro(HidMacro macro) async {
    triggerHaptic();
    await sendChord(macro.modifiers, macro.keyCode);
  }

  Future<void> sendConsumerKey(int usage) async {
    triggerHaptic();
    await _activeTransport
        .sendConsumerReport(HidReports.encodeConsumerPayload(usage));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await _activeTransport
        .sendConsumerReport(HidReports.encodeConsumerPayload(0));
  }

  Future<void> typeText(
    String text, {
    Duration keyDelay = const Duration(milliseconds: 14),
    bool appendEnter = false,
  }) async {
    final strokes = AsciiToHid.convertString(text);
    if (appendEnter) {
      strokes.add(const HidKeyStroke(0, HidCodes.enter));
    }
    for (final s in strokes) {
      await _activeTransport.sendKeyboardReport(
        HidReports.encodeKeyboardPayload(s.modifiers, [s.keyCode]),
      );
      await Future<void>.delayed(keyDelay);
      await _activeTransport.sendKeyboardReport(
        HidReports.encodeKeyboardPayload(0, const []),
      );
      await Future<void>.delayed(keyDelay);
    }
  }

  void _sendCurrentKeyboardReport() {
    _activeTransport.sendKeyboardReport(
      HidReports.encodeKeyboardPayload(activeModifierMask, _pressedKeys),
    );
  }

  // --- Mouse & Trackpad ---

  void setMouseButton(int buttonBit, bool down) {
    if (down) {
      triggerHaptic();
      _mouseButtons |= buttonBit;
    } else {
      _mouseButtons &= ~buttonBit;
      if (buttonBit == HidCodes.mouseLeft) {
        _leftDragLocked = false;
      }
    }
    _activeTransport.sendMouseReport(
      HidReports.encodeMousePayload(_mouseButtons, 0, 0, 0, 0),
    );
    notifyListeners();
  }

  void toggleLeftDragLock() {
    triggerHaptic();
    _leftDragLocked = !_leftDragLocked;
    if (_leftDragLocked) {
      _mouseButtons |= HidCodes.mouseLeft;
    } else {
      _mouseButtons &= ~HidCodes.mouseLeft;
    }
    _activeTransport.sendMouseReport(
      HidReports.encodeMousePayload(_mouseButtons, 0, 0, 0, 0),
    );
    notifyListeners();
  }

  Future<void> clickMouse(int buttonBit) async {
    triggerHaptic();
    await _activeTransport.sendMouseReport(
      HidReports.encodeMousePayload(_mouseButtons | buttonBit, 0, 0, 0, 0),
    );
    await Future<void>.delayed(const Duration(milliseconds: 22));
    await _activeTransport.sendMouseReport(
      HidReports.encodeMousePayload(_mouseButtons, 0, 0, 0, 0),
    );
  }

  void moveMouse(double rawDx, double rawDy) {
    double dx = rawDx * _settings.pointerSensitivity;
    double dy = rawDy * _settings.pointerSensitivity;

    if (_settings.pointerAcceleration) {
      final speed = math.sqrt(rawDx * rawDx + rawDy * rawDy);
      final accel = 1.0 + math.min(speed / 18.0, 1.4);
      dx *= accel;
      dy *= accel;
    }

    _accumDx += dx;
    _accumDy += dy;

    int sendX = _accumDx.truncate();
    int sendY = _accumDy.truncate();
    if (sendX == 0 && sendY == 0) return;

    _accumDx -= sendX;
    _accumDy -= sendY;

    while (sendX != 0 || sendY != 0) {
      final chunkX = sendX.clamp(-127, 127);
      final chunkY = sendY.clamp(-127, 127);
      sendX -= chunkX;
      sendY -= chunkY;
      _activeTransport.sendMouseReport(
        HidReports.encodeMousePayload(_mouseButtons, chunkX, chunkY, 0, 0),
      );
    }
  }

  void scrollMouse(double rawDx, double rawDy) {
    final dir = _settings.naturalScroll ? 1.0 : -1.0;
    _accumScrollX += (rawDx / 14.0) * _settings.scrollSensitivity * dir;
    _accumScrollY += (rawDy / 14.0) * _settings.scrollSensitivity * dir;

    final sx = _accumScrollX.truncate();
    final sy = _accumScrollY.truncate();
    if (sx == 0 && sy == 0) return;

    _accumScrollX -= sx;
    _accumScrollY -= sy;

    _activeTransport.sendMouseReport(
      HidReports.encodeMousePayload(
        _mouseButtons,
        0,
        0,
        sy.clamp(-127, 127),
        (-sx).clamp(-127, 127),
      ),
    );
  }

  Future<void> releaseAll() async {
    _clearLocalInputState();
    await _activeTransport.releaseAll();
    notifyListeners();
  }

  void _clearLocalInputState() {
    _modifierModes.clear();
    _pressedKeys.clear();
    _mouseButtons = 0;
    _leftDragLocked = false;
    _accumDx = 0;
    _accumDy = 0;
    _accumScrollX = 0;
    _accumScrollY = 0;
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _ledSub?.cancel();
    _btRegisteredSub?.cancel();
    androidBtHid.dispose();
    esp32Ble.dispose();
    hostReceiver.dispose();
    super.dispose();
  }
}
