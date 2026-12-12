import 'package:material_ui/material_ui.dart';
import '../../models/app_settings.dart';
import '../../transport/transport_manager.dart';

class SettingsScreen extends StatelessWidget {
  final TransportManager manager;

  const SettingsScreen({super.key, required this.manager});

  @override
  Widget build(BuildContext context) {
    final s = manager.settings;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'Physical Keyboard Layout',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        const Text(
          'Bluetooth HID sends hardware scan codes mapped by your computer OS language layout. Toggle ISO to expose the extra <>| key and AltGr.',
          style: TextStyle(fontSize: 12, color: Colors.white60),
        ),
        const SizedBox(height: 10),
        SegmentedButton<KeyboardPhysicalLayout>(
          segments: const [
            ButtonSegment(value: KeyboardPhysicalLayout.ansi, label: Text('US ANSI')),
            ButtonSegment(value: KeyboardPhysicalLayout.iso, label: Text('ISO (EU / AltGr)')),
          ],
          selected: {s.physicalLayout},
          onSelectionChanged: (sel) =>
              manager.updateSettings(s.copyWith(physicalLayout: sel.first)),
        ),
        const Divider(height: 28),
        const Text(
          'Trackpad & Mouse',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text('Pointer Sensitivity: ${s.pointerSensitivity.toStringAsFixed(2)}x'),
        Slider(
          value: s.pointerSensitivity,
          min: 0.3,
          max: 3.0,
          divisions: 27,
          onChanged: (v) => manager.updateSettings(s.copyWith(pointerSensitivity: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pointer Acceleration'),
          subtitle: const Text('Faster flicks move the cursor further'),
          value: s.pointerAcceleration,
          onChanged: (v) => manager.updateSettings(s.copyWith(pointerAcceleration: v)),
        ),
        Text('Scroll Speed: ${s.scrollSensitivity.toStringAsFixed(2)}x'),
        Slider(
          value: s.scrollSensitivity,
          min: 0.3,
          max: 3.0,
          divisions: 27,
          onChanged: (v) => manager.updateSettings(s.copyWith(scrollSensitivity: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Natural Scrolling'),
          value: s.naturalScroll,
          onChanged: (v) => manager.updateSettings(s.copyWith(naturalScroll: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tap-to-Click Gestures'),
          subtitle: const Text('1-finger tap = Left, 2-finger = Right, 3-finger = Middle'),
          value: s.tapToClick,
          onChanged: (v) => manager.updateSettings(s.copyWith(tapToClick: v)),
        ),
        const Divider(height: 28),
        const Text(
          'General',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Haptic Key Feedback'),
          value: s.hapticFeedback,
          onChanged: (v) => manager.updateSettings(s.copyWith(hapticFeedback: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Keep Screen Awake'),
          value: s.keepScreenOn,
          onChanged: (v) => manager.updateSettings(s.copyWith(keepScreenOn: v)),
        ),
      ],
    );
  }
}
