import 'macro.dart';

enum KeyboardPhysicalLayout { ansi, iso }

class SavedHost {
  final String name;
  final String host;
  final int port;
  final String pin;

  const SavedHost({
    required this.name,
    required this.host,
    required this.port,
    required this.pin,
  });

  String get id => '$host:$port';

  Map<String, dynamic> toJson() => {
        'name': name,
        'host': host,
        'port': port,
        'pin': pin,
      };

  factory SavedHost.fromJson(Map<String, dynamic> json) {
    return SavedHost(
      name: json['name'] as String? ?? 'Host',
      host: json['host'] as String? ?? '',
      port: (json['port'] as num?)?.toInt() ?? 7878,
      pin: json['pin'] as String? ?? '',
    );
  }
}

class AppSettings {
  final KeyboardPhysicalLayout physicalLayout;
  final double pointerSensitivity;
  final bool pointerAcceleration;
  final double scrollSensitivity;
  final bool naturalScroll;
  final bool tapToClick;
  final bool hapticFeedback;
  final bool keepScreenOn;
  final List<HidMacro> macros;
  final List<SavedHost> savedHosts;

  const AppSettings({
    required this.physicalLayout,
    required this.pointerSensitivity,
    required this.pointerAcceleration,
    required this.scrollSensitivity,
    required this.naturalScroll,
    required this.tapToClick,
    required this.hapticFeedback,
    required this.keepScreenOn,
    required this.macros,
    required this.savedHosts,
  });

  factory AppSettings.defaults() => AppSettings(
        physicalLayout: KeyboardPhysicalLayout.ansi,
        pointerSensitivity: 1.25,
        pointerAcceleration: true,
        scrollSensitivity: 1.0,
        naturalScroll: true,
        tapToClick: true,
        hapticFeedback: true,
        keepScreenOn: true,
        macros: HidMacro.defaultMacros(),
        savedHosts: const [],
      );

  AppSettings copyWith({
    KeyboardPhysicalLayout? physicalLayout,
    double? pointerSensitivity,
    bool? pointerAcceleration,
    double? scrollSensitivity,
    bool? naturalScroll,
    bool? tapToClick,
    bool? hapticFeedback,
    bool? keepScreenOn,
    List<HidMacro>? macros,
    List<SavedHost>? savedHosts,
  }) {
    return AppSettings(
      physicalLayout: physicalLayout ?? this.physicalLayout,
      pointerSensitivity: pointerSensitivity ?? this.pointerSensitivity,
      pointerAcceleration: pointerAcceleration ?? this.pointerAcceleration,
      scrollSensitivity: scrollSensitivity ?? this.scrollSensitivity,
      naturalScroll: naturalScroll ?? this.naturalScroll,
      tapToClick: tapToClick ?? this.tapToClick,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      macros: macros ?? this.macros,
      savedHosts: savedHosts ?? this.savedHosts,
    );
  }
}
