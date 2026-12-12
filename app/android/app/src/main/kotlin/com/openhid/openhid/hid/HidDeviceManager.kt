package com.openhid.openhid.hid

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothHidDevice
import android.bluetooth.BluetoothHidDeviceAppQosSettings
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import java.util.concurrent.Executors

class HidDeviceManager(
    private val context: Context,
    private val onEvent: (Map<String, Any?>) -> Unit
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()

    private val bluetoothAdapter: BluetoothAdapter?
        get() = context.getSystemService(BluetoothManager::class.java)?.adapter

    companion object {
        private const val CONNECT_TIMEOUT_MS = 8000L
    }

    private var hidDevice: BluetoothHidDevice? = null
    private var connectedDevice: BluetoothDevice? = null
    private var isRegistered = false
    private var pendingRegister = false
    private var pendingConnectAddress: String? = null
    private var connectingAddress: String? = null

    private val connectTimeoutRunnable = Runnable {
        val addr = connectingAddress ?: return@Runnable
        connectingAddress = null
        emit(
            mapOf(
                "type" to "connectionState",
                "state" to "disconnected",
                "address" to addr,
                "error" to "Host did not accept the HID connection. If already paired before installing OpenHID, forget/unpair on both devices and re-pair while HID is registered."
            )
        )
    }

    private fun cancelConnectTimeout() {
        mainHandler.removeCallbacks(connectTimeoutRunnable)
        connectingAddress = null
    }

    private fun scheduleConnectTimeout(address: String) {
        cancelConnectTimeout()
        connectingAddress = address
        mainHandler.postDelayed(connectTimeoutRunnable, CONNECT_TIMEOUT_MS)
    }

    private var lastKeyboardReport = ByteArray(8)
    private var lastMouseReport = ByteArray(5)
    private var lastConsumerReport = ByteArray(2)

    private val qosOut = BluetoothHidDeviceAppQosSettings(
        BluetoothHidDeviceAppQosSettings.SERVICE_BEST_EFFORT,
        800,
        9,
        0,
        11250,
        BluetoothHidDeviceAppQosSettings.MAX
    )

    private fun emit(event: Map<String, Any?>) {
        mainHandler.post { onEvent(event) }
    }

    fun isSupported(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
            context.packageManager.hasSystemFeature(PackageManager.FEATURE_BLUETOOTH) &&
            bluetoothAdapter != null

    fun isBluetoothEnabled(): Boolean = bluetoothAdapter?.isEnabled == true

    fun hasPermissions(): Boolean {
        val perms = requiredPermissions()
        return perms.all {
            ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED
        }
    }

    fun requiredPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            arrayOf(
                Manifest.permission.BLUETOOTH_CONNECT,
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_ADVERTISE
            )
        } else {
            arrayOf(
                Manifest.permission.BLUETOOTH,
                Manifest.permission.BLUETOOTH_ADMIN,
                Manifest.permission.ACCESS_FINE_LOCATION
            )
        }
    }

    private val serviceListener = object : BluetoothProfile.ServiceListener {
        @SuppressLint("MissingPermission")
        override fun onServiceConnected(profile: Int, proxy: BluetoothProfile) {
            if (profile != BluetoothProfile.HID_DEVICE) return
            hidDevice = proxy as BluetoothHidDevice
            if (pendingRegister) {
                pendingRegister = false
                doRegisterApp()
            }
        }

        override fun onServiceDisconnected(profile: Int) {
            if (profile == BluetoothProfile.HID_DEVICE) {
                cancelConnectTimeout()
                pendingConnectAddress = null
                hidDevice = null
                connectedDevice = null
                isRegistered = false
                HidForegroundService.stop(context)
                emit(mapOf("type" to "appStatus", "registered" to false))
                emit(mapOf("type" to "connectionState", "state" to "disconnected"))
            }
        }
    }

    private val hidCallback = object : BluetoothHidDevice.Callback() {
        @SuppressLint("MissingPermission")
        override fun onAppStatusChanged(pluggedDevice: BluetoothDevice?, registered: Boolean) {
            isRegistered = registered
            emit(mapOf("type" to "appStatus", "registered" to registered))
            if (registered) {
                val pendingAddr = pendingConnectAddress
                pendingConnectAddress = null
                if (pendingAddr != null) {
                    connect(pendingAddr)
                } else if (pluggedDevice != null) {
                    hidDevice?.connect(pluggedDevice)
                }
            } else {
                cancelConnectTimeout()
                pendingConnectAddress = null
            }
        }

        @SuppressLint("MissingPermission")
        override fun onConnectionStateChanged(device: BluetoothDevice, state: Int) {
            val stateName = when (state) {
                BluetoothProfile.STATE_CONNECTED -> {
                    cancelConnectTimeout()
                    connectedDevice = device
                    val devName = safeDeviceName(device)
                    HidForegroundService.start(context, devName)
                    "connected"
                }
                BluetoothProfile.STATE_CONNECTING -> {
                    "connecting"
                }
                else -> {
                    cancelConnectTimeout()
                    if (connectedDevice?.address == device.address) {
                        connectedDevice = null
                    }
                    HidForegroundService.stop(context)
                    "disconnected"
                }
            }
            emit(
                mapOf(
                    "type" to "connectionState",
                    "state" to stateName,
                    "address" to device.address,
                    "name" to safeDeviceName(device)
                )
            )
        }

        @SuppressLint("MissingPermission")
        override fun onGetReport(device: BluetoothDevice, type: Byte, id: Byte, bufferSize: Int) {
            val hid = hidDevice ?: return
            if (type != BluetoothHidDevice.REPORT_TYPE_INPUT) {
                hid.reportError(device, BluetoothHidDevice.ERROR_RSP_UNSUPPORTED_REQ)
                return
            }
            val payload = when (id.toInt()) {
                HidDescriptor.REPORT_ID_KEYBOARD -> lastKeyboardReport
                HidDescriptor.REPORT_ID_MOUSE -> lastMouseReport
                HidDescriptor.REPORT_ID_CONSUMER -> lastConsumerReport
                else -> null
            }
            if (payload != null) {
                hid.replyReport(device, type, id, payload)
            } else {
                hid.reportError(device, BluetoothHidDevice.ERROR_RSP_INVALID_RPT_ID)
            }
        }

        @SuppressLint("MissingPermission")
        override fun onSetReport(device: BluetoothDevice, type: Byte, id: Byte, data: ByteArray) {
            if (type == BluetoothHidDevice.REPORT_TYPE_OUTPUT &&
                id.toInt() == HidDescriptor.REPORT_ID_KEYBOARD &&
                data.isNotEmpty()
            ) {
                emit(mapOf("type" to "ledState", "mask" to (data[0].toInt() and 0xFF)))
            }
            hidDevice?.reportError(device, BluetoothHidDevice.ERROR_RSP_SUCCESS)
        }

        @SuppressLint("MissingPermission")
        override fun onSetProtocol(device: BluetoothDevice, protocol: Byte) {
            hidDevice?.reportError(device, BluetoothHidDevice.ERROR_RSP_SUCCESS)
        }

        override fun onInterruptData(device: BluetoothDevice, reportId: Byte, data: ByteArray) {
            if (reportId.toInt() == HidDescriptor.REPORT_ID_KEYBOARD && data.isNotEmpty()) {
                emit(mapOf("type" to "ledState", "mask" to (data[0].toInt() and 0xFF)))
            }
        }
    }

    @SuppressLint("MissingPermission")
    fun registerApp(): Boolean {
        val adapter = bluetoothAdapter ?: return false
        if (!hasPermissions()) {
            emit(mapOf("type" to "error", "message" to "Missing Bluetooth permissions"))
            return false
        }
        if (hidDevice != null) {
            return doRegisterApp()
        }
        pendingRegister = true
        return adapter.getProfileProxy(context, serviceListener, BluetoothProfile.HID_DEVICE)
    }

    @SuppressLint("MissingPermission")
    private fun doRegisterApp(): Boolean {
        val hid = hidDevice ?: return false
        if (isRegistered) {
            emit(mapOf("type" to "appStatus", "registered" to true))
            return true
        }
        return hid.registerApp(
            HidDescriptor.SDP_SETTINGS,
            null,
            qosOut,
            executor,
            hidCallback
        )
    }

    @SuppressLint("MissingPermission")
    fun unregisterApp() {
        cancelConnectTimeout()
        pendingConnectAddress = null
        releaseAll()
        val hid = hidDevice
        if (hid != null && isRegistered && hasPermissions()) {
            hid.unregisterApp()
        }
        isRegistered = false
        connectedDevice = null
        HidForegroundService.stop(context)
        emit(mapOf("type" to "appStatus", "registered" to false))
    }

    @SuppressLint("MissingPermission")
    fun getStatus(): Map<String, Any?> {
        val hid = hidDevice
        if (hid != null && connectedDevice == null && hasPermissions()) {
            val active = hid.connectedDevices.firstOrNull()
            if (active != null) {
                connectedDevice = active
                HidForegroundService.start(context, safeDeviceName(active))
            }
        }
        val dev = connectedDevice
        val state = when {
            dev != null -> "connected"
            connectingAddress != null -> "connecting"
            else -> "disconnected"
        }
        return mapOf(
            "registered" to isRegistered,
            "state" to state,
            "address" to dev?.address,
            "name" to dev?.let { safeDeviceName(it) }
        )
    }

    @SuppressLint("MissingPermission")
    fun getBondedDevices(): List<Map<String, Any?>> {
        val adapter = bluetoothAdapter ?: return emptyList()
        if (!hasPermissions()) return emptyList()
        return adapter.bondedDevices.map { dev ->
            mapOf(
                "address" to dev.address,
                "name" to safeDeviceName(dev),
                "deviceClass" to (dev.bluetoothClass?.majorDeviceClass ?: 0)
            )
        }.sortedBy { (it["name"] as? String)?.lowercase() ?: "" }
    }

    @SuppressLint("MissingPermission")
    fun connect(address: String): Boolean {
        if (!hasPermissions()) {
            emit(mapOf("type" to "error", "message" to "Missing Bluetooth permissions"))
            return false
        }
        val adapter = bluetoothAdapter ?: return false
        val device = adapter.getRemoteDevice(address) ?: return false

        if (!isRegistered || hidDevice == null) {
            pendingConnectAddress = address
            emit(
                mapOf(
                    "type" to "connectionState",
                    "state" to "connecting",
                    "address" to device.address,
                    "name" to safeDeviceName(device)
                )
            )
            scheduleConnectTimeout(device.address)
            if (!registerApp()) {
                pendingConnectAddress = null
                cancelConnectTimeout()
                emit(
                    mapOf(
                        "type" to "connectionState",
                        "state" to "disconnected",
                        "address" to device.address,
                        "name" to safeDeviceName(device),
                        "error" to "Could not register Android Bluetooth HID profile"
                    )
                )
                return false
            }
            return true
        }

        val hid = hidDevice ?: return false
        if (hid.getConnectionState(device) == BluetoothProfile.STATE_CONNECTED) {
            cancelConnectTimeout()
            connectedDevice = device
            val devName = safeDeviceName(device)
            HidForegroundService.start(context, devName)
            emit(
                mapOf(
                    "type" to "connectionState",
                    "state" to "connected",
                    "address" to device.address,
                    "name" to devName
                )
            )
            return true
        }

        emit(
            mapOf(
                "type" to "connectionState",
                "state" to "connecting",
                "address" to device.address,
                "name" to safeDeviceName(device)
            )
        )
        scheduleConnectTimeout(device.address)
        val ok = hid.connect(device)
        if (!ok) {
            cancelConnectTimeout()
            emit(
                mapOf(
                    "type" to "connectionState",
                    "state" to "disconnected",
                    "address" to device.address,
                    "name" to safeDeviceName(device),
                    "error" to "Android Bluetooth HID connect() returned false"
                )
            )
        }
        return ok
    }

    @SuppressLint("MissingPermission")
    fun disconnect(): Boolean {
        cancelConnectTimeout()
        pendingConnectAddress = null
        releaseAll()
        val hid = hidDevice ?: return false
        val dev = connectedDevice ?: return true
        val ok = if (hasPermissions()) hid.disconnect(dev) else false
        connectedDevice = null
        HidForegroundService.stop(context)
        return ok
    }

    @SuppressLint("MissingPermission")
    fun sendKeyboardReport(bytes: ByteArray): Boolean {
        if (bytes.size != 8) return false
        lastKeyboardReport = bytes.copyOf()
        val hid = hidDevice ?: return false
        val dev = connectedDevice ?: return false
        if (!hasPermissions()) return false
        return hid.sendReport(dev, HidDescriptor.REPORT_ID_KEYBOARD, bytes)
    }

    @SuppressLint("MissingPermission")
    fun sendMouseReport(bytes: ByteArray): Boolean {
        if (bytes.size != 5) return false
        lastMouseReport = bytes.copyOf()
        val hid = hidDevice ?: return false
        val dev = connectedDevice ?: return false
        if (!hasPermissions()) return false
        return hid.sendReport(dev, HidDescriptor.REPORT_ID_MOUSE, bytes)
    }

    @SuppressLint("MissingPermission")
    fun sendConsumerReport(bytes: ByteArray): Boolean {
        if (bytes.size != 2) return false
        lastConsumerReport = bytes.copyOf()
        val hid = hidDevice ?: return false
        val dev = connectedDevice ?: return false
        if (!hasPermissions()) return false
        return hid.sendReport(dev, HidDescriptor.REPORT_ID_CONSUMER, bytes)
    }

    fun releaseAll() {
        sendKeyboardReport(ByteArray(8))
        sendMouseReport(ByteArray(5))
        sendConsumerReport(ByteArray(2))
    }

    @SuppressLint("MissingPermission")
    private fun safeDeviceName(device: BluetoothDevice): String {
        return try {
            device.name ?: device.address
        } catch (_: SecurityException) {
            device.address
        }
    }

    @SuppressLint("MissingPermission")
    fun dispose() {
        unregisterApp()
        val hid = hidDevice
        if (hid != null) {
            bluetoothAdapter?.closeProfileProxy(BluetoothProfile.HID_DEVICE, hid)
            hidDevice = null
        }
        executor.shutdownNow()
    }
}
