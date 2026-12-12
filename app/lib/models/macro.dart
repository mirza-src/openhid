import '../protocol/hid_codes.dart';

class HidMacro {
  final String id;
  final String name;
  final int modifiers;
  final int keyCode;
  final bool pinned;

  const HidMacro({
    required this.id,
    required this.name,
    required this.modifiers,
    required this.keyCode,
    this.pinned = true,
  });

  HidMacro copyWith({
    String? id,
    String? name,
    int? modifiers,
    int? keyCode,
    bool? pinned,
  }) {
    return HidMacro(
      id: id ?? this.id,
      name: name ?? this.name,
      modifiers: modifiers ?? this.modifiers,
      keyCode: keyCode ?? this.keyCode,
      pinned: pinned ?? this.pinned,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'modifiers': modifiers,
        'keyCode': keyCode,
        'pinned': pinned,
      };

  factory HidMacro.fromJson(Map<String, dynamic> json) {
    return HidMacro(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Macro',
      modifiers: (json['modifiers'] as num?)?.toInt() ?? 0,
      keyCode: (json['keyCode'] as num?)?.toInt() ?? 0,
      pinned: json['pinned'] as bool? ?? true,
    );
  }

  String describeShortcut() {
    final parts = <String>[];
    if ((modifiers & HidCodes.modLCtrl) != 0) parts.add('Ctrl');
    if ((modifiers & HidCodes.modRCtrl) != 0) parts.add('RCtrl');
    if ((modifiers & HidCodes.modLShift) != 0) parts.add('Shift');
    if ((modifiers & HidCodes.modRShift) != 0) parts.add('RShift');
    if ((modifiers & HidCodes.modLAlt) != 0) parts.add('Alt');
    if ((modifiers & HidCodes.modRAlt) != 0) parts.add('AltGr');
    if ((modifiers & HidCodes.modLGui) != 0) parts.add('Super');
    if ((modifiers & HidCodes.modRGui) != 0) parts.add('RSuper');
    if (keyCode != 0) {
      parts.add(HidCodes.namedKeys[keyCode] ?? '0x${keyCode.toRadixString(16)}');
    }
    return parts.join('+');
  }

  static List<HidMacro> defaultMacros() => const [
        HidMacro(id: 'copy', name: 'Copy', modifiers: HidCodes.modLCtrl, keyCode: HidCodes.keyC, pinned: true),
        HidMacro(id: 'paste', name: 'Paste', modifiers: HidCodes.modLCtrl, keyCode: HidCodes.keyV, pinned: true),
        HidMacro(id: 'cut', name: 'Cut', modifiers: HidCodes.modLCtrl, keyCode: HidCodes.keyX, pinned: false),
        HidMacro(id: 'undo', name: 'Undo', modifiers: HidCodes.modLCtrl, keyCode: HidCodes.keyZ, pinned: true),
        HidMacro(
          id: 'redo',
          name: 'Redo',
          modifiers: HidCodes.modLCtrl | HidCodes.modLShift,
          keyCode: HidCodes.keyZ,
          pinned: false,
        ),
        HidMacro(id: 'select_all', name: 'Sel All', modifiers: HidCodes.modLCtrl, keyCode: HidCodes.keyA, pinned: false),
        HidMacro(id: 'find', name: 'Find', modifiers: HidCodes.modLCtrl, keyCode: HidCodes.keyF, pinned: false),
        HidMacro(id: 'alt_tab', name: 'Alt+Tab', modifiers: HidCodes.modLAlt, keyCode: HidCodes.tab, pinned: true),
        HidMacro(id: 'alt_f4', name: 'Alt+F4', modifiers: HidCodes.modLAlt, keyCode: HidCodes.f4, pinned: false),
        HidMacro(
          id: 'ctrl_alt_del',
          name: 'Ctrl+Alt+Del',
          modifiers: HidCodes.modLCtrl | HidCodes.modLAlt,
          keyCode: HidCodes.delete,
          pinned: false,
        ),
        HidMacro(id: 'lock_win', name: 'Win+L', modifiers: HidCodes.modLGui, keyCode: HidCodes.keyL, pinned: true),
        HidMacro(
          id: 'task_mgr',
          name: 'Task Mgr',
          modifiers: HidCodes.modLCtrl | HidCodes.modLShift,
          keyCode: HidCodes.escape,
          pinned: false,
        ),
        HidMacro(
          id: 'terminal',
          name: 'Terminal',
          modifiers: HidCodes.modLCtrl | HidCodes.modLAlt,
          keyCode: HidCodes.keyT,
          pinned: true,
        ),
        HidMacro(id: 'super', name: 'Super', modifiers: HidCodes.modLGui, keyCode: 0, pinned: false),
      ];
}
