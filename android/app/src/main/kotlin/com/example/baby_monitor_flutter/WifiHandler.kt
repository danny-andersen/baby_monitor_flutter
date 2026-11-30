package com.example.baby_monitor_flutter

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkRequest
import android.net.wifi.WifiNetworkSpecifier

class WifiHandler(
    private val context: Context
) {

    fun connectWifi(
        ssid: String,
        password: String,
        result:
        io.flutter.plugin.common.MethodChannel.Result
    ) {

        val specifier =
            WifiNetworkSpecifier.Builder()
                .setSsid(ssid)
                .setWpa2Passphrase(password)
                .build()

        val request =
            NetworkRequest.Builder()
                .addTransportType(
                    android.net.NetworkCapabilities
                        .TRANSPORT_WIFI
                )
                .setNetworkSpecifier(
                    specifier
                )
                .build()

        val connectivityManager =
            context.getSystemService(
                Context.CONNECTIVITY_SERVICE
            ) as ConnectivityManager

        connectivityManager.requestNetwork(
            request,

            object :
                ConnectivityManager
                .NetworkCallback() {

                override fun onAvailable(
                    network: Network
                ) {
                    connectivityManager.bindProcessToNetwork(network)
                    result.success(
                        true
                    )
                }
                override fun onUnavailable() {
                    result.error(
                        "WIFI_FAILED",
                        "Network unavailable",
                        null
                    )
                }
                override fun onLost(network: Network) {
                    // optional logging
                }
            }
        )
    }

}