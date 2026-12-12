import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../../models/app_settings.dart';
import '../../transport/hid_transport.dart';
import '../../transport/transport_manager.dart';

class DevicesScreen extends StatefulWidget {
  final TransportManager manager;

  const DevicesScreen({super.key, required this.manager});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  // Android BT HID state
  bool _btSupported = false;
  bool _hasPerms = false;
  bool _btEnabled = false;
  List<RemoteTarget> _bondedDevices = const [];

  // ESP32 BLE state
  bool _scanningBle = false;
  List<RemoteTarget> _bleTargets = const [];

  // Host receiver state
  bool _discoveringHosts = false;
  List<RemoteTarget> _mdnsHosts = const [];
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '7878');
  final _pinCtrl = TextEditingController();
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _refreshAndroidState();
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshAndroidState() async {
    if (!Platform.isAndroid) return;
    final bt = widget.manager.androidBtHid;
    await bt.syncStatus();
    final sup = await bt.isSupported();
    final perms = await bt.checkPermissions();
    final enabled = await bt.isBluetoothEnabled();
    final bonded = perms ? await bt.getBondedDevices() : <RemoteTarget>[];
    if (!mounted) return;
    setState(() {
      _btSupported = sup;
      _hasPerms = perms;
      _btEnabled = enabled;
      _bondedDevices = bonded;
    });
  }

  Future<void> _setupAndroidHid() async {
    final bt = widget.manager.androidBtHid;
    final granted = await bt.requestPermissions();
    if (!granted) {
      setState(() => _statusMessage = 'Bluetooth permissions are required.');
      return;
    }
    final enabled = await bt.requestEnableBluetooth();
    if (!enabled) {
      setState(() => _statusMessage = 'Bluetooth must be enabled.');
      return;
    }
    final reg = await bt.registerApp();
    await _refreshAndroidState();
    setState(() {
      _statusMessage = reg
          ? 'HID profile registered. Pair with your computer or tap a bonded device.'
          : 'Failed to register Android HID profile.';
    });
  }

  Future<void> _scanBle() async {
    setState(() {
      _scanningBle = true;
      _statusMessage = null;
    });
    try {
      final found = await widget.manager.esp32Ble.scan();
      if (!mounted) return;
      setState(() => _bleTargets = found);
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'BLE scan error: $e');
    } finally {
      if (mounted) setState(() => _scanningBle = false);
    }
  }

  Future<void> _discoverMdns() async {
    setState(() {
      _discoveringHosts = true;
      _statusMessage = null;
    });
    try {
      final found = await widget.manager.hostReceiver.discoverHosts();
      if (!mounted) return;
      setState(() => _mdnsHosts = found);
    } finally {
      if (mounted) setState(() => _discoveringHosts = false);
    }
  }

  Future<void> _connectHost(String host, int port, String pin) async {
    if (host.trim().isEmpty || pin.trim().isEmpty) {
      setState(() => _statusMessage = 'Enter host IP and 6-digit PIN.');
      return;
    }
    setState(() => _statusMessage = 'Connecting to $host:$port...');
    try {
      final label = await widget.manager.hostReceiver.connect(
        host: host.trim(),
        port: port,
        pin: pin.trim(),
      );
      await widget.manager.saveHost(SavedHost(
        name: label,
        host: host.trim(),
        port: port,
        pin: pin.trim(),
      ));
      if (mounted) setState(() => _statusMessage = 'Connected to $label');
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Connection failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeType = widget.manager.activeType;
    final bannerMessage = _statusMessage ?? widget.manager.status.error;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'Connection Transport',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SegmentedButton<TransportType>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: TransportType.androidBtHid,
              label: Text('Android BT'),
            ),
            ButtonSegment(
              value: TransportType.esp32Ble,
              label: Text('ESP32 Bridge'),
            ),
            ButtonSegment(
              value: TransportType.hostReceiver,
              label: Text('Host Wi-Fi'),
            ),
          ],
          selected: {activeType},
          onSelectionChanged: (sel) async {
            await widget.manager.selectTransport(sel.first);
            if (sel.first == TransportType.androidBtHid) {
              await _refreshAndroidState();
            }
          },
        ),
        if (bannerMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: (widget.manager.status.error != null && _statusMessage == null
                        ? Colors.redAccent
                        : Colors.lightBlueAccent)
                    .withValues(alpha: 0.45),
              ),
            ),
            child: Text(bannerMessage, style: const TextStyle(fontSize: 12)),
          ),
        ],
        const SizedBox(height: 14),
        if (activeType == TransportType.androidBtHid) _buildAndroidBtSection(),
        if (activeType == TransportType.esp32Ble) _buildEsp32Section(),
        if (activeType == TransportType.hostReceiver) _buildHostReceiverSection(),
      ],
    );
  }

  Widget _buildAndroidBtSection() {
    if (!Platform.isAndroid) {
      return Card(
        color: const Color(0xFF171E2E),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Native Bluetooth HID is Android-only',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Apple blocks third-party iOS apps from advertising Bluetooth HID profiles. '
                'On iPhone/iPad, use:\n'
                '• ESP32 Bridge for 100% genuine driverless USB HID on Windows/Linux/Mac\n'
                '• Host Wi-Fi Receiver for instant control with no extra hardware',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: const Color(0xFF161D2C),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Genuine Bluetooth HID Device',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Supported: ${_btSupported ? "Yes" : "No"} • '
                  'Permissions: ${_hasPerms ? "Granted" : "Needed"} • '
                  'BT: ${_btEnabled ? "On" : "Off"} • '
                  'HID App: ${widget.manager.androidBtHid.isRegistered ? "Registered" : "Idle"}',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _setupAndroidHid,
                      icon: const Icon(Icons.bluetooth_connected),
                      label: const Text('Enable & Register HID'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await widget.manager.androidBtHid.requestDiscoverable();
                      },
                      icon: const Icon(Icons.visibility),
                      label: const Text('Make Discoverable (2m)'),
                    ),
                    if (widget.manager.isConnected)
                      OutlinedButton.icon(
                        onPressed: () => widget.manager.androidBtHid.disconnect(),
                        icon: const Icon(Icons.link_off),
                        label: const Text('Disconnect'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tip: Register HID, tap "Make Discoverable", then add this phone from Windows/Linux/macOS Bluetooth settings. If this phone was already paired before, unpair/forget it on both devices and re-pair while HID is registered.',
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text(
              'Paired Computers',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            IconButton(
              onPressed: _refreshAndroidState,
              icon: const Icon(Icons.refresh, size: 18),
            ),
          ],
        ),
        if (_bondedDevices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'No paired Bluetooth devices found yet.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          )
        else
          for (final dev in _bondedDevices)
            Card(
              color: const Color(0xFF171E2D),
              child: ListTile(
                leading: const Icon(Icons.computer),
                title: Text(dev.name),
                subtitle: Text(dev.id, style: const TextStyle(fontSize: 11)),
                trailing: FilledButton.tonal(
                  onPressed: () async {
                    await widget.manager.androidBtHid.registerApp();
                    await widget.manager.androidBtHid.connect(dev.id);
                  },
                  child: const Text('Connect'),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildEsp32Section() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: const Color(0xFF161D2C),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ESP32-S3 BLE -> USB HID Bridge',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Plug your flashed ESP32-S3 dongle into the PC/Mac USB port, then scan and connect over BLE.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _scanningBle ? null : _scanBle,
                      icon: const Icon(Icons.bluetooth_searching),
                      label: Text(_scanningBle ? 'Scanning...' : 'Scan Bridges'),
                    ),
                    if (widget.manager.isConnected)
                      OutlinedButton.icon(
                        onPressed: () => widget.manager.esp32Ble.disconnect(),
                        icon: const Icon(Icons.link_off),
                        label: const Text('Disconnect'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final t in _bleTargets)
          Card(
            color: const Color(0xFF171E2D),
            child: ListTile(
              leading: const Icon(Icons.usb),
              title: Text(t.name),
              subtitle: Text('${t.id} • RSSI ${t.rssi ?? "?"} dBm'),
              trailing: FilledButton.tonal(
                onPressed: () async {
                  try {
                    await widget.manager.esp32Ble.connect(t);
                  } catch (e) {
                    if (mounted) setState(() => _statusMessage = 'BLE connect failed: $e');
                  }
                },
                child: const Text('Connect'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHostReceiverSection() {
    final saved = widget.manager.settings.savedHosts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: const Color(0xFF161D2C),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Host Receiver (Wi-Fi WebSocket)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Run `openhid-receiver` on Windows, Linux, or macOS, then enter the 6-digit PIN shown in its terminal.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _hostCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Host IP',
                          hintText: '192.168.1.42',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _portCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Port',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _pinCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '6-digit PIN',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _connectHost(
                        _hostCtrl.text,
                        int.tryParse(_portCtrl.text) ?? 7878,
                        _pinCtrl.text,
                      ),
                      icon: const Icon(Icons.wifi),
                      label: const Text('Connect'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _discoveringHosts ? null : _discoverMdns,
                      icon: const Icon(Icons.radar),
                      label: Text(_discoveringHosts ? 'Discovering...' : 'Discover LAN'),
                    ),
                    if (widget.manager.isConnected)
                      OutlinedButton.icon(
                        onPressed: () => widget.manager.hostReceiver.disconnect(),
                        icon: const Icon(Icons.link_off),
                        label: const Text('Disconnect'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_mdnsHosts.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Discovered on LAN', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          for (final h in _mdnsHosts)
            Card(
              color: const Color(0xFF171E2D),
              child: ListTile(
                leading: const Icon(Icons.dns),
                title: Text(h.name),
                subtitle: Text(h.id),
                trailing: TextButton(
                  onPressed: () {
                    _hostCtrl.text = h.host ?? '';
                    _portCtrl.text = '${h.port ?? 7878}';
                  },
                  child: const Text('Select'),
                ),
              ),
            ),
        ],
        if (saved.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Saved Hosts', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          for (final sh in saved)
            Card(
              color: const Color(0xFF171E2D),
              child: ListTile(
                leading: const Icon(Icons.laptop),
                title: Text(sh.name),
                subtitle: Text('${sh.host}:${sh.port}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton.tonal(
                      onPressed: () => _connectHost(sh.host, sh.port, sh.pin),
                      child: const Text('Connect'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () => widget.manager.removeSavedHost(sh.id),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
