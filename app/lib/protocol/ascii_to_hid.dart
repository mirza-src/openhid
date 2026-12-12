import 'hid_codes.dart';

class HidKeyStroke {
  final int modifiers;
  final int keyCode;

  const HidKeyStroke(this.modifiers, this.keyCode);

  @override
  bool operator ==(Object other) =>
      other is HidKeyStroke &&
      other.modifiers == modifiers &&
      other.keyCode == keyCode;

  @override
  int get hashCode => Object.hash(modifiers, keyCode);

  @override
  String toString() => 'HidKeyStroke(mod: 0x${modifiers.toRadixString(16)}, key: 0x${keyCode.toRadixString(16)})';
}

/// Converts printable ASCII text (US QWERTY HID scan codes), `\n`, and `\t`
/// into a sequence of HID key strokes.
class AsciiToHid {
  AsciiToHid._();

  static const Map<String, HidKeyStroke> _special = {
    '\n': HidKeyStroke(0, HidCodes.enter),
    '\t': HidKeyStroke(0, HidCodes.tab),
    ' ': HidKeyStroke(0, HidCodes.space),
    '-': HidKeyStroke(0, HidCodes.minus),
    '_': HidKeyStroke(HidCodes.modLShift, HidCodes.minus),
    '=': HidKeyStroke(0, HidCodes.equal),
    '+': HidKeyStroke(HidCodes.modLShift, HidCodes.equal),
    '[': HidKeyStroke(0, HidCodes.leftBracket),
    '{': HidKeyStroke(HidCodes.modLShift, HidCodes.leftBracket),
    ']': HidKeyStroke(0, HidCodes.rightBracket),
    '}': HidKeyStroke(HidCodes.modLShift, HidCodes.rightBracket),
    '\\': HidKeyStroke(0, HidCodes.backslash),
    '|': HidKeyStroke(HidCodes.modLShift, HidCodes.backslash),
    ';': HidKeyStroke(0, HidCodes.semicolon),
    ':': HidKeyStroke(HidCodes.modLShift, HidCodes.semicolon),
    "'": HidKeyStroke(0, HidCodes.apostrophe),
    '"': HidKeyStroke(HidCodes.modLShift, HidCodes.apostrophe),
    '`': HidKeyStroke(0, HidCodes.grave),
    '~': HidKeyStroke(HidCodes.modLShift, HidCodes.grave),
    ',': HidKeyStroke(0, HidCodes.comma),
    '<': HidKeyStroke(HidCodes.modLShift, HidCodes.comma),
    '.': HidKeyStroke(0, HidCodes.period),
    '>': HidKeyStroke(HidCodes.modLShift, HidCodes.period),
    '/': HidKeyStroke(0, HidCodes.slash),
    '?': HidKeyStroke(HidCodes.modLShift, HidCodes.slash),
    '!': HidKeyStroke(HidCodes.modLShift, HidCodes.key1),
    '@': HidKeyStroke(HidCodes.modLShift, HidCodes.key2),
    '#': HidKeyStroke(HidCodes.modLShift, HidCodes.key3),
    r'$': HidKeyStroke(HidCodes.modLShift, HidCodes.key4),
    '%': HidKeyStroke(HidCodes.modLShift, HidCodes.key5),
    '^': HidKeyStroke(HidCodes.modLShift, HidCodes.key6),
    '&': HidKeyStroke(HidCodes.modLShift, HidCodes.key7),
    '*': HidKeyStroke(HidCodes.modLShift, HidCodes.key8),
    '(': HidKeyStroke(HidCodes.modLShift, HidCodes.key9),
    ')': HidKeyStroke(HidCodes.modLShift, HidCodes.key0),
  };

  static HidKeyStroke? convertChar(String ch) {
    if (ch.isEmpty) return null;
    final special = _special[ch];
    if (special != null) return special;

    final code = ch.codeUnitAt(0);
    // Lowercase a-z
    if (code >= 0x61 && code <= 0x7A) {
      return HidKeyStroke(0, HidCodes.keyA + (code - 0x61));
    }
    // Uppercase A-Z
    if (code >= 0x41 && code <= 0x5A) {
      return HidKeyStroke(HidCodes.modLShift, HidCodes.keyA + (code - 0x41));
    }
    // Digits 1-9
    if (code >= 0x31 && code <= 0x39) {
      return HidKeyStroke(0, HidCodes.key1 + (code - 0x31));
    }
    // Digit 0
    if (code == 0x30) {
      return const HidKeyStroke(0, HidCodes.key0);
    }
    return null;
  }

  static List<HidKeyStroke> convertString(String text) {
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final result = <HidKeyStroke>[];
    for (int i = 0; i < normalized.length; i++) {
      final stroke = convertChar(normalized[i]);
      if (stroke != null) {
        result.add(stroke);
      }
    }
    return result;
  }
}
