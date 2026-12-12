/// USB HID Usage Page 0x07 (Keyboard/Keypad), Page 0x0C (Consumer),
/// and Mouse Button bitmasks.
class HidCodes {
  HidCodes._();

  // Modifier bitmasks (Keyboard Report Byte 0)
  static const int modLCtrl = 0x01;
  static const int modLShift = 0x02;
  static const int modLAlt = 0x04;
  static const int modLGui = 0x08;
  static const int modRCtrl = 0x10;
  static const int modRShift = 0x20;
  static const int modRAlt = 0x40; // AltGr on ISO layouts
  static const int modRGui = 0x80;

  // Mouse button bitmasks (Mouse Report Byte 0)
  static const int mouseLeft = 0x01;
  static const int mouseRight = 0x02;
  static const int mouseMiddle = 0x04;
  static const int mouseBack = 0x08;
  static const int mouseForward = 0x10;

  // Letters A..Z (0x04..0x1D)
  static const int keyA = 0x04;
  static const int keyB = 0x05;
  static const int keyC = 0x06;
  static const int keyD = 0x07;
  static const int keyE = 0x08;
  static const int keyF = 0x09;
  static const int keyG = 0x0A;
  static const int keyH = 0x0B;
  static const int keyI = 0x0C;
  static const int keyJ = 0x0D;
  static const int keyK = 0x0E;
  static const int keyL = 0x0F;
  static const int keyM = 0x10;
  static const int keyN = 0x11;
  static const int keyO = 0x12;
  static const int keyP = 0x13;
  static const int keyQ = 0x14;
  static const int keyR = 0x15;
  static const int keyS = 0x16;
  static const int keyT = 0x17;
  static const int keyU = 0x18;
  static const int keyV = 0x19;
  static const int keyW = 0x1A;
  static const int keyX = 0x1B;
  static const int keyY = 0x1C;
  static const int keyZ = 0x1D;

  // Number Row 1..0 (0x1E..0x27)
  static const int key1 = 0x1E;
  static const int key2 = 0x1F;
  static const int key3 = 0x20;
  static const int key4 = 0x21;
  static const int key5 = 0x22;
  static const int key6 = 0x23;
  static const int key7 = 0x24;
  static const int key8 = 0x25;
  static const int key9 = 0x26;
  static const int key0 = 0x27;

  // Control & Whitespace
  static const int enter = 0x28;
  static const int escape = 0x29;
  static const int backspace = 0x2A;
  static const int tab = 0x2B;
  static const int space = 0x2C;

  // Symbols & CapsLock
  static const int minus = 0x2D;
  static const int equal = 0x2E;
  static const int leftBracket = 0x2F;
  static const int rightBracket = 0x30;
  static const int backslash = 0x31;
  static const int nonUsHash = 0x32; // ISO # ~
  static const int semicolon = 0x33;
  static const int apostrophe = 0x34;
  static const int grave = 0x35;
  static const int comma = 0x36;
  static const int period = 0x37;
  static const int slash = 0x38;
  static const int capsLock = 0x39;

  // Function Keys F1..F12
  static const int f1 = 0x3A;
  static const int f2 = 0x3B;
  static const int f3 = 0x3C;
  static const int f4 = 0x3D;
  static const int f5 = 0x3E;
  static const int f6 = 0x3F;
  static const int f7 = 0x40;
  static const int f8 = 0x41;
  static const int f9 = 0x42;
  static const int f10 = 0x43;
  static const int f11 = 0x44;
  static const int f12 = 0x45;

  // Navigation & System
  static const int printScreen = 0x46;
  static const int scrollLock = 0x47;
  static const int pause = 0x48;
  static const int insert = 0x49;
  static const int home = 0x4A;
  static const int pageUp = 0x4B;
  static const int delete = 0x4C;
  static const int end = 0x4D;
  static const int pageDown = 0x4E;
  static const int arrowRight = 0x4F;
  static const int arrowLeft = 0x50;
  static const int arrowDown = 0x51;
  static const int arrowUp = 0x52;

