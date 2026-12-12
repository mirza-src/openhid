#include <Arduino.h>
#include <NimBLEDevice.h>
#include <USB.h>
#include <USBHID.h>
#include "hid_descriptor.h"

#define OPENHID_SERVICE_UUID "7a500001-c4b2-4e8a-9f1d-0e4268696401"
#define OPENHID_TX_CHAR_UUID "7a500002-c4b2-4e8a-9f1d-0e4268696401"
#define OPENHID_RX_CHAR_UUID "7a500003-c4b2-4e8a-9f1d-0e4268696401"

static USBHID HID;
static NimBLECharacteristic* pRxChar = nullptr;
static volatile bool bleConnected = false;
static uint8_t lastLedMask = 0;

static void sendZeroReports() {
  if (!HID.ready()) return;
  uint8_t kbdZero[8] = {0};
  uint8_t mouseZero[5] = {0};
  uint8_t consZero[2] = {0};
  HID.SendReport(OPENHID_REPORT_ID_KEYBOARD, kbdZero, sizeof(kbdZero));
  HID.SendReport(OPENHID_REPORT_ID_MOUSE, mouseZero, sizeof(mouseZero));
  HID.SendReport(OPENHID_REPORT_ID_CONSUMER, consZero, sizeof(consZero));
}

class OpenHidUsbDevice : public USBHIDDevice {
 public:
  OpenHidUsbDevice() {
    static bool initialized = false;
    if (!initialized) {
      initialized = true;
      HID.addDevice(this, sizeof(OPENHID_REPORT_DESCRIPTOR));
    }
  }

  void begin() { HID.begin(); }

  uint16_t _onGetDescriptor(uint8_t* buffer) override {
    memcpy(buffer, OPENHID_REPORT_DESCRIPTOR, sizeof(OPENHID_REPORT_DESCRIPTOR));
    return sizeof(OPENHID_REPORT_DESCRIPTOR);
  }

  void _onOutput(uint8_t report_id, const uint8_t* buffer, uint16_t len) override {
    if (report_id == OPENHID_REPORT_ID_KEYBOARD && len >= 1) {
      lastLedMask = buffer[0];
      if (bleConnected && pRxChar != nullptr) {
        uint8_t frame[2] = {0x81, lastLedMask};
        pRxChar->setValue(frame, sizeof(frame));
        pRxChar->notify();
      }
    }
  }
};

static OpenHidUsbDevice usbHidDevice;

class BridgeServerCallbacks : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer* /*pServer*/) override {
    bleConnected = true;
    if (pRxChar != nullptr) {
      uint8_t frame[2] = {0x81, lastLedMask};
      pRxChar->setValue(frame, sizeof(frame));
      pRxChar->notify();
    }
  }

  void onDisconnect(NimBLEServer* /*pServer*/) override {
    bleConnected = false;
    sendZeroReports();
    NimBLEDevice::startAdvertising();
  }
};

class BridgeTxCallbacks : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* pCharacteristic) override {
    std::string val = pCharacteristic->getValue();
    if (val.empty() || !HID.ready()) return;

    const uint8_t* data = reinterpret_cast<const uint8_t*>(val.data());
    size_t len = val.size();

    switch (data[0]) {
      case 0x01:
        if (len == 9) {
          HID.SendReport(OPENHID_REPORT_ID_KEYBOARD, data + 1, 8);
        }
        break;
      case 0x02:
        if (len == 6) {
          HID.SendReport(OPENHID_REPORT_ID_MOUSE, data + 1, 5);
        }
        break;
      case 0x03:
        if (len == 3) {
          HID.SendReport(OPENHID_REPORT_ID_CONSUMER, data + 1, 2);
        }
        break;
      case 0xFF:
        sendZeroReports();
        break;
      default:
        break;
    }
  }
};

void setup() {
  USB.productName("OpenHID USB Bridge");
  USB.manufacturerName("OpenHID");
  usbHidDevice.begin();
  USB.begin();

  NimBLEDevice::init("OpenHID Bridge");
  NimBLEDevice::setMTU(64);
  NimBLEDevice::setSecurityAuth(false, false, false);

  NimBLEServer* pServer = NimBLEDevice::createServer();
  pServer->setCallbacks(new BridgeServerCallbacks());

  NimBLEService* pService = pServer->createService(OPENHID_SERVICE_UUID);
  NimBLECharacteristic* pTxChar = pService->createCharacteristic(
      OPENHID_TX_CHAR_UUID,
      NIMBLE_PROPERTY::WRITE | NIMBLE_PROPERTY::WRITE_NR);
  pTxChar->setCallbacks(new BridgeTxCallbacks());

  pRxChar = pService->createCharacteristic(
      OPENHID_RX_CHAR_UUID,
      NIMBLE_PROPERTY::NOTIFY | NIMBLE_PROPERTY::READ);
  uint8_t initLed[2] = {0x81, 0x00};
  pRxChar->setValue(initLed, sizeof(initLed));

  pService->start();

  NimBLEAdvertising* pAdvertising = NimBLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(OPENHID_SERVICE_UUID);
  pAdvertising->setScanResponse(true);
  pAdvertising->start();
}

void loop() {
  delay(100);
}
