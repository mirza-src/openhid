import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../transport/transport_manager.dart';

class TextSenderWidget extends StatefulWidget {
  final TransportManager manager;

  const TextSenderWidget({super.key, required this.manager});

  @override
  State<TextSenderWidget> createState() => _TextSenderWidgetState();
}

class _TextSenderWidgetState extends State<TextSenderWidget> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send({bool appendEnter = false}) async {
    final text = _controller.text;
    if (text.isEmpty && !appendEnter) return;
    setState(() => _sending = true);
    try {
      await widget.manager.typeText(text, appendEnter: appendEnter);
      _controller.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pasteAndSend() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await widget.manager.typeText(text);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Type or Paste Text as HID Keystrokes',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Use your phone keyboard, voice dictation, or clipboard to type into your computer. Sends standard US-QWERTY HID keystrokes.',
            style: TextStyle(fontSize: 12, color: Colors.white60),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Enter text to type on host computer...',
              filled: true,
              fillColor: const Color(0xFF171D2B),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _sending ? null : () => _send(appendEnter: false),
                icon: const Icon(Icons.send),
                label: const Text('Send Text'),
              ),
              FilledButton.tonalIcon(
                onPressed: _sending ? null : () => _send(appendEnter: true),
                icon: const Icon(Icons.keyboard_return),
                label: const Text('Send + Enter'),
              ),
              OutlinedButton.icon(
                onPressed: _sending ? null : _pasteAndSend,
                icon: const Icon(Icons.content_paste_go),
                label: const Text('Paste & Type'),
              ),
            ],
          ),
          if (_sending) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}
