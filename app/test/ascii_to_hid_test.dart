import 'package:flutter_test/flutter_test.dart';
import 'package:openhid/protocol/ascii_to_hid.dart';
import 'package:openhid/protocol/hid_codes.dart';

void main() {
  test('Converts lowercase, uppercase, digits, symbols, tab, newline', () {
    final strokes = AsciiToHid.convertString('Hi!\n\t1@');
    expect(strokes, const [
      HidKeyStroke(HidCodes.modLShift, HidCodes.keyH),
      HidKeyStroke(0, HidCodes.keyI),
      HidKeyStroke(HidCodes.modLShift, HidCodes.key1),
      HidKeyStroke(0, HidCodes.enter),
      HidKeyStroke(0, HidCodes.tab),
      HidKeyStroke(0, HidCodes.key1),
      HidKeyStroke(HidCodes.modLShift, HidCodes.key2),
    ]);
  });

  test('Normalizes CRLF to single Enter', () {
    final strokes = AsciiToHid.convertString('a\r\nb');
    expect(strokes, const [
      HidKeyStroke(0, HidCodes.keyA),
      HidKeyStroke(0, HidCodes.enter),
      HidKeyStroke(0, HidCodes.keyB),
    ]);
  });
}
