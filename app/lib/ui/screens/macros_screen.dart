import 'package:material_ui/material_ui.dart';
import '../../models/macro.dart';
import '../../protocol/hid_codes.dart';
import '../../transport/transport_manager.dart';

class MacrosScreen extends StatelessWidget {
  final TransportManager manager;

  const MacrosScreen({super.key, required this.manager});

  @override
  Widget build(BuildContext context) {
    final macros = manager.settings.macros;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, null),
        icon: const Icon(Icons.add),
        label: const Text('New Macro'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
        itemCount: macros.length,
        itemBuilder: (context, index) {
          final m = macros[index];
          return Card(
            color: const Color(0xFF171D2B),
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                m.describeShortcut(),
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
              leading: IconButton(
                tooltip: m.pinned ? 'Unpin from bar' : 'Pin to quick bar',
                icon: Icon(
                  m.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: m.pinned ? const Color(0xFF38BDF8) : Colors.white38,
                ),
                onPressed: () => manager.addOrUpdateMacro(m.copyWith(pinned: !m.pinned)),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.tonal(
                    onPressed: () => manager.runMacro(m),
                    child: const Text('Run'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    onPressed: () => _openEditor(context, m),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 19),
                    onPressed: () => manager.deleteMacro(m.id),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, HidMacro? existing) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    int mods = existing?.modifiers ?? HidCodes.modLCtrl;
    int keyCode = existing?.keyCode ?? HidCodes.keyC;
    bool pinned = existing?.pinned ?? true;

    final keyEntries = HidCodes.namedKeys.entries.toList();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Create Macro' : 'Edit Macro'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Macro Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Modifiers', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in const [
                      ('LCtrl', HidCodes.modLCtrl),
                      ('LShift', HidCodes.modLShift),
                      ('LAlt', HidCodes.modLAlt),
                      ('Super', HidCodes.modLGui),
                      ('AltGr', HidCodes.modRAlt),
                      ('RCtrl', HidCodes.modRCtrl),
                    ])
                      FilterChip(
                        label: Text(entry.$1, style: const TextStyle(fontSize: 11)),
                        selected: (mods & entry.$2) != 0,
                        onSelected: (v) => setState(() {
                          if (v) {
                            mods |= entry.$2;
                          } else {
                            mods &= ~entry.$2;
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: HidCodes.namedKeys.containsKey(keyCode) ? keyCode : 0,
                  decoration: const InputDecoration(
                    labelText: 'Primary Key',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final e in keyEntries)
                      DropdownMenuItem<int>(
                        value: e.key,
                        child: Text(e.value),
                      ),
                  ],
                  onChanged: (v) => setState(() => keyCode = v ?? 0),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pin to Quick Bar'),
                  value: pinned,
                  onChanged: (v) => setState(() => pinned = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = nameCtrl.text.trim().isEmpty ? 'Macro' : nameCtrl.text.trim();
                final id = existing?.id ?? 'm_${DateTime.now().millisecondsSinceEpoch}';
                manager.addOrUpdateMacro(HidMacro(
                  id: id,
                  name: title,
                  modifiers: mods,
                  keyCode: keyCode,
                  pinned: pinned,
                ));
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
  }
}
