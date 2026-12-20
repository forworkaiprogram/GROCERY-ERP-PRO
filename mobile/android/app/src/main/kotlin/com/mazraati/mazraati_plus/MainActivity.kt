package com.mazraati.mazraati_plus

import android.Manifest
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothSocket
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStream
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val channelName = "mazraati_plus/printer"
    private val spinnerUuid: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    private var bluetoothAdapter: BluetoothAdapter? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bluetoothAdapter = BluetoothAdapter.getDefaultAdapter()
        requestBluetoothPermissions()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "pairedDevices" -> result.success(bluetoothAdapter?.bondedDevices?.map { it.address } ?: emptyList<String>())
                "print" -> {
                    val address = call.argument<String>("address")
                    val bytes = call.argument<List<Int>>("bytes")?.map { it.toByte() }?.toByteArray()
                    if (address.isNullOrEmpty() || bytes == null) {
                        result.error("INVALID_ARGUMENT", "عنوان الطابعة أو البيانات غير صحيح", null)
                    } else {
                        try {
                            printBytes(address, bytes)
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("PRINTER_ERROR", error.message, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun requestBluetoothPermissions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.BLUETOOTH_CONNECT), 1001)
            }
        } else if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.ACCESS_FINE_LOCATION), 1002)
        }
    }

    private fun printBytes(address: String, bytes: ByteArray) {
        val device = bluetoothAdapter?.getRemoteDevice(address) ?: throw IllegalStateException("Bluetooth غير مدعوم")
        val socket = device.createRfcommSocketToServiceRecord(spinnerUuid)
        socket.use { connection ->
            connection.connect()
            val output: OutputStream = connection.outputStream
            output.write(bytes)
            output.flush()
        }
    }
}
