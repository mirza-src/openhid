# OpenHID Protocol Specification

OpenHID uses a single canonical USB/Bluetooth HID composite report descriptor and wire framing across:
1. **Android Native Bluetooth HID** (`BluetoothHidDevice` -> Windows/Linux/macOS natively)
2. **ESP32-S3 BLE -> USB HID Bridge** (iOS/Android over BLE -> ESP32-S3 TinyUSB HID)
3. **Host Receiver Daemon** (iOS/Android over WebSocket -> Go `uinput`/`SendInput`/`CGEvent`)

---

## 1. Composite HID Report Descriptor

Total length: **161 bytes** (Report ID 1: Keyboard, Report ID 2: Mouse, Report ID 3: Consumer Control).
Note: 16-bit Logical/Usage Maximum items (`0x26, 0xFF, 0x00` and `0x2A, 0xFF, 0x00`) are used explicitly so Windows, Linux, and macOS HID parsers do not sign-extend `0xFF` to `-1`.

```c
// Report ID 1: Keyboard (8-byte IN: [modifiers, reserved, k0..k5]; 1-byte OUT: LEDs)
0x05, 0x01,        // Usage Page (Generic Desktop)
0x09, 0x06,        // Usage (Keyboard)
0xA1, 0x01,        // Collection (Application)
  0x85, 0x01,      //   Report ID (1)
  0x05, 0x07,      //   Usage Page (Keyboard/Keypad)
  0x19, 0xE0,      //   Usage Minimum (Left Control)
  0x29, 0xE7,      //   Usage Maximum (Right GUI)
  0x15, 0x00,      //   Logical Minimum (0)
  0x25, 0x01,      //   Logical Maximum (1)
  0x75, 0x01,      //   Report Size (1)
  0x95, 0x08,      //   Report Count (8)
  0x81, 0x02,      //   Input (Data, Var, Abs) - Modifier byte
  0x95, 0x01,      //   Report Count (1)
  0x75, 0x08,      //   Report Size (8)
  0x81, 0x01,      //   Input (Const, Array, Abs) - Reserved byte
  0x95, 0x05,      //   Report Count (5)
  0x75, 0x01,      //   Report Size (1)
  0x05, 0x08,      //   Usage Page (LEDs)
  0x19, 0x01,      //   Usage Minimum (Num Lock)
  0x29, 0x05,      //   Usage Maximum (Kana)
  0x91, 0x02,      //   Output (Data, Var, Abs) - Host LED state
  0x95, 0x01,      //   Report Count (1)
  0x75, 0x03,      //   Report Size (3)
  0x91, 0x01,      //   Output (Const, Array, Abs) - LED padding
  0x95, 0x06,      //   Report Count (6)
  0x75, 0x08,      //   Report Size (8)
  0x15, 0x00,      //   Logical Minimum (0)
  0x26, 0xFF, 0x00,//   Logical Maximum (255)
  0x05, 0x07,      //   Usage Page (Keyboard/Keypad)
  0x19, 0x00,      //   Usage Minimum (0)
  0x2A, 0xFF, 0x00,//   Usage Maximum (255)
  0x81, 0x00,      //   Input (Data, Array, Abs) - 6KRO keys
0xC0,              // End Collection

// Report ID 2: Mouse (5-byte IN: [buttons, dx, dy, vwheel, hwheel])
0x05, 0x01,        // Usage Page (Generic Desktop)
0x09, 0x02,        // Usage (Mouse)
0xA1, 0x01,        // Collection (Application)
  0x85, 0x02,      //   Report ID (2)
  0x09, 0x01,      //   Usage (Pointer)
  0xA1, 0x00,      //   Collection (Physical)
    0x05, 0x09,    //     Usage Page (Button)
    0x19, 0x01,    //     Usage Minimum (Button 1)
    0x29, 0x05,    //     Usage Maximum (Button 5)
    0x15, 0x00,    //     Logical Minimum (0)
    0x25, 0x01,    //     Logical Maximum (1)
    0x95, 0x05,    //     Report Count (5)
    0x75, 0x01,    //     Report Size (1)
    0x81, 0x02,    //     Input (Data, Var, Abs)
    0x95, 0x01,    //     Report Count (1)
    0x75, 0x03,    //     Report Size (3)
    0x81, 0x01,    //     Input (Const, Array, Abs)
    0x05, 0x01,    //     Usage Page (Generic Desktop)
    0x09, 0x30,    //     Usage (X)
    0x09, 0x31,    //     Usage (Y)
    0x09, 0x38,    //     Usage (Wheel)
    0x15, 0x81,    //     Logical Minimum (-127)
    0x25, 0x7F,    //     Logical Maximum (127)
    0x75, 0x08,    //     Report Size (8)
    0x95, 0x03,    //     Report Count (3)
    0x81, 0x06,    //     Input (Data, Var, Rel)
    0x05, 0x0C,    //     Usage Page (Consumer)
    0x0A, 0x38, 0x02, //  Usage (AC Pan)
    0x15, 0x81,    //     Logical Minimum (-127)
    0x25, 0x7F,    //     Logical Maximum (127)
    0x75, 0x08,    //     Report Size (8)
    0x95, 0x01,    //     Report Count (1)
    0x81, 0x06,    //     Input (Data, Var, Rel)
  0xC0,            //   End Collection
0xC0,              // End Collection

// Report ID 3: Consumer Control (2-byte IN: uint16 LE usage code)
0x05, 0x0C,        // Usage Page (Consumer)
0x09, 0x01,        // Usage (Consumer Control)
0xA1, 0x01,        // Collection (Application)
  0x85, 0x03,      //   Report ID (3)
  0x15, 0x00,      //   Logical Minimum (0)
  0x26, 0xFF, 0x03,//   Logical Maximum (1023)
  0x19, 0x00,      //   Usage Minimum (0)
  0x2A, 0xFF, 0x03,//   Usage Maximum (1023)
  0x75, 0x10,      //   Report Size (16)
  0x95, 0x01,      //   Report Count (1)
  0x81, 0x00,      //   Input (Data, Array, Abs)
0xC0               // End Collection
```

