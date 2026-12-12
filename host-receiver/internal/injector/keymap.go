package injector

// KeyMapping maps a USB HID Usage Page 0x07 code to OS-specific key codes.
type KeyMapping struct {
	LinuxEvdev uint16
	WinScan    uint16
	WinExt     bool
	MacKeyCode uint16
	HasMac     bool
}

// ConsumerMapping maps a USB Consumer Control Usage Page 0x0C code to OS codes.
type ConsumerMapping struct {
	LinuxEvdev uint16
	WinVK      uint16
}

// HIDToOS maps USB HID Page 0x07 usages (including ANSI, ISO 0x32/0x64,
// modifiers 0xE0..0xE7, F1..F12, nav cluster, numpad, and Menu 0x65).
var HIDToOS = map[byte]KeyMapping{
	// Letters A..Z (0x04..0x1D)
	0x04: {LinuxEvdev: 30, WinScan: 0x1E, MacKeyCode: 0x00, HasMac: true},  // A
	0x05: {LinuxEvdev: 48, WinScan: 0x30, MacKeyCode: 0x0B, HasMac: true},  // B
	0x06: {LinuxEvdev: 46, WinScan: 0x2E, MacKeyCode: 0x08, HasMac: true},  // C
	0x07: {LinuxEvdev: 32, WinScan: 0x20, MacKeyCode: 0x02, HasMac: true},  // D
	0x08: {LinuxEvdev: 18, WinScan: 0x12, MacKeyCode: 0x0E, HasMac: true},  // E
	0x09: {LinuxEvdev: 33, WinScan: 0x21, MacKeyCode: 0x03, HasMac: true},  // F
	0x0A: {LinuxEvdev: 34, WinScan: 0x22, MacKeyCode: 0x05, HasMac: true},  // G
	0x0B: {LinuxEvdev: 35, WinScan: 0x23, MacKeyCode: 0x04, HasMac: true},  // H
	0x0C: {LinuxEvdev: 23, WinScan: 0x17, MacKeyCode: 0x22, HasMac: true},  // I
	0x0D: {LinuxEvdev: 36, WinScan: 0x24, MacKeyCode: 0x26, HasMac: true},  // J
	0x0E: {LinuxEvdev: 37, WinScan: 0x25, MacKeyCode: 0x28, HasMac: true},  // K
	0x0F: {LinuxEvdev: 38, WinScan: 0x26, MacKeyCode: 0x25, HasMac: true},  // L
	0x10: {LinuxEvdev: 50, WinScan: 0x32, MacKeyCode: 0x2E, HasMac: true},  // M
	0x11: {LinuxEvdev: 49, WinScan: 0x31, MacKeyCode: 0x2D, HasMac: true},  // N
	0x12: {LinuxEvdev: 24, WinScan: 0x18, MacKeyCode: 0x1F, HasMac: true},  // O
	0x13: {LinuxEvdev: 25, WinScan: 0x19, MacKeyCode: 0x23, HasMac: true},  // P
	0x14: {LinuxEvdev: 16, WinScan: 0x10, MacKeyCode: 0x0C, HasMac: true},  // Q
	0x15: {LinuxEvdev: 19, WinScan: 0x13, MacKeyCode: 0x0F, HasMac: true},  // R
	0x16: {LinuxEvdev: 31, WinScan: 0x1F, MacKeyCode: 0x01, HasMac: true},  // S
	0x17: {LinuxEvdev: 20, WinScan: 0x14, MacKeyCode: 0x11, HasMac: true},  // T
	0x18: {LinuxEvdev: 22, WinScan: 0x16, MacKeyCode: 0x20, HasMac: true},  // U
	0x19: {LinuxEvdev: 47, WinScan: 0x2F, MacKeyCode: 0x09, HasMac: true},  // V
	0x1A: {LinuxEvdev: 17, WinScan: 0x11, MacKeyCode: 0x0D, HasMac: true},  // W
	0x1B: {LinuxEvdev: 45, WinScan: 0x2D, MacKeyCode: 0x07, HasMac: true},  // X
	0x1C: {LinuxEvdev: 21, WinScan: 0x15, MacKeyCode: 0x10, HasMac: true},  // Y
	0x1D: {LinuxEvdev: 44, WinScan: 0x2C, MacKeyCode: 0x06, HasMac: true},  // Z

	// Digits 1..0 (0x1E..0x27)
	0x1E: {LinuxEvdev: 2, WinScan: 0x02, MacKeyCode: 0x12, HasMac: true},  // 1
	0x1F: {LinuxEvdev: 3, WinScan: 0x03, MacKeyCode: 0x13, HasMac: true},  // 2
	0x20: {LinuxEvdev: 4, WinScan: 0x04, MacKeyCode: 0x14, HasMac: true},  // 3
	0x21: {LinuxEvdev: 5, WinScan: 0x05, MacKeyCode: 0x15, HasMac: true},  // 4
	0x22: {LinuxEvdev: 6, WinScan: 0x06, MacKeyCode: 0x17, HasMac: true},  // 5
	0x23: {LinuxEvdev: 7, WinScan: 0x07, MacKeyCode: 0x16, HasMac: true},  // 6
	0x24: {LinuxEvdev: 8, WinScan: 0x08, MacKeyCode: 0x1A, HasMac: true},  // 7
	0x25: {LinuxEvdev: 9, WinScan: 0x09, MacKeyCode: 0x1C, HasMac: true},  // 8
	0x26: {LinuxEvdev: 10, WinScan: 0x0A, MacKeyCode: 0x19, HasMac: true}, // 9
	0x27: {LinuxEvdev: 11, WinScan: 0x0B, MacKeyCode: 0x1D, HasMac: true}, // 0

	// Enter, Esc, Backspace, Tab, Space
	0x28: {LinuxEvdev: 28, WinScan: 0x1C, MacKeyCode: 0x24, HasMac: true}, // Enter
	0x29: {LinuxEvdev: 1, WinScan: 0x01, MacKeyCode: 0x35, HasMac: true},  // Escape
	0x2A: {LinuxEvdev: 14, WinScan: 0x0E, MacKeyCode: 0x33, HasMac: true}, // Backspace
	0x2B: {LinuxEvdev: 15, WinScan: 0x0F, MacKeyCode: 0x30, HasMac: true}, // Tab
	0x2C: {LinuxEvdev: 57, WinScan: 0x39, MacKeyCode: 0x31, HasMac: true}, // Space

	// Symbols & CapsLock
	0x2D: {LinuxEvdev: 12, WinScan: 0x0C, MacKeyCode: 0x1B, HasMac: true}, // - _
	0x2E: {LinuxEvdev: 13, WinScan: 0x0D, MacKeyCode: 0x18, HasMac: true}, // = +
	0x2F: {LinuxEvdev: 26, WinScan: 0x1A, MacKeyCode: 0x21, HasMac: true}, // [ {
	0x30: {LinuxEvdev: 27, WinScan: 0x1B, MacKeyCode: 0x1E, HasMac: true}, // ] }
	0x31: {LinuxEvdev: 43, WinScan: 0x2B, MacKeyCode: 0x2A, HasMac: true}, // \ |
	0x32: {LinuxEvdev: 43, WinScan: 0x2B, MacKeyCode: 0x2A, HasMac: true}, // ISO # ~
	0x33: {LinuxEvdev: 39, WinScan: 0x27, MacKeyCode: 0x29, HasMac: true}, // ; :
	0x34: {LinuxEvdev: 40, WinScan: 0x28, MacKeyCode: 0x27, HasMac: true}, // ' "
	0x35: {LinuxEvdev: 41, WinScan: 0x29, MacKeyCode: 0x32, HasMac: true}, // ` ~
	0x36: {LinuxEvdev: 51, WinScan: 0x33, MacKeyCode: 0x2B, HasMac: true}, // , <
	0x37: {LinuxEvdev: 52, WinScan: 0x34, MacKeyCode: 0x2F, HasMac: true}, // . >
	0x38: {LinuxEvdev: 53, WinScan: 0x35, MacKeyCode: 0x2C, HasMac: true}, // / ?
	0x39: {LinuxEvdev: 58, WinScan: 0x3A, MacKeyCode: 0x39, HasMac: true}, // CapsLock

	// F1..F12
	0x3A: {LinuxEvdev: 59, WinScan: 0x3B, MacKeyCode: 0x7A, HasMac: true}, // F1
	0x3B: {LinuxEvdev: 60, WinScan: 0x3C, MacKeyCode: 0x78, HasMac: true}, // F2
	0x3C: {LinuxEvdev: 61, WinScan: 0x3D, MacKeyCode: 0x63, HasMac: true}, // F3
	0x3D: {LinuxEvdev: 62, WinScan: 0x3E, MacKeyCode: 0x76, HasMac: true}, // F4
	0x3E: {LinuxEvdev: 63, WinScan: 0x3F, MacKeyCode: 0x60, HasMac: true}, // F5
	0x3F: {LinuxEvdev: 64, WinScan: 0x40, MacKeyCode: 0x61, HasMac: true}, // F6
	0x40: {LinuxEvdev: 65, WinScan: 0x41, MacKeyCode: 0x62, HasMac: true}, // F7
	0x41: {LinuxEvdev: 66, WinScan: 0x42, MacKeyCode: 0x64, HasMac: true}, // F8
	0x42: {LinuxEvdev: 67, WinScan: 0x43, MacKeyCode: 0x65, HasMac: true}, // F9
	0x43: {LinuxEvdev: 68, WinScan: 0x44, MacKeyCode: 0x6D, HasMac: true}, // F10
	0x44: {LinuxEvdev: 87, WinScan: 0x57, MacKeyCode: 0x67, HasMac: true}, // F11
	0x45: {LinuxEvdev: 88, WinScan: 0x58, MacKeyCode: 0x6F, HasMac: true}, // F12

	// Nav & System
	0x46: {LinuxEvdev: 99, WinScan: 0x37, WinExt: true, MacKeyCode: 0x69, HasMac: true},  // PrintScreen
	0x47: {LinuxEvdev: 70, WinScan: 0x46, MacKeyCode: 0x6B, HasMac: true},                // ScrollLock
	0x48: {LinuxEvdev: 119, WinScan: 0x45, MacKeyCode: 0x71, HasMac: true},               // Pause
	0x49: {LinuxEvdev: 110, WinScan: 0x52, WinExt: true, MacKeyCode: 0x72, HasMac: true}, // Insert
	0x4A: {LinuxEvdev: 102, WinScan: 0x47, WinExt: true, MacKeyCode: 0x73, HasMac: true}, // Home
	0x4B: {LinuxEvdev: 104, WinScan: 0x49, WinExt: true, MacKeyCode: 0x74, HasMac: true}, // PageUp
	0x4C: {LinuxEvdev: 111, WinScan: 0x53, WinExt: true, MacKeyCode: 0x75, HasMac: true}, // Delete
	0x4D: {LinuxEvdev: 107, WinScan: 0x4F, WinExt: true, MacKeyCode: 0x77, HasMac: true}, // End
	0x4E: {LinuxEvdev: 109, WinScan: 0x51, WinExt: true, MacKeyCode: 0x79, HasMac: true}, // PageDown
	0x4F: {LinuxEvdev: 106, WinScan: 0x4D, WinExt: true, MacKeyCode: 0x7C, HasMac: true}, // Right
	0x50: {LinuxEvdev: 105, WinScan: 0x4B, WinExt: true, MacKeyCode: 0x7B, HasMac: true}, // Left
	0x51: {LinuxEvdev: 108, WinScan: 0x50, WinExt: true, MacKeyCode: 0x7D, HasMac: true}, // Down
	0x52: {LinuxEvdev: 103, WinScan: 0x48, WinExt: true, MacKeyCode: 0x7E, HasMac: true}, // Up

	// Numpad
	0x53: {LinuxEvdev: 69, WinScan: 0x45, WinExt: true, MacKeyCode: 0x47, HasMac: true}, // NumLock
	0x54: {LinuxEvdev: 98, WinScan: 0x35, WinExt: true, MacKeyCode: 0x4B, HasMac: true}, // KP /
	0x55: {LinuxEvdev: 55, WinScan: 0x37, MacKeyCode: 0x43, HasMac: true},               // KP *
	0x56: {LinuxEvdev: 74, WinScan: 0x4A, MacKeyCode: 0x4E, HasMac: true},               // KP -
	0x57: {LinuxEvdev: 78, WinScan: 0x4E, MacKeyCode: 0x45, HasMac: true},               // KP +
	0x58: {LinuxEvdev: 96, WinScan: 0x1C, WinExt: true, MacKeyCode: 0x4C, HasMac: true}, // KP Enter
	0x59: {LinuxEvdev: 79, WinScan: 0x4F, MacKeyCode: 0x53, HasMac: true},               // KP 1
	0x5A: {LinuxEvdev: 80, WinScan: 0x50, MacKeyCode: 0x54, HasMac: true},               // KP 2
	0x5B: {LinuxEvdev: 81, WinScan: 0x51, MacKeyCode: 0x55, HasMac: true},               // KP 3
	0x5C: {LinuxEvdev: 75, WinScan: 0x4B, MacKeyCode: 0x56, HasMac: true},               // KP 4
	0x5D: {LinuxEvdev: 76, WinScan: 0x4C, MacKeyCode: 0x57, HasMac: true},               // KP 5
	0x5E: {LinuxEvdev: 77, WinScan: 0x4D, MacKeyCode: 0x58, HasMac: true},               // KP 6
	0x5F: {LinuxEvdev: 71, WinScan: 0x47, MacKeyCode: 0x59, HasMac: true},               // KP 7
	0x60: {LinuxEvdev: 72, WinScan: 0x48, MacKeyCode: 0x5B, HasMac: true},               // KP 8
	0x61: {LinuxEvdev: 73, WinScan: 0x49, MacKeyCode: 0x5C, HasMac: true},               // KP 9
	0x62: {LinuxEvdev: 82, WinScan: 0x52, MacKeyCode: 0x52, HasMac: true},               // KP 0
	0x63: {LinuxEvdev: 83, WinScan: 0x53, MacKeyCode: 0x41, HasMac: true},               // KP .

	// ISO extra & Application (Context Menu)
	0x64: {LinuxEvdev: 86, WinScan: 0x56, MacKeyCode: 0x0A, HasMac: true},                // ISO < > |
	0x65: {LinuxEvdev: 127, WinScan: 0x5D, WinExt: true, MacKeyCode: 0x6E, HasMac: true}, // Application / Menu

	// Modifiers (0xE0..0xE7)
	0xE0: {LinuxEvdev: 29, WinScan: 0x1D, MacKeyCode: 0x3B, HasMac: true},                // Left Ctrl
	0xE1: {LinuxEvdev: 42, WinScan: 0x2A, MacKeyCode: 0x38, HasMac: true},                // Left Shift
	0xE2: {LinuxEvdev: 56, WinScan: 0x38, MacKeyCode: 0x3A, HasMac: true},                // Left Alt
	0xE3: {LinuxEvdev: 125, WinScan: 0x5B, WinExt: true, MacKeyCode: 0x37, HasMac: true}, // Left GUI / Super
	0xE4: {LinuxEvdev: 97, WinScan: 0x1D, WinExt: true, MacKeyCode: 0x3E, HasMac: true},  // Right Ctrl
	0xE5: {LinuxEvdev: 54, WinScan: 0x36, MacKeyCode: 0x3C, HasMac: true},                // Right Shift
	0xE6: {LinuxEvdev: 100, WinScan: 0x38, WinExt: true, MacKeyCode: 0x3D, HasMac: true}, // Right Alt / AltGr
	0xE7: {LinuxEvdev: 126, WinScan: 0x5C, WinExt: true, MacKeyCode: 0x36, HasMac: true}, // Right GUI
}

