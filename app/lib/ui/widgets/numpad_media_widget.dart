import 'package:material_ui/material_ui.dart';
import '../../protocol/hid_codes.dart';
import '../../transport/transport_manager.dart';

class NumpadMediaWidget extends StatelessWidget {
  final TransportManager manager;

  const NumpadMediaWidget({super.key, required this.manager});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Media & System Controls',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.7,
            children: [
              _MediaButton(
                icon: Icons.skip_previous,
                label: 'Prev',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaPrevTrack),
              ),
              _MediaButton(
                icon: Icons.play_arrow,
                label: 'Play/Pause',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaPlayPause),
              ),
              _MediaButton(
                icon: Icons.skip_next,
                label: 'Next',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaNextTrack),
              ),
              _MediaButton(
                icon: Icons.stop,
                label: 'Stop',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaStop),
              ),
              _MediaButton(
                icon: Icons.volume_down,
                label: 'Vol -',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaVolDown),
              ),
              _MediaButton(
                icon: Icons.volume_off,
                label: 'Mute',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaMute),
              ),
              _MediaButton(
                icon: Icons.volume_up,
                label: 'Vol +',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaVolUp),
              ),
              _MediaButton(
                icon: Icons.brightness_6,
                label: 'Bright +',
                onTap: () => manager.sendConsumerKey(HidCodes.mediaBrightUp),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                'Desktop Numpad',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white70),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: manager.ledState.numLock
                      ? const Color(0xFF22C55E).withValues(alpha: 0.2)
                      : Colors.white10,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  manager.ledState.numLock ? 'NumLock ON' : 'NumLock OFF',
                  style: TextStyle(
                    fontSize: 11,
                    color: manager.ledState.numLock ? const Color(0xFF4ADE80) : Colors.white54,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _numRow([
            ('Num', HidCodes.numLock),
            ('/', HidCodes.kpDivide),
            ('*', HidCodes.kpMultiply),
            ('-', HidCodes.kpMinus),
          ]),
          const SizedBox(height: 6),
          _numRow([
            ('7', HidCodes.kp7),
            ('8', HidCodes.kp8),
            ('9', HidCodes.kp9),
            ('+', HidCodes.kpPlus),
          ]),
          const SizedBox(height: 6),
          _numRow([
            ('4', HidCodes.kp4),
            ('5', HidCodes.kp5),
            ('6', HidCodes.kp6),
            ('Bksp', HidCodes.backspace),
          ]),
          const SizedBox(height: 6),
          _numRow([
            ('1', HidCodes.kp1),
            ('2', HidCodes.kp2),
            ('3', HidCodes.kp3),
            ('Ent', HidCodes.kpEnter),
          ]),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _NumKey(label: '0', usage: HidCodes.kp0, manager: manager),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _NumKey(label: '.', usage: HidCodes.kpDot, manager: manager),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _NumKey(label: 'Br-', usage: HidCodes.mediaBrightDown, manager: manager, isConsumer: true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numRow(List<(String, int)> items) {
    return Row(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _NumKey(
              label: items[i].$1,
              usage: items[i].$2,
              manager: manager,
            ),
          ),
        ],
      ],
    );
  }
}

class _MediaButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MediaButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1D2433),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

class _NumKey extends StatelessWidget {
  final String label;
  final int usage;
  final TransportManager manager;
  final bool isConsumer;

  const _NumKey({
    required this.label,
    required this.usage,
    required this.manager,
    this.isConsumer = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isConsumer) {
      return SizedBox(
        height: 48,
        child: InkWell(
          onTap: () => manager.sendConsumerKey(usage),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF1F2737),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ),
      );
    }

    return SizedBox(
      height: 48,
      child: Listener(
        onPointerDown: (_) => manager.keyDown(usage),
        onPointerUp: (_) => manager.keyUp(usage),
        onPointerCancel: (_) => manager.keyUp(usage),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: manager.isKeyPressed(usage)
                ? const Color(0xFF3B82F6)
                : const Color(0xFF232C3D),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}
