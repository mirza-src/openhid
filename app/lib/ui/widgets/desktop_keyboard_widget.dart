import 'package:material_ui/material_ui.dart';
import '../../models/app_settings.dart';
import '../../protocol/hid_codes.dart';
import '../../transport/transport_manager.dart';

class _KeySpec {
  final String label;
  final String? shiftLabel;
  final int usage;
  final double flex;
  final bool isModifier;
  final bool showCapsLed;

  const _KeySpec({
    required this.label,
    required this.usage,
    this.shiftLabel,
    this.flex = 1.0,
    this.isModifier = false,
    this.showCapsLed = false,
  });
}

class DesktopKeyboardWidget extends StatefulWidget {
  final TransportManager manager;
  final bool compact;

  const DesktopKeyboardWidget({
    super.key,
    required this.manager,
    this.compact = false,
  });

  @override
  State<DesktopKeyboardWidget> createState() => _DesktopKeyboardWidgetState();
}

class _DesktopKeyboardWidgetState extends State<DesktopKeyboardWidget> {
  bool _showNavRow = false;

  @override
  Widget build(BuildContext context) {
    final isIso =
        widget.manager.settings.physicalLayout == KeyboardPhysicalLayout.iso;
    final keyHeight = widget.compact ? 33.0 : 40.0;
    final utilHeight = widget.compact ? 26.0 : 30.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(3, 4, 3, 4),
      color: const Color(0xFF0E121B),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildUtilityRow(utilHeight),
          const SizedBox(height: 3),
          _buildKeyRow(_numberRow(), keyHeight),
          const SizedBox(height: 3),
          _buildKeyRow(_qwertyRow(), keyHeight),
          const SizedBox(height: 3),
          _buildKeyRow(_homeRow(isIso), keyHeight),
          const SizedBox(height: 3),
          _buildKeyRow(_shiftRow(isIso), keyHeight),
          const SizedBox(height: 3),
          _buildBottomAndArrowsRow(isIso, keyHeight),
        ],
      ),
    );
  }

  Widget _buildUtilityRow(double height) {
    final fKeys = const [
      _KeySpec(label: 'Esc', usage: HidCodes.escape, flex: 1.15),
      _KeySpec(label: 'F1', usage: HidCodes.f1),
      _KeySpec(label: 'F2', usage: HidCodes.f2),
      _KeySpec(label: 'F3', usage: HidCodes.f3),
      _KeySpec(label: 'F4', usage: HidCodes.f4),
      _KeySpec(label: 'F5', usage: HidCodes.f5),
      _KeySpec(label: 'F6', usage: HidCodes.f6),
      _KeySpec(label: 'F7', usage: HidCodes.f7),
      _KeySpec(label: 'F8', usage: HidCodes.f8),
      _KeySpec(label: 'F9', usage: HidCodes.f9),
      _KeySpec(label: 'F10', usage: HidCodes.f10),
      _KeySpec(label: 'F11', usage: HidCodes.f11),
      _KeySpec(label: 'F12', usage: HidCodes.f12),
    ];

    final navKeys = const [
      _KeySpec(label: 'Esc', usage: HidCodes.escape, flex: 1.1),
      _KeySpec(label: 'PrtSc', usage: HidCodes.printScreen),
      _KeySpec(label: 'ScrLk', usage: HidCodes.scrollLock),
      _KeySpec(label: 'Pause', usage: HidCodes.pause),
      _KeySpec(label: 'Ins', usage: HidCodes.insert),
      _KeySpec(label: 'Del', usage: HidCodes.delete),
      _KeySpec(label: 'Home', usage: HidCodes.home),
      _KeySpec(label: 'End', usage: HidCodes.end),
      _KeySpec(label: 'PgUp', usage: HidCodes.pageUp),
      _KeySpec(label: 'PgDn', usage: HidCodes.pageDown),
    ];

    final keys = _showNavRow ? navKeys : fKeys;

    return SizedBox(
      height: height,
      child: Row(
        children: [
          for (final k in keys)
            Expanded(
              flex: (k.flex * 100).round(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: _HidKeyCap(spec: k, manager: widget.manager, small: true),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: InkWell(
              onTap: () => setState(() => _showNavRow = !_showNavRow),
              borderRadius: BorderRadius.circular(5),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF283548),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.lightBlueAccent.withValues(alpha: 0.45)),
                ),
                child: Text(
                  _showNavRow ? 'Fn' : 'Nav',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF7DD3FC),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_KeySpec> _numberRow() => const [
        _KeySpec(label: '`', shiftLabel: '~', usage: HidCodes.grave),
        _KeySpec(label: '1', shiftLabel: '!', usage: HidCodes.key1),
        _KeySpec(label: '2', shiftLabel: '@', usage: HidCodes.key2),
        _KeySpec(label: '3', shiftLabel: '#', usage: HidCodes.key3),
        _KeySpec(label: '4', shiftLabel: r'$', usage: HidCodes.key4),
        _KeySpec(label: '5', shiftLabel: '%', usage: HidCodes.key5),
        _KeySpec(label: '6', shiftLabel: '^', usage: HidCodes.key6),
        _KeySpec(label: '7', shiftLabel: '&', usage: HidCodes.key7),
        _KeySpec(label: '8', shiftLabel: '*', usage: HidCodes.key8),
        _KeySpec(label: '9', shiftLabel: '(', usage: HidCodes.key9),
        _KeySpec(label: '0', shiftLabel: ')', usage: HidCodes.key0),
        _KeySpec(label: '-', shiftLabel: '_', usage: HidCodes.minus),
        _KeySpec(label: '=', shiftLabel: '+', usage: HidCodes.equal),
        _KeySpec(label: 'Bksp', usage: HidCodes.backspace, flex: 1.65),
      ];

  List<_KeySpec> _qwertyRow() => const [
        _KeySpec(label: 'Tab', usage: HidCodes.tab, flex: 1.45),
        _KeySpec(label: 'Q', usage: HidCodes.keyQ),
        _KeySpec(label: 'W', usage: HidCodes.keyW),
        _KeySpec(label: 'E', usage: HidCodes.keyE),
        _KeySpec(label: 'R', usage: HidCodes.keyR),
        _KeySpec(label: 'T', usage: HidCodes.keyT),
        _KeySpec(label: 'Y', usage: HidCodes.keyY),
        _KeySpec(label: 'U', usage: HidCodes.keyU),
        _KeySpec(label: 'I', usage: HidCodes.keyI),
        _KeySpec(label: 'O', usage: HidCodes.keyO),
        _KeySpec(label: 'P', usage: HidCodes.keyP),
        _KeySpec(label: '[', shiftLabel: '{', usage: HidCodes.leftBracket),
        _KeySpec(label: ']', shiftLabel: '}', usage: HidCodes.rightBracket),
        _KeySpec(label: r'\', shiftLabel: '|', usage: HidCodes.backslash, flex: 1.25),
      ];

  List<_KeySpec> _homeRow(bool isIso) => [
        const _KeySpec(
          label: 'Caps',
          usage: HidCodes.capsLock,
          flex: 1.65,
          showCapsLed: true,
        ),
        const _KeySpec(label: 'A', usage: HidCodes.keyA),
        const _KeySpec(label: 'S', usage: HidCodes.keyS),
        const _KeySpec(label: 'D', usage: HidCodes.keyD),
        const _KeySpec(label: 'F', usage: HidCodes.keyF),
        const _KeySpec(label: 'G', usage: HidCodes.keyG),
        const _KeySpec(label: 'H', usage: HidCodes.keyH),
        const _KeySpec(label: 'J', usage: HidCodes.keyJ),
        const _KeySpec(label: 'K', usage: HidCodes.keyK),
        const _KeySpec(label: 'L', usage: HidCodes.keyL),
        const _KeySpec(label: ';', shiftLabel: ':', usage: HidCodes.semicolon),
        const _KeySpec(label: "'", shiftLabel: '"', usage: HidCodes.apostrophe),
        if (isIso)
          const _KeySpec(label: '#', shiftLabel: '~', usage: HidCodes.nonUsHash),
        _KeySpec(label: 'Enter', usage: HidCodes.enter, flex: isIso ? 1.55 : 2.05),
      ];

  List<_KeySpec> _shiftRow(bool isIso) => [
        _KeySpec(
          label: 'Shift',
          usage: HidCodes.modLShift,
          flex: isIso ? 1.35 : 2.2,
          isModifier: true,
        ),
        if (isIso)
          const _KeySpec(label: '<', shiftLabel: '>', usage: HidCodes.nonUsBackslash),
        const _KeySpec(label: 'Z', usage: HidCodes.keyZ),
        const _KeySpec(label: 'X', usage: HidCodes.keyX),
        const _KeySpec(label: 'C', usage: HidCodes.keyC),
        const _KeySpec(label: 'V', usage: HidCodes.keyV),
        const _KeySpec(label: 'B', usage: HidCodes.keyB),
        const _KeySpec(label: 'N', usage: HidCodes.keyN),
        const _KeySpec(label: 'M', usage: HidCodes.keyM),
        const _KeySpec(label: ',', shiftLabel: '<', usage: HidCodes.comma),
        const _KeySpec(label: '.', shiftLabel: '>', usage: HidCodes.period),
        const _KeySpec(label: '/', shiftLabel: '?', usage: HidCodes.slash),
        const _KeySpec(
          label: 'RShift',
          usage: HidCodes.modRShift,
          flex: 2.1,
          isModifier: true,
        ),
      ];

  Widget _buildKeyRow(List<_KeySpec> keys, double height) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          for (final k in keys)
            Expanded(
              flex: (k.flex * 100).round(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: _HidKeyCap(spec: k, manager: widget.manager),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomAndArrowsRow(bool isIso, double height) {
    final bottomKeys = [
      const _KeySpec(label: 'Ctrl', usage: HidCodes.modLCtrl, flex: 1.25, isModifier: true),
      const _KeySpec(label: 'Super', usage: HidCodes.modLGui, flex: 1.15, isModifier: true),
      const _KeySpec(label: 'Alt', usage: HidCodes.modLAlt, flex: 1.15, isModifier: true),
      const _KeySpec(label: 'Space', usage: HidCodes.space, flex: 4.1),
      _KeySpec(
        label: isIso ? 'AltGr' : 'RAlt',
        usage: HidCodes.modRAlt,
        flex: 1.2,
        isModifier: true,
      ),
      const _KeySpec(label: 'Menu', usage: HidCodes.application, flex: 1.05),
      const _KeySpec(label: 'RCtrl', usage: HidCodes.modRCtrl, flex: 1.2, isModifier: true),
    ];

    return SizedBox(
      height: height + 4,
      child: Row(
        children: [
          for (final k in bottomKeys)
            Expanded(
              flex: (k.flex * 100).round(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: _HidKeyCap(spec: k, manager: widget.manager),
              ),
            ),
          const SizedBox(width: 3),
          // Inverted-T Arrow cluster
          Expanded(
            flex: 310,
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, right: 1.5),
                    child: _HidKeyCap(
                      spec: const _KeySpec(label: '←', usage: HidCodes.arrowLeft),
                      manager: widget.manager,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 1.5),
                          child: _HidKeyCap(
                            spec: const _KeySpec(label: '↑', usage: HidCodes.arrowUp),
                            manager: widget.manager,
                            small: true,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1.5),
                          child: _HidKeyCap(
                            spec: const _KeySpec(label: '↓', usage: HidCodes.arrowDown),
                            manager: widget.manager,
                            small: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, left: 1.5),
                    child: _HidKeyCap(
                      spec: const _KeySpec(label: '→', usage: HidCodes.arrowRight),
                      manager: widget.manager,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HidKeyCap extends StatelessWidget {
  final _KeySpec spec;
  final TransportManager manager;
  final bool small;

  const _HidKeyCap({
    required this.spec,
    required this.manager,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    if (spec.isModifier) {
      final mode = manager.modifierMode(spec.usage);
      final (bg, border, fg) = switch (mode) {
        ModifierMode.off => (const Color(0xFF1F2736), Colors.white12, Colors.white),
        ModifierMode.oneShot => (
            const Color(0xFF0E7490).withValues(alpha: 0.5),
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

      return Listener(
        onPointerDown: (_) => manager.handleModifierPointerDown(spec.usage),
        onPointerUp: (_) => manager.handleModifierPointerUp(spec.usage),
        onPointerCancel: (_) => manager.handleModifierPointerUp(spec.usage),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: border, width: mode == ModifierMode.off ? 1 : 1.4),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                mode == ModifierMode.locked ? '${spec.label}•' : spec.label,
                style: TextStyle(
                  fontSize: small ? 10 : 11,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final isDown = manager.isKeyPressed(spec.usage);
    final capsOn = spec.showCapsLed && manager.ledState.capsLock;
    final bg = isDown
        ? const Color(0xFF3B82F6)
        : (spec.label.length > 1 ? const Color(0xFF1E2533) : const Color(0xFF263042));

    return Listener(
      onPointerDown: (_) => manager.keyDown(spec.usage),
      onPointerUp: (_) => manager.keyUp(spec.usage),
      onPointerCancel: (_) => manager.keyUp(spec.usage),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: capsOn
                ? const Color(0xFF22C55E)
                : (isDown ? const Color(0xFF93C5FD) : Colors.white12),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (spec.shiftLabel != null)
              Positioned(
                top: 2,
                right: 3,
                child: Text(
                  spec.shiftLabel!,
                  style: const TextStyle(fontSize: 8, color: Colors.white54),
                ),
              ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text(
                  spec.label,
                  style: TextStyle(
                    fontSize: small ? 10 : (spec.label.length > 2 ? 10.5 : 13),
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            if (spec.showCapsLed)
              Positioned(
                top: 3,
                left: 4,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: capsOn ? const Color(0xFF22C55E) : Colors.white24,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
