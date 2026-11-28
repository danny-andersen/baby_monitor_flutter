package com.example.baby_monitor_flutter

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
private lateinit var wifiHandler:WifiHandler    

wifiHandler =
    WifiHandler(this)

    MethodChannel(
    flutterEngine.dartExecutor.binaryMessenger,
    "baby_monitor/wifi"
).setMethodCallHandler {

    call,
    result ->

    when (call.method) {

        "connectWifi" -> {

            val ssid =
                call.argument<String>(
                    "ssid"
                )!!

            val password =
                call.argument<String>(
                    "password"
                )!!

            wifiHandler.connectWifi(
                ssid,
                password,
                result
            )
        }

        else -> result.notImplemented()
    }
}
}
