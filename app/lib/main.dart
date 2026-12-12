import 'package:material_ui/material_ui.dart';
import 'transport/transport_manager.dart';
import 'ui/screens/devices_screen.dart';
import 'ui/screens/macros_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/workspace_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final manager = TransportManager();
  manager.init();
  runApp(OpenHidApp(manager: manager));
}

class OpenHidApp extends StatelessWidget {
  final TransportManager manager;

  const OpenHidApp({super.key, required this.manager});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OpenHID',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0C1018),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF38BDF8),
          brightness: Brightness.dark,
        ),
      ),
      home: OpenHidHome(manager: manager),
    );
  }
}

class OpenHidHome extends StatefulWidget {
  final TransportManager manager;

  const OpenHidHome({super.key, required this.manager});

  @override
  State<OpenHidHome> createState() => _OpenHidHomeState();
}

class _OpenHidHomeState extends State<OpenHidHome> with WidgetsBindingObserver {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      widget.manager.releaseAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.manager,
      builder: (context, _) {
        final body = switch (_tabIndex) {
          0 => WorkspaceScreen(
              manager: widget.manager,
              onOpenDevices: () => setState(() => _tabIndex = 1),
            ),
          1 => DevicesScreen(manager: widget.manager),
          2 => MacrosScreen(manager: widget.manager),
          _ => SettingsScreen(manager: widget.manager),
        };

        return Scaffold(
          body: SafeArea(child: body),
          bottomNavigationBar: NavigationBar(
            height: 60,
            selectedIndex: _tabIndex,
            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.keyboard_outlined),
                selectedIcon: Icon(Icons.keyboard),
                label: 'Control',
              ),
              NavigationDestination(
                icon: Icon(Icons.devices_outlined),
                selectedIcon: Icon(Icons.devices),
                label: 'Devices',
              ),
              NavigationDestination(
                icon: Icon(Icons.bolt_outlined),
                selectedIcon: Icon(Icons.bolt),
                label: 'Macros',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
