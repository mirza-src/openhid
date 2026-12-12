import 'package:material_ui/material_ui.dart';
import '../../transport/transport_manager.dart';
import '../widgets/desktop_keyboard_widget.dart';
import '../widgets/modifier_bar_widget.dart';
import '../widgets/numpad_media_widget.dart';
import '../widgets/status_banner_widget.dart';
import '../widgets/text_sender_widget.dart';
import '../widgets/trackpad_widget.dart';

enum WorkspaceMode { split, trackpad, keyboard, numMedia, typeText }

class WorkspaceScreen extends StatefulWidget {
  final TransportManager manager;
  final VoidCallback onOpenDevices;

  const WorkspaceScreen({
    super.key,
    required this.manager,
    required this.onOpenDevices,
  });

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  WorkspaceMode _mode = WorkspaceMode.split;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        StatusBannerWidget(
          manager: widget.manager,
          onOpenDevices: widget.onOpenDevices,
        ),
        _buildModeTabs(),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildModeTabs() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      color: const Color(0xFF10141E),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<WorkspaceMode>(
          showSelectedIcon: false,
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: WidgetStateProperty.all(
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          segments: const [
            ButtonSegment(value: WorkspaceMode.split, label: Text('Split')),
            ButtonSegment(value: WorkspaceMode.trackpad, label: Text('Trackpad')),
            ButtonSegment(value: WorkspaceMode.keyboard, label: Text('Keyboard')),
            ButtonSegment(value: WorkspaceMode.numMedia, label: Text('Num/Media')),
            ButtonSegment(value: WorkspaceMode.typeText, label: Text('Type')),
          ],
          selected: {_mode},
          onSelectionChanged: (sel) => setState(() => _mode = sel.first),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_mode) {
      case WorkspaceMode.split:
        return Column(
          children: [
            Expanded(child: TrackpadWidget(manager: widget.manager)),
            ModifierBarWidget(manager: widget.manager, compact: true),
            DesktopKeyboardWidget(manager: widget.manager, compact: true),
          ],
        );
      case WorkspaceMode.trackpad:
        return Column(
          children: [
            Expanded(child: TrackpadWidget(manager: widget.manager)),
            ModifierBarWidget(manager: widget.manager),
          ],
        );
      case WorkspaceMode.keyboard:
        return Column(
          children: [
            ModifierBarWidget(manager: widget.manager),
            const Spacer(),
            DesktopKeyboardWidget(manager: widget.manager),
          ],
        );
      case WorkspaceMode.numMedia:
        return NumpadMediaWidget(manager: widget.manager);
      case WorkspaceMode.typeText:
        return TextSenderWidget(manager: widget.manager);
    }
  }
}