  // Numpad
  static const int numLock = 0x53;
  static const int kpDivide = 0x54;
  static const int kpMultiply = 0x55;
  static const int kpMinus = 0x56;
  static const int kpPlus = 0x57;
  static const int kpEnter = 0x58;
  static const int kp1 = 0x59;
  static const int kp2 = 0x5A;
  static const int kp3 = 0x5B;
  static const int kp4 = 0x5C;
  static const int kp5 = 0x5D;
  static const int kp6 = 0x5E;
  static const int kp7 = 0x5F;
  static const int kp8 = 0x60;
  static const int kp9 = 0x61;
  static const int kp0 = 0x62;
  static const int kpDot = 0x63;

  // ISO Extra & Context Menu
  static const int nonUsBackslash = 0x64; // ISO < > |
  static const int application = 0x65; // Context Menu

  // Consumer Control Usages (Page 0x0C)
  static const int mediaPlayPause = 0x00CD;
  static const int mediaNextTrack = 0x00B5;
  static const int mediaPrevTrack = 0x00B6;
  static const int mediaStop = 0x00B7;
  static const int mediaMute = 0x00E2;
  static const int mediaVolUp = 0x00E9;
  static const int mediaVolDown = 0x00EA;
  static const int mediaBrightUp = 0x006F;
  static const int mediaBrightDown = 0x0070;
  static const int acBack = 0x0224;
  static const int acForward = 0x0225;

  /// Human-readable label map for macro editor & UI.
  static const Map<int, String> namedKeys = {
    0x00: 'None (Modifiers Only)',
    keyA: 'A',
    keyB: 'B',
    keyC: 'C',
    keyD: 'D',
    keyE: 'E',
    keyF: 'F',
    keyG: 'G',
    keyH: 'H',
    keyI: 'I',
    keyJ: 'J',
    keyK: 'K',
    keyL: 'L',
    keyM: 'M',
    keyN: 'N',
    keyO: 'O',
    keyP: 'P',
    keyQ: 'Q',
    keyR: 'R',
    keyS: 'S',
    keyT: 'T',
    keyU: 'U',
    keyV: 'V',
    keyW: 'W',
    keyX: 'X',
    keyY: 'Y',
    keyZ: 'Z',
    key1: '1',
    key2: '2',
    key3: '3',
    key4: '4',
    key5: '5',
    key6: '6',
    key7: '7',
    key8: '8',
    key9: '9',
    key0: '0',
    enter: 'Enter',
    escape: 'Esc',
    backspace: 'Backspace',
    tab: 'Tab',
    space: 'Space',
    minus: '- _',
    equal: '= +',
    leftBracket: '[ {',
    rightBracket: '] }',
    backslash: '\\ |',
    nonUsHash: '# ~ (ISO)',
    semicolon: '; :',
    apostrophe: "' \"",
    grave: '` ~',
    comma: ', <',
    period: '. >',
    slash: '/ ?',
    capsLock: 'Caps Lock',
    f1: 'F1',
    f2: 'F2',
    f3: 'F3',
    f4: 'F4',
    f5: 'F5',
    f6: 'F6',
    f7: 'F7',
    f8: 'F8',
    f9: 'F9',
    f10: 'F10',
    f11: 'F11',
    f12: 'F12',
    printScreen: 'PrtSc',
    scrollLock: 'ScrLk',
    pause: 'Pause',
    insert: 'Insert',
    home: 'Home',
    pageUp: 'Page Up',
    delete: 'Delete',
    end: 'End',
    pageDown: 'Page Down',
    arrowRight: 'Right Arrow',
    arrowLeft: 'Left Arrow',
    arrowDown: 'Down Arrow',
    arrowUp: 'Up Arrow',
    nonUsBackslash: '< > | (ISO)',
    application: 'Menu',
  };
}
