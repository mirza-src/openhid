import 'package:material_ui/material_ui.dart';
import '../../protocol/hid_codes.dart';
import '../../transport/transport_manager.dart';

class ModifierBarWidget extends StatelessWidget {
  final TransportManager manager;
  final bool compact;

  const ModifierBarWidget({
    super.key,
    required this.manager,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final pinnedMacros = manager.settings.macros.where((m) => m.pinned).toList();

    return Container(
      height: compact ? 38 : 42,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF131823),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _TapKeyChip(
            label: 'Esc',
            onTap: () => manager.tapKey(HidCodes.escape),
          ),
          _TapKeyChip(
            label: 'Tab',
            onTap: () => manager.tapKey(HidCodes.tab),
          ),
          _ModChip(
            label: 'Ctrl',
            modBit: HidCodes.modLCtrl,
            manager: manager,
          ),
          _ModChip(
            label: 'Shift',
            modBit: HidCodes.modLShift,
            manager: manager,
          ),
          _ModChip(
            label: 'Alt',
            modBit: HidCodes.modLAlt,
            manager: manager,
          ),
          _ModChip(
            label: 'Super',
            modBit: HidCodes.modLGui,
            manager: manager,
          ),
          _ModChip(
            label: 'AltGr',
            modBit: HidCodes.modRAlt,
            manager: manager,
          ),
          _TapKeyChip(
            label: 'Del',
            onTap: () => manager.tapKey(HidCodes.delete),
          ),
          if (pinnedMacros.isNotEmpty)
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              color: Colors.white12,
            ),
          for (final macro in pinnedMacros)
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: ActionChip(
                label: Text(
                  macro.name,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
                visualDensity: VisualDensity.compact,
                backgroundColor: const Color(0xFF1E293B),
                side: BorderSide(color: Colors.blueAccent.withValues(alpha: 0.35)),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                onPressed: () => manager.runMacro(macro),
              ),
            ),
        ],
      ),
    );
  }
}

class _TapKeyChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _TapKeyChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: Material(
        color: const Color(0xFF202837),
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          borderRadius: BorderRadius.circular(7),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModChip extends StatelessWidget {
  final String label;
  final int modBit;
  final TransportManager manager;

  const _ModChip({
    required this.label,
    required this.modBit,
    required this.manager,
  });

  @override
  Widget build(BuildContext context) {
    final mode = manager.modifierMode(modBit);
    final (bg, border, textColor) = switch (mode) {
      ModifierMode.off => (
          const Color(0xFF202837),
          Colors.white12,
          Colors.white,
        ),
      ModifierMode.oneShot => (
          const Color(0xFF0E7490).withValues(alpha: 0.45),
          const Color(0xFF38BDF8),
          const Color(0xFFE0F2FE),
        ),
      ModifierMode.locked => (
          const Color(0xFF0284C7),
          const Color(0xFF7DD3FC),
          Colors.white,
        ),
      ModifierMode.held => (
          const Color(0xFF059669),
          const Color(0xFF34D399),
          Colors.white,
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: Listener(
        onPointerDown: (_) => manager.handleModifierPointerDown(modBit),
        onPointerUp: (_) => manager.handleModifierPointerUp(modBit),
        onPointerCancel: (_) => manager.handleModifierPointerUp(modBit),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: border, width: mode == ModifierMode.off ? 1 : 1.4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              if (mode == ModifierMode.locked) ...[
                const SizedBox(width: 3),
                const Icon(Icons.lock, size: 10, color: Colors.white),
              ] else if (mode == ModifierMode.oneShot) ...[
                const SizedBox(width: 4),
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Color(0xFF38BDF8),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