---

## 2. Report Payloads & Modifier Bits

### Keyboard Report (Report ID `0x01`, Payload: 8 bytes)
`[modMask, 0x00, k0, k1, k2, k3, k4, k5]`

Modifier bitmask (`modMask`):
- `0x01` — Left Control (`0xE0`)
- `0x02` — Left Shift (`0xE1`)
- `0x04` — Left Alt (`0xE2`)
- `0x08` — Left GUI / Super / Command (`0xE3`)
- `0x10` — Right Control (`0xE4`)
- `0x20` — Right Shift (`0xE5`)
- `0x40` — Right Alt / AltGr (`0xE6`)
- `0x80` — Right GUI (`0xE7`)

Keyboard LED bitmask (Host Output Report ID `0x01`, 1 byte):
- `0x01` — Num Lock
- `0x02` — Caps Lock
- `0x04` — Scroll Lock
- `0x08` — Compose
- `0x10` — Kana

### Mouse Report (Report ID `0x02`, Payload: 5 bytes)
`[buttons, int8(dx), int8(dy), int8(vwheel), int8(hwheel)]`

Mouse button bitmask (`buttons`):
- `0x01` — Button 1 (Left)
- `0x02` — Button 2 (Right)
- `0x04` — Button 3 (Middle)
- `0x08` — Button 4 (Back)
- `0x10` — Button 5 (Forward)

Relative motion (`dx`, `dy`, `vwheel`, `hwheel`): signed 8-bit integers clamped to `[-127, 127]`.

### Consumer Control Report (Report ID `0x03`, Payload: 2 bytes)
`[uint8(usage & 0xFF), uint8((usage >> 8) & 0xFF)]` (little-endian 16-bit USB Consumer Page `0x0C` usage).

---

## 3. Wire Framing (BLE GATT & WebSocket Binary Frames)

### Phone -> Receiver / Bridge
- **Keyboard** (9 bytes): `[0x01, modMask, 0x00, k0, k1, k2, k3, k4, k5]`
- **Mouse** (6 bytes): `[0x02, buttons, int8(dx), int8(dy), int8(vwheel), int8(hwheel)]`
- **Consumer** (3 bytes): `[0x03, uint8(code & 0xFF), uint8((code >> 8) & 0xFF)]`
- **Release All** (1 byte): `[0xFF]`

### Receiver / Bridge -> Phone
- **Keyboard LED State** (2 bytes): `[0x81, ledBitmask]`

---

## 4. BLE GATT Service (ESP32-S3 Bridge)

Custom 128-bit UUIDs (permitted by iOS `CoreBluetooth` without MFi):
- **Service UUID**: `7a500001-c4b2-4e8a-9f1d-0e4268696401`
- **TX Characteristic** (Write / WriteWithoutResponse): `7a500002-c4b2-4e8a-9f1d-0e4268696401`
- **RX Characteristic** (Notify): `7a500003-c4b2-4e8a-9f1d-0e4268696401`

---

## 5. WebSocket Auth & Discovery (Host Receiver)

- **mDNS Service Type**: `_openhid._tcp` (port defaults to `7878`)
- **WebSocket Endpoint**: `ws://<host>:<port>/ws`
- **Handshake**:
  1. Client sends Text JSON:
     `{"type":"auth","pin":"123456","device":"My Phone"}`
  2. Server verifies PIN with constant-time comparison:
     - On success: replies Text JSON `{"type":"ok","host":"<hostname>","os":"<linux|darwin|windows>"}`
     - On failure: closes WebSocket with close code `4001` (`"invalid pin"`).
  3. After `"ok"`, client sends Binary frames (`0x01`, `0x02`, `0x03`, `0xFF`), and server may send Binary LED frames (`0x81`).

---

## 6. Canonical Byte-Level Test Vectors

1. **Ctrl+C pressed** (`modLCtrl = 0x01`, `keyC = 0x06`):
   - Payload (8B): `01 00 06 00 00 00 00 00`
   - Wire frame (9B): `01 01 00 06 00 00 00 00 00`
2. **Keyboard all released**:
   - Payload (8B): `00 00 00 00 00 00 00 00`
   - Wire frame (9B): `01 00 00 00 00 00 00 00 00`
3. **Mouse move `dx=+10, dy=-5` with Left button held (`0x01`)**:
   - Payload (5B): `01 0A FB 00 00`
   - Wire frame (6B): `02 01 0A FB 00 00`
4. **Mouse vertical scroll `-3`, horizontal pan `+2`**:
   - Payload (5B): `00 00 00 FD 02`
   - Wire frame (6B): `02 00 00 00 FD 02`
5. **Consumer Volume Up (`0x00E9`)**:
   - Payload (2B): `E9 00`
   - Wire frame (3B): `03 E9 00`
6. **Release All wire frame**:
   - Wire frame (1B): `FF`
