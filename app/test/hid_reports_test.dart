import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openhid/protocol/hid_codes.dart';
import 'package:openhid/protocol/hid_reports.dart';

void main() {
  group('Canonical protocol SPEC.md test vectors', () {
    test('Vector 1: Ctrl+C pressed', () {
      final payload = HidReports.encodeKeyboardPayload(
        HidCodes.modLCtrl,
        [HidCodes.keyC],
      );
      expect(payload, Uint8List.fromList([0x01, 0x00, 0x06, 0, 0, 0, 0, 0]));

      final frame = HidReports.frameKeyboardReport(
        HidCodes.modLCtrl,
        [HidCodes.keyC],
      );
      expect(frame, Uint8List.fromList([0x01, 0x01, 0x00, 0x06, 0, 0, 0, 0, 0]));
    });

    test('Vector 2: Keyboard all released', () {
      final payload = HidReports.encodeKeyboardPayload(0, const []);
      expect(payload, Uint8List(8));
      final frame = HidReports.frameKeyboardReport(0, const []);
      expect(frame, Uint8List.fromList([0x01, 0, 0, 0, 0, 0, 0, 0, 0]));
    });

    test('Vector 3: Mouse move +10,-5 with Left button held', () {
      final payload = HidReports.encodeMousePayload(HidCodes.mouseLeft, 10, -5, 0, 0);
      expect(payload, Uint8List.fromList([0x01, 0x0A, 0xFB, 0x00, 0x00]));
      final frame = HidReports.frameMouseReport(HidCodes.mouseLeft, 10, -5, 0, 0);
      expect(frame, Uint8List.fromList([0x02, 0x01, 0x0A, 0xFB, 0x00, 0x00]));
    });

    test('Vector 4: Mouse scroll v=-3, h=+2', () {
      final payload = HidReports.encodeMousePayload(0, 0, 0, -3, 2);
      expect(payload, Uint8List.fromList([0x00, 0x00, 0x00, 0xFD, 0x02]));
      final frame = HidReports.frameMouseReport(0, 0, 0, -3, 2);
      expect(frame, Uint8List.fromList([0x02, 0x00, 0x00, 0x00, 0xFD, 0x02]));
    });

    test('Vector 5: Consumer Volume Up (0x00E9)', () {
      final payload = HidReports.encodeConsumerPayload(HidCodes.mediaVolUp);
      expect(payload, Uint8List.fromList([0xE9, 0x00]));
      final frame = HidReports.frameConsumerReport(HidCodes.mediaVolUp);
      expect(frame, Uint8List.fromList([0x03, 0xE9, 0x00]));
    });

    test('Vector 6: Release All wire frame', () {
      expect(HidReports.frameReleaseAllReport(), Uint8List.fromList([0xFF]));
    });
  });

  group('Edge cases', () {
    test('Keyboard deduplicates keys and enforces 6KRO limit', () {
      final payload = HidReports.encodeKeyboardPayload(0, [
        HidCodes.keyA,
        HidCodes.keyA,
        HidCodes.keyB,
        HidCodes.keyC,
        HidCodes.keyD,
        HidCodes.keyE,
        HidCodes.keyF,
        HidCodes.keyG,
      ]);
      expect(
        payload,
        Uint8List.fromList([
          0x00,
          0x00,
          HidCodes.keyA,
          HidCodes.keyB,
          HidCodes.keyC,
          HidCodes.keyD,
          HidCodes.keyE,
          HidCodes.keyF,
        ]),
      );
    });

    test('Mouse clamps deltas to [-127, 127]', () {
      final payload = HidReports.encodeMousePayload(0, 500, -500, 200, -200);
      expect(payload, Uint8List.fromList([0x00, 0x7F, 0x81, 0x7F, 0x81]));
    });
  });
}
