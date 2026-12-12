# OpenHID

A completely free, zero-paywall **Bluetooth HID Keyboard, Trackpad & Media Controller** suite for **Android** and **iOS**, with a full desktop keyboard (every key including `Ctrl`, `Alt`, `AltGr`, `Super`, `Shift`, `F1–F12`, `Esc`, `Tab`, `Insert/Delete/Home/End/PgUp/PgDn`, `PrtSc`, Numpad, and Arrow cluster).

---

## Architecture

```
                         ┌───────────────────────────┐
                         │     OpenHID Flutter App   │
                         │  (Android & iOS UI + HID) │
                         └─────────────┬─────────────┘
                                       │
          ┌────────────────────────────┼────────────────────────────┐
          ▼                            ▼                            ▼
┌───────────────────┐       ┌─────────────────────┐      ┌──────────────────────┐
│ Android BT HID    │       │ ESP32-S3 BLE Bridge │      │ Go Host Receiver     │
│ (BluetoothHidDev) │       │ (BLE -> USB HID)    │      │ (Wi-Fi WS -> OS)     │
└─────────┬─────────┘       └──────────┬──────────┘      └──────────┬───────────┘
          │                            │                            │
          ▼                            ▼                            ▼
  Windows / Linux / macOS      Windows / Linux / macOS     Windows / Linux / macOS
   (100% Native BT HID)        (100% Native USB HID)       (uinput/SendInput/CG)
```

### Why 3 Transports?
- **Android**: Uses Android's native `BluetoothHidDevice` API. Windows, Linux, and macOS recognize your phone as a **100% genuine driverless Bluetooth Keyboard + Mouse + Media device** — zero software needed on your computer.
- **iOS**: Apple blocks third-party iOS apps from advertising Bluetooth HID profiles (`0x1812` / Classic HID). OpenHID solves this two ways behind the same `HidTransport` interface:
  1. **ESP32-S3 Bridge (`firmware/esp32s3-bridge/`)**: Flash a ~$5 ESP32-S3 board once and plug it into any PC/Mac/BIOS USB port — your iPhone talks BLE to the dongle and your computer sees a real hardware USB keyboard & mouse.
  2. **Host Receiver (`host-receiver/`)**: Run a lightweight Go binary on your PC/Mac/Linux machine and connect over local Wi-Fi with mDNS discovery + 6-digit PIN auth — zero extra hardware required.

---

## Quick Start

### 1. Build the Flutter App (Android)
Using the included Nix flake:

```bash
cd ~/src/personal/openhid
nix develop -c bash -c "cd app && flutter pub get && flutter build apk --debug"
```

Install `app/build/app/outputs/flutter-apk/app-debug.apk` on your Android phone (Android 9+ / API 28+).

#### Pairing Android with Windows / Linux / macOS
1. Open OpenHID -> **Devices** tab -> **Android BT** -> tap **Enable & Register HID**.
2. Tap **Make Discoverable (2m)**.
3. On your computer, open **Bluetooth Settings** -> **Add Device** -> select your phone.
4. Once paired, tap your computer under **Paired Computers** anytime to reconnect.

> **Tip (ANSI vs ISO):** Bluetooth HID sends hardware scan codes, and your computer's OS maps them to your configured language layout. Go to **Settings** -> **ISO (EU / AltGr)** if you use European layouts and want the dedicated `<>|` key and `AltGr`.

---

### 2. Run the Go Host Receiver (for iOS without extra hardware)

```bash
cd ~/src/personal/openhid/host-receiver
go build -o openhid-receiver ./cmd/openhid-receiver
./openhid-receiver
```

The terminal displays your LAN IP, port (`7878`), and a random 6-digit PIN. Connect from OpenHID -> **Devices** -> **Host Wi-Fi**.

#### Linux `/dev/uinput` Permission Setup (one-time)
To run `openhid-receiver` without `sudo` on Linux, grant `input` group access to `/dev/uinput`:

```bash
sudo usermod -aG input $USER
echo 'KERNEL=="uinput", MODE="0660", GROUP="input", OPTIONS+="static_node=uinput"' | sudo tee /etc/udev/rules.d/99-openhid-uinput.rules
sudo udevadm control --reload-rules && sudo udevadm trigger
```
*(Log out and back in for the group change to apply.)*

#### macOS Accessibility Permission
On macOS, build with `CGO_ENABLED=1 go build ./cmd/openhid-receiver` and allow your terminal / binary under **System Settings -> Privacy & Security -> Accessibility**.

---

### 3. Flash the ESP32-S3 Bridge (for genuine driverless USB HID from iOS)

See [firmware/esp32s3-bridge/README.md](firmware/esp32s3-bridge/README.md):

```bash
cd ~/src/personal/openhid/firmware/esp32s3-bridge
pio run -e esp32-s3-devkitc-1 -t upload
```

Plug the ESP32-S3 **USB-OTG** port into any computer (works in BIOS, login screens, and locked-down laptops), then connect via OpenHID -> **Devices** -> **ESP32 Bridge**.
