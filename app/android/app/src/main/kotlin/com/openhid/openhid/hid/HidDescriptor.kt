package com.openhid.openhid.hid

import android.bluetooth.BluetoothHidDevice
import android.bluetooth.BluetoothHidDeviceAppSdpSettings

object HidDescriptor {
    const val REPORT_ID_KEYBOARD = 1
    const val REPORT_ID_MOUSE = 2
    const val REPORT_ID_CONSUMER = 3

    // Canonical OpenHID Composite HID Report Descriptor (161 bytes).
    // Matches protocol/SPEC.md and firmware/esp32s3-bridge/src/hid_descriptor.h byte-for-byte.
    val COMPOSITE_DESCRIPTOR: ByteArray = byteArrayOf(
        // Report ID 1: Keyboard (8-byte IN: [modifiers, reserved, k0..k5]; 1-byte OUT: LEDs)
        0x05, 0x01,             // Usage Page (Generic Desktop)
        0x09, 0x06,             // Usage (Keyboard)
        0xA1.toByte(), 0x01,    // Collection (Application)
        0x85.toByte(), 0x01,    //   Report ID (1)
        0x05, 0x07,             //   Usage Page (Keyboard/Keypad)
        0x19, 0xE0.toByte(),    //   Usage Minimum (Left Control)
        0x29, 0xE7.toByte(),    //   Usage Maximum (Right GUI)
        0x15, 0x00,             //   Logical Minimum (0)
        0x25, 0x01,             //   Logical Maximum (1)
        0x75, 0x01,             //   Report Size (1)
        0x95.toByte(), 0x08,    //   Report Count (8)
        0x81.toByte(), 0x02,    //   Input (Data, Var, Abs) - Modifier byte
        0x95.toByte(), 0x01,    //   Report Count (1)
        0x75, 0x08,             //   Report Size (8)
        0x81.toByte(), 0x01,    //   Input (Const, Array, Abs) - Reserved byte
        0x95.toByte(), 0x05,    //   Report Count (5)
        0x75, 0x01,             //   Report Size (1)
        0x05, 0x08,             //   Usage Page (LEDs)
        0x19, 0x01,             //   Usage Minimum (Num Lock)
        0x29, 0x05,             //   Usage Maximum (Kana)
        0x91.toByte(), 0x02,    //   Output (Data, Var, Abs) - Host LED state
        0x95.toByte(), 0x01,    //   Report Count (1)
        0x75, 0x03,             //   Report Size (3)
        0x91.toByte(), 0x01,    //   Output (Const, Array, Abs) - LED padding
        0x95.toByte(), 0x06,    //   Report Count (6)
        0x75, 0x08,             //   Report Size (8)
        0x15, 0x00,             //   Logical Minimum (0)
        0x26, 0xFF.toByte(), 0x00, // Logical Maximum (255)
        0x05, 0x07,             //   Usage Page (Keyboard/Keypad)
        0x19, 0x00,             //   Usage Minimum (0)
        0x2A, 0xFF.toByte(), 0x00, // Usage Maximum (255)
        0x81.toByte(), 0x00,    //   Input (Data, Array, Abs) - 6KRO keys
        0xC0.toByte(),          // End Collection

        // Report ID 2: Mouse (5-byte IN: [buttons, dx, dy, vwheel, hwheel])
        0x05, 0x01,             // Usage Page (Generic Desktop)
        0x09, 0x02,             // Usage (Mouse)
        0xA1.toByte(), 0x01,    // Collection (Application)
        0x85.toByte(), 0x02,    //   Report ID (2)
        0x09, 0x01,             //   Usage (Pointer)
        0xA1.toByte(), 0x00,    //   Collection (Physical)
        0x05, 0x09,             //     Usage Page (Button)
        0x19, 0x01,             //     Usage Minimum (Button 1)
        0x29, 0x05,             //     Usage Maximum (Button 5)
        0x15, 0x00,             //     Logical Minimum (0)
        0x25, 0x01,             //     Logical Maximum (1)
        0x95.toByte(), 0x05,    //     Report Count (5)
        0x75, 0x01,             //     Report Size (1)
        0x81.toByte(), 0x02,    //     Input (Data, Var, Abs)
        0x95.toByte(), 0x01,    //     Report Count (1)
        0x75, 0x03,             //     Report Size (3)
        0x81.toByte(), 0x01,    //     Input (Const, Array, Abs)
        0x05, 0x01,             //     Usage Page (Generic Desktop)
        0x09, 0x30,             //     Usage (X)
        0x09, 0x31,             //     Usage (Y)
        0x09, 0x38,             //     Usage (Wheel)
        0x15, 0x81.toByte(),    //     Logical Minimum (-127)
        0x25, 0x7F,             //     Logical Maximum (127)
        0x75, 0x08,             //     Report Size (8)
        0x95.toByte(), 0x03,    //     Report Count (3)
        0x81.toByte(), 0x06,    //     Input (Data, Var, Rel)
        0x05, 0x0C,             //     Usage Page (Consumer)
        0x0A, 0x38, 0x02,       //     Usage (AC Pan)
        0x15, 0x81.toByte(),    //     Logical Minimum (-127)
        0x25, 0x7F,             //     Logical Maximum (127)
        0x75, 0x08,             //     Report Size (8)
        0x95.toByte(), 0x01,    //     Report Count (1)
        0x81.toByte(), 0x06,    //     Input (Data, Var, Rel)
        0xC0.toByte(),          //   End Collection
        0xC0.toByte(),          // End Collection

        // Report ID 3: Consumer Control (2-byte IN: uint16 LE usage code)
        0x05, 0x0C,             // Usage Page (Consumer)
        0x09, 0x01,             // Usage (Consumer Control)
        0xA1.toByte(), 0x01,    // Collection (Application)
        0x85.toByte(), 0x03,    //   Report ID (3)
        0x15, 0x00,             //   Logical Minimum (0)
        0x26, 0xFF.toByte(), 0x03, // Logical Maximum (1023)
        0x19, 0x00,             //   Usage Minimum (0)
        0x2A, 0xFF.toByte(), 0x03, // Usage Maximum (1023)
        0x75, 0x10,             //   Report Size (16)
        0x95.toByte(), 0x01,    //   Report Count (1)
        0x81.toByte(), 0x00,    //   Input (Data, Array, Abs)
        0xC0.toByte()           // End Collection
    )

    val SDP_SETTINGS: BluetoothHidDeviceAppSdpSettings = BluetoothHidDeviceAppSdpSettings(
        "OpenHID Keyboard & Mouse",
        "Bluetooth HID Keyboard & Mouse",
        "OpenHID",
        BluetoothHidDevice.SUBCLASS1_COMBO,
        COMPOSITE_DESCRIPTOR
    )
}
