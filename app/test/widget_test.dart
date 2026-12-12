import 'package:flutter_test/flutter_test.dart';
import 'package:openhid/main.dart';
import 'package:openhid/models/app_settings.dart';
import 'package:openhid/transport/transport_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'modifier_state_test.dart';

void main() {
  testWidgets('OpenHidApp renders control workspace and switches ANSI/ISO', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final fake = FakeHidTransport();
    final mgr = TransportManager(initialTransport: fake);

    await tester.pumpWidget(OpenHidApp(manager: mgr));
    await tester.pump();

    // ANSI mode shows Ctrl, Super, Alt, Space, RAlt, Esc, F1
    expect(find.text('Ctrl'), findsWidgets);
    expect(find.text('Super'), findsWidgets);
    expect(find.text('Alt'), findsWidgets);
    expect(find.text('Esc'), findsWidgets);
    expect(find.text('F1'), findsOneWidget);
    expect(find.text('AltGr'), findsWidgets); // Modifier bar has AltGr; keyboard has RAlt
    // Only comma's shift label has '<' in ANSI mode
    expect(find.text('<'), findsOneWidget);

    // Switch to ISO layout -> exposes <>| key ('<') and ISO '#'
    await mgr.updateSettings(
      mgr.settings.copyWith(physicalLayout: KeyboardPhysicalLayout.iso),
    );
    await tester.pump();
    expect(find.text('<'), findsNWidgets(2));
    expect(find.text('#'), findsNWidgets(2));

    // Switch workspace tabs without overflow
    await tester.tap(find.text('Num/Media'));
    await tester.pump();
    expect(find.text('Desktop Numpad'), findsOneWidget);

    await tester.tap(find.text('Type'));
    await tester.pump();
    expect(find.text('Send + Enter'), findsOneWidget);

    await tester.tap(find.text('Macros'));
    await tester.pump();
    expect(find.text('New Macro'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);

    mgr.dispose();
  });
}
