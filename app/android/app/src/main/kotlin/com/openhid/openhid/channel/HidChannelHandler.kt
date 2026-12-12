package com.openhid.openhid.channel

import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.content.Intent
import android.content.pm.PackageManager
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import com.openhid.openhid.hid.HidDeviceManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class HidChannelHandler(
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.openhid.app/hid"
        const val EVENT_CHANNEL = "com.openhid.app/hid_events"
        private const val REQ_PERMISSIONS = 4001
        private const val REQ_ENABLE_BT = 4002
        private const val REQ_DISCOVERABLE = 4003
    }

    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(messenger, EVENT_CHANNEL)
    private var eventSink: EventChannel.EventSink? = null

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingEnableBtResult: MethodChannel.Result? = null
    private var pendingDiscoverableResult: MethodChannel.Result? = null

    private val manager = HidDeviceManager(activity.applicationContext) { event ->
        eventSink?.success(event)
    }

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(manager.isSupported())
            "checkPermissions" -> result.success(manager.hasPermissions())
            "requestPermissions" -> {
                if (manager.hasPermissions()) {
                    result.success(true)
                } else {
                    pendingPermissionResult = result
                    ActivityCompat.requestPermissions(
                        activity,
                        manager.requiredPermissions(),
                        REQ_PERMISSIONS
                    )
                }
            }
            "isBluetoothEnabled" -> result.success(manager.isBluetoothEnabled())
            "requestEnableBluetooth" -> {
                if (manager.isBluetoothEnabled()) {
                    result.success(true)
                } else {
                    pendingEnableBtResult = result
                    val intent = Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE)
                    @Suppress("DEPRECATION")
                    activity.startActivityForResult(intent, REQ_ENABLE_BT)
                }
            }
            "requestDiscoverable" -> {
                val duration = call.argument<Int>("durationSeconds") ?: 120
                pendingDiscoverableResult = result
                val intent = Intent(BluetoothAdapter.ACTION_REQUEST_DISCOVERABLE).apply {
                    putExtra(BluetoothAdapter.EXTRA_DISCOVERABLE_DURATION, duration)
                }
                @Suppress("DEPRECATION")
                activity.startActivityForResult(intent, REQ_DISCOVERABLE)
            }
            "registerApp" -> result.success(manager.registerApp())
            "unregisterApp" -> {
                manager.unregisterApp()
                result.success(true)
            }
            "getStatus" -> result.success(manager.getStatus())
            "getBondedDevices" -> result.success(manager.getBondedDevices())
            "connect" -> {
                val address = call.argument<String>("address")
                if (address.isNullOrBlank()) {
                    result.error("ARG_ERROR", "Missing address", null)
                } else {
                    result.success(manager.connect(address))
                }
            }
            "disconnect" -> result.success(manager.disconnect())
            "sendKeyboardReport" -> {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null) {
                    result.error("ARG_ERROR", "Missing bytes", null)
                } else {
                    result.success(manager.sendKeyboardReport(bytes))
                }
            }
            "sendMouseReport" -> {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null) {
                    result.error("ARG_ERROR", "Missing bytes", null)
                } else {
                    result.success(manager.sendMouseReport(bytes))
                }
            }
            "sendConsumerReport" -> {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null) {
                    result.error("ARG_ERROR", "Missing bytes", null)
                } else {
                    result.success(manager.sendConsumerReport(bytes))
                }
            }
            "releaseAll" -> {
                manager.releaseAll()
                result.success(true)
            }
            "setKeepScreenOn" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                activity.runOnUiThread {
                    if (enabled) {
                        activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                }
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray
    ): Boolean {
        if (requestCode != REQ_PERMISSIONS) return false
        val granted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        pendingPermissionResult?.success(granted)
        pendingPermissionResult = null
        return true
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        return when (requestCode) {
            REQ_ENABLE_BT -> {
                pendingEnableBtResult?.success(resultCode == Activity.RESULT_OK)
                pendingEnableBtResult = null
                true
            }
            REQ_DISCOVERABLE -> {
                pendingDiscoverableResult?.success(resultCode != Activity.RESULT_CANCELED)
                pendingDiscoverableResult = null
                true
            }
            else -> false
        }
    }

    fun onPause() {
        manager.releaseAll()
    }

    fun dispose() {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        manager.dispose()
    }
}
