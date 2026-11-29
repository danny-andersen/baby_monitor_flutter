package com.example.baby_monitor_flutter

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var wifiHandler:WifiHandler
    private lateinit var audioHandler:AudioTrackHandler

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        wifiHandler = WifiHandler(this)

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

        audioHandler =
            AudioTrackHandler()

        MethodChannel(
            flutterEngine
                .dartExecutor
                .binaryMessenger,
            "baby_monitor/audio"
        )
        .setMethodCallHandler {

            call,
            result ->

            when (call.method) {

                "start" -> {

                    audioHandler.start()

                    result.success(null)
                }

                "stop" -> {

                    audioHandler.stop()

                    result.success(null)
                }

                "write" -> {

                    val data =
                        call.arguments<ByteArray>()

                    if (data != null) {

                        audioHandler.write(
                            data
                        )
                    }

                    result.success(null)
                }

                else -> {

                    result.notImplemented()
                }
            }
        }
    }
}
