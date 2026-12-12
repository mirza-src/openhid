import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/macro.dart';

class SettingsRepository {
  static const _kLayout = 'physical_layout';
  static const _kPointerSens = 'pointer_sensitivity';
  static const _kPointerAccel = 'pointer_acceleration';
  static const _kScrollSens = 'scroll_sensitivity';
  static const _kNaturalScroll = 'natural_scroll';
  static const _kTapToClick = 'tap_to_click';
  static const _kHaptics = 'haptic_feedback';
  static const _kKeepScreenOn = 'keep_screen_on';
  static const _kMacros = 'macros_json';
  static const _kSavedHosts = 'saved_hosts_json';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final defaults = AppSettings.defaults();

    final layoutStr = prefs.getString(_kLayout);
    final layout = layoutStr == 'iso'
        ? KeyboardPhysicalLayout.iso
        : KeyboardPhysicalLayout.ansi;

    List<HidMacro> macros = defaults.macros;
    final macrosRaw = prefs.getString(_kMacros);
    if (macrosRaw != null) {
      try {
        final decoded = jsonDecode(macrosRaw) as List<dynamic>;
        macros = decoded
            .map((e) => HidMacro.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        macros = defaults.macros;
      }
    }

    List<SavedHost> hosts = const [];
    final hostsRaw = prefs.getString(_kSavedHosts);
    if (hostsRaw != null) {
      try {
        final decoded = jsonDecode(hostsRaw) as List<dynamic>;
        hosts = decoded
            .map((e) => SavedHost.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        hosts = const [];
      }
    }

    return AppSettings(
      physicalLayout: layout,
      pointerSensitivity: prefs.getDouble(_kPointerSens) ?? defaults.pointerSensitivity,
      pointerAcceleration: prefs.getBool(_kPointerAccel) ?? defaults.pointerAcceleration,
      scrollSensitivity: prefs.getDouble(_kScrollSens) ?? defaults.scrollSensitivity,
      naturalScroll: prefs.getBool(_kNaturalScroll) ?? defaults.naturalScroll,
      tapToClick: prefs.getBool(_kTapToClick) ?? defaults.tapToClick,
      hapticFeedback: prefs.getBool(_kHaptics) ?? defaults.hapticFeedback,
      keepScreenOn: prefs.getBool(_kKeepScreenOn) ?? defaults.keepScreenOn,
      macros: macros,
      savedHosts: hosts,
    );
  }

  Future<void> save(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLayout,
      s.physicalLayout == KeyboardPhysicalLayout.iso ? 'iso' : 'ansi',
    );
    await prefs.setDouble(_kPointerSens, s.pointerSensitivity);
    await prefs.setBool(_kPointerAccel, s.pointerAcceleration);
    await prefs.setDouble(_kScrollSens, s.scrollSensitivity);
    await prefs.setBool(_kNaturalScroll, s.naturalScroll);
    await prefs.setBool(_kTapToClick, s.tapToClick);
    await prefs.setBool(_kHaptics, s.hapticFeedback);
    await prefs.setBool(_kKeepScreenOn, s.keepScreenOn);
    await prefs.setString(
      _kMacros,
      jsonEncode(s.macros.map((m) => m.toJson()).toList()),
    );
    await prefs.setString(
      _kSavedHosts,
      jsonEncode(s.savedHosts.map((h) => h.toJson()).toList()),
    );
  }
}