// ConsumerToOS maps USB Consumer Control Usage Page 0x0C codes.
var ConsumerToOS = map[uint16]ConsumerMapping{
	0x00CD: {LinuxEvdev: 164, WinVK: 0xB3}, // Play/Pause (KEY_PLAYPAUSE / VK_MEDIA_PLAY_PAUSE)
	0x00B5: {LinuxEvdev: 163, WinVK: 0xB0}, // Next Track (KEY_NEXTSONG / VK_MEDIA_NEXT_TRACK)
	0x00B6: {LinuxEvdev: 165, WinVK: 0xB1}, // Prev Track (KEY_PREVIOUSSONG / VK_MEDIA_PREV_TRACK)
	0x00B7: {LinuxEvdev: 166, WinVK: 0xB2}, // Stop (KEY_STOPCD / VK_MEDIA_STOP)
	0x00E2: {LinuxEvdev: 113, WinVK: 0xAD}, // Mute (KEY_MUTE / VK_VOLUME_MUTE)
	0x00EA: {LinuxEvdev: 114, WinVK: 0xAE}, // Volume Down (KEY_VOLUMEDOWN / VK_VOLUME_DOWN)
	0x00E9: {LinuxEvdev: 115, WinVK: 0xAF}, // Volume Up (KEY_VOLUMEUP / VK_VOLUME_UP)
	0x006F: {LinuxEvdev: 225, WinVK: 0x00}, // Brightness Up (KEY_BRIGHTNESSUP)
	0x0070: {LinuxEvdev: 224, WinVK: 0x00}, // Brightness Down (KEY_BRIGHTNESSDOWN)
	0x0224: {LinuxEvdev: 158, WinVK: 0xA6}, // AC Back (KEY_BACK / VK_BROWSER_BACK)
	0x0225: {LinuxEvdev: 159, WinVK: 0xA7}, // AC Forward (KEY_FORWARD / VK_BROWSER_FORWARD)
}
