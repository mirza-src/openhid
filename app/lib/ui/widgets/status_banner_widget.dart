import 'package:material_ui/material_ui.dart';
import '../../transport/hid_transport.dart';
import '../../transport/transport_manager.dart';

class StatusBannerWidget extends StatelessWidget {
  final TransportManager manager;
  final VoidCallback onOpenDevices;

  const StatusBannerWidget({
    super.key,
    required this.manager,
    required this.onOpenDevices,
  });

  @override
  Widget build(BuildContext context) {
    final status = manager.status;
    final led = manager.ledState;

    final (color, label) = switch (status.state) {
      HidConnectionState.connected => (
          const Color(0xFF22C55E),
          status.targetName ?? 'Connected',
        ),
      HidConnectionState.connecting => (
          const Color(0xFFF59E0B),
          'Connecting...',
        ),
      HidConnectionState.scanning => (
          const Color(0xFF38BDF8),
          'Scanning...',
        ),
      HidConnectionState.disconnected => (
          const Color(0xFFEF4444),
          'Disconnected',
        ),
    };

    final transportBadge = switch (manager.activeType) {
      TransportType.androidBtHid => 'BT HID',
      TransportType.esp32Ble => 'ESP32',
      TransportType.hostReceiver => 'Wi-Fi',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF161B26),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onOpenDevices,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      transportBadge,
                      style: const TextStyle(fontSize: 10, color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          _LedPill(label: 'NUM', active: led.numLock),
          const SizedBox(width: 4),
          _LedPill(label: 'CAPS', active: led.capsLock),
          const SizedBox(width: 4),
          _LedPill(label: 'SCR', active: led.scrollLock),
          const SizedBox(width: 6),
          Tooltip(
            message: 'Release all stuck keys & buttons',
            child: InkWell(
              onTap: () => manager.releaseAll(),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                ),
                child: const Icon(
                  Icons.pan_tool_alt_outlined,
                  size: 16,
                  color: Colors.redAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LedPill extends StatelessWidget {
  final String label;
  final bool active;

  const _LedPill({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFF22C55E).withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: active ? const Color(0xFF22C55E) : Colors.white12,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: active ? const Color(0xFF4ADE80) : Colors.white38,
        ),
      ),
    );
  }
}
