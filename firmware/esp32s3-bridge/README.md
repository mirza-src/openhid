# OpenHID ESP32-S3 BLE -> USB HID Bridge

Turns an inexpensive (~$5–$8) **ESP32-S3** board into a genuine driverless USB HID composite Keyboard + Mouse + Consumer Control dongle controlled over BLE by the OpenHID iOS or Android app.

Because it exposes real USB HID descriptors via TinyUSB, your computer (Windows, Linux, macOS, BIOS/UEFI, Steam Deck, etc.) requires **zero software or drivers** and works at login screens and in locked-down environments.

## Supported Boards

- **ESP32-S3-DevKitC-1** (default environment `esp32-s3-devkitc-1`)
- **Seeed Studio XIAO ESP32S3** (`seeed_xiao_esp32s3`)
- Any ESP32-S3 board with native USB OTG (`GPIO19`/`GPIO20`). Note: ESP32-C3 and original ESP32 do **not** have USB OTG HID.

## Flashing Instructions

```bash
cd firmware/esp32s3-bridge

# For ESP32-S3-DevKitC-1:
pio run -e esp32-s3-devkitc-1 -t upload

# For Seeed XIAO ESP32S3:
pio run -e seeed_xiao_esp32s3 -t upload
```

### Important Hardware Port Note (DevKitC-1)
Many ESP32-S3 DevKitC boards have **two** USB-C ports:
- **`UART` / `COM`**: used only for flashing via the USB-to-UART chip.
- **`USB` (USB-OTG)**: connected directly to the ESP32-S3 native USB peripheral.

After flashing, plug the **`USB` (OTG)** port into the target computer. It will enumerate immediately as **OpenHID USB Bridge** (composite Keyboard + Mouse + Media keys) and advertise over BLE as **OpenHID Bridge**.
