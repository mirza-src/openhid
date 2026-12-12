import 'dart:typed_data';

class HidReports {
  HidReports._();

  static const int frameKeyboard = 0x01;
  static const int frameMouse = 0x02;
  static const int frameConsumer = 0x03;
  static const int frameReleaseAll = 0xFF;
  static const int frameLedState = 0x81;

  /// Encodes an 8-byte USB HID Keyboard Input Report payload:
  /// [modMask, 0x00, k0, k1, k2, k3, k4, k5]
  static Uint8List encodeKeyboardPayload(int modifiers, List<int> keys) {
    final out = Uint8List(8);
    out[0] = modifiers & 0xFF;
    out[1] = 0x00;

    int idx = 2;
    for (final k in keys) {
      if (k == 0) continue;
      final byteVal = k & 0xFF;
      bool alreadyPresent = false;
      for (int i = 2; i < idx; i++) {
        if (out[i] == byteVal) {
          alreadyPresent = true;
          break;
        }
      }
      if (!alreadyPresent) {
        out[idx++] = byteVal;
        if (idx >= 8) break; // 6KRO limit
      }
    }
    return out;
  }

  /// Encodes a 5-byte USB HID Mouse Input Report payload:
  /// [buttons, int8(dx), int8(dy), int8(vWheel), int8(hWheel)]
  static Uint8List encodeMousePayload(
    int buttons,
    int dx,
    int dy,
    int vWheel,
    int hWheel,
  ) {
    final out = Uint8List(5);
    out[0] = buttons & 0x1F;
    out[1] = _clampInt8(dx);
    out[2] = _clampInt8(dy);
    out[3] = _clampInt8(vWheel);
    out[4] = _clampInt8(hWheel);
    return out;
  }

  /// Encodes a 2-byte USB HID Consumer Control payload (little-endian uint16).
  static Uint8List encodeConsumerPayload(int usage) {
    final out = Uint8List(2);
    out[0] = usage & 0xFF;
    out[1] = (usage >> 8) & 0xFF;
    return out;
  }

  /// 9-byte wire frame for BLE GATT & WebSocket transports.
  static Uint8List frameKeyboardReport(int modifiers, List<int> keys) {
    final payload = encodeKeyboardPayload(modifiers, keys);
    final frame = Uint8List(9);
    frame[0] = frameKeyboard;
    frame.setRange(1, 9, payload);
    return frame;
  }

  /// 6-byte wire frame for BLE GATT & WebSocket transports.
  static Uint8List frameMouseReport(
    int buttons,
    int dx,
    int dy,
    int vWheel,
    int hWheel,
  ) {
    final payload = encodeMousePayload(buttons, dx, dy, vWheel, hWheel);
    final frame = Uint8List(6);
    frame[0] = frameMouse;
    frame.setRange(1, 6, payload);
    return frame;
  }

  /// 3-byte wire frame for BLE GATT & WebSocket transports.
  static Uint8List frameConsumerReport(int usage) {
    final payload = encodeConsumerPayload(usage);
    final frame = Uint8List(3);
    frame[0] = frameConsumer;
    frame.setRange(1, 3, payload);
    return frame;
  }

  /// 1-byte Release All wire frame.
  static Uint8List frameReleaseAllReport() => Uint8List.fromList([frameReleaseAll]);

  static int _clampInt8(int v) {
    final clamped = v.clamp(-127, 127);
    return clamped & 0xFF;
  }
}
