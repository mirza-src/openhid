import 'package:material_ui/material_ui.dart';
import '../../protocol/hid_codes.dart';
import '../../transport/transport_manager.dart';

class _PointerSample {
  final Offset start;
  Offset last;
  final DateTime downTime;
  double totalTravel = 0;

  _PointerSample(this.start, this.downTime) : last = start;
}

class TrackpadWidget extends StatefulWidget {
  final TransportManager manager;

  const TrackpadWidget({super.key, required this.manager});

  @override
  State<TrackpadWidget> createState() => _TrackpadWidgetState();
}

class _TrackpadWidgetState extends State<TrackpadWidget> {
  final Map<int, _PointerSample> _pointers = {};
  int _maxConcurrentPointers = 0;
  DateTime? _lastTapUp;
  bool _doubleTapDragging = false;

  void _onPadPointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = _PointerSample(e.localPosition, DateTime.now());
    if (_pointers.length > _maxConcurrentPointers) {
      _maxConcurrentPointers = _pointers.length;
    }

    // Double-tap-and-hold initiates drag
    if (_pointers.length == 1 &&
        widget.manager.settings.tapToClick &&
        _lastTapUp != null &&
        DateTime.now().difference(_lastTapUp!).inMilliseconds < 280) {
      _doubleTapDragging = true;
      widget.manager.setMouseButton(HidCodes.mouseLeft, true);
    }
  }

  void _onPadPointerMove(PointerMoveEvent e) {
    final sample = _pointers[e.pointer];
    if (sample == null) return;

    final delta = e.localPosition - sample.last;
    sample.last = e.localPosition;
    sample.totalTravel += delta.distance;

    if (_pointers.length == 1) {
      widget.manager.moveMouse(delta.dx, delta.dy);
    } else if (_pointers.length == 2) {
      // Average movement across two fingers by emitting half from each pointer move
      widget.manager.scrollMouse(delta.dx * 0.5, delta.dy * 0.5);
    }
  }

  void _onPadPointerUp(PointerEvent e) {
    final sample = _pointers.remove(e.pointer);

    if (_doubleTapDragging && _pointers.isEmpty) {
      _doubleTapDragging = false;
      widget.manager.setMouseButton(HidCodes.mouseLeft, false);
      _maxConcurrentPointers = 0;
      return;
    }

    if (sample != null && _pointers.isEmpty) {
      final elapsed = DateTime.now().difference(sample.downTime).inMilliseconds;
      final isTap = elapsed < 220 && sample.totalTravel < 12.0;

      if (isTap && widget.manager.settings.tapToClick) {
        if (_maxConcurrentPointers == 1) {
          _lastTapUp = DateTime.now();
          widget.manager.clickMouse(HidCodes.mouseLeft);
        } else if (_maxConcurrentPointers == 2) {
          widget.manager.clickMouse(HidCodes.mouseRight);
        } else if (_maxConcurrentPointers >= 3) {
          widget.manager.clickMouse(HidCodes.mouseMiddle);
        }
      }
      _maxConcurrentPointers = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final buttons = widget.manager.mouseButtons;
    final dragLocked = widget.manager.leftDragLocked;

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _onPadPointerDown,
                  onPointerMove: _onPadPointerMove,
                  onPointerUp: _onPadPointerUp,
                  onPointerCancel: _onPadPointerUp,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(8, 8, 4, 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141A26),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: dragLocked
                            ? const Color(0xFF38BDF8)
                            : Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.touch_app_outlined,
                                size: 32,
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '1-finger move/tap • 2-finger scroll/right-click • 3-finger middle',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (dragLocked)
                          const Positioned(
                            top: 8,
                            left: 12,
                            child: Chip(
                              label: Text('DRAG LOCKED', style: TextStyle(fontSize: 10)),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              // Dedicated right-edge 1-finger scroll strip
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerMove: (e) => widget.manager.scrollMouse(0, e.delta.dy),
                child: Container(
                  width: 34,
                  margin: const EdgeInsets.fromLTRB(0, 8, 8, 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF182030),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Icon(Icons.keyboard_arrow_up, size: 16, color: Colors.white38),
                      ),
                      RotatedBox(
                        quarterTurns: 3,
                        child: Text(
                          'SCROLL',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.5,
                            color: Colors.white24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.white38),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Physical mouse buttons bar
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                _MouseSideButton(
                  icon: Icons.arrow_back,
                  onTap: () => widget.manager.clickMouse(HidCodes.mouseBack),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 3,
                  child: _MouseHoldButton(
                    label: 'Left',
                    active: (buttons & HidCodes.mouseLeft) != 0,
                    onDown: () => widget.manager.setMouseButton(HidCodes.mouseLeft, true),
                    onUp: () => widget.manager.setMouseButton(HidCodes.mouseLeft, false),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => widget.manager.toggleLeftDragLock(),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dragLocked ? const Color(0xFF0284C7) : const Color(0xFF1E2534),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: dragLocked ? const Color(0xFF7DD3FC) : Colors.white12,
                      ),
                    ),
                    child: Icon(
                      dragLocked ? Icons.lock : Icons.drag_indicator,
                      size: 16,
                      color: dragLocked ? Colors.white : Colors.white70,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 2,
                  child: _MouseHoldButton(
                    label: 'Middle',
                    active: (buttons & HidCodes.mouseMiddle) != 0,
                    onDown: () => widget.manager.setMouseButton(HidCodes.mouseMiddle, true),
                    onUp: () => widget.manager.setMouseButton(HidCodes.mouseMiddle, false),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 3,
                  child: _MouseHoldButton(
                    label: 'Right',
                    active: (buttons & HidCodes.mouseRight) != 0,
                    onDown: () => widget.manager.setMouseButton(HidCodes.mouseRight, true),
                    onUp: () => widget.manager.setMouseButton(HidCodes.mouseRight, false),
                  ),
                ),
                const SizedBox(width: 4),
                _MouseSideButton(
                  icon: Icons.arrow_forward,
                  onTap: () => widget.manager.clickMouse(HidCodes.mouseForward),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MouseHoldButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onDown;
  final VoidCallback onUp;

  const _MouseHoldButton({
    required this.label,
    required this.active,
    required this.onDown,
    required this.onUp,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => onDown(),
      onPointerUp: (_) => onUp(),
      onPointerCancel: (_) => onUp(),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2563EB) : const Color(0xFF1F2737),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? const Color(0xFF93C5FD) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _MouseSideButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MouseSideButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF1B2230),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, size: 16, color: Colors.white70),
      ),
    );
  }
}
