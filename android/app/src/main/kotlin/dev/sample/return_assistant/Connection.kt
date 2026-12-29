package dev.sample.return_assistant

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

// 앱이 듣는 동안 「지금 통신이 되는지」를 바뀔 때마다 보낸다.
// 언제 돌아왔는지는 Dart가 가린다.
// 듣는 쪽은 lib/features/return/infrastructure/device/phone_connection.dart 하나다.
class Connection(context: Context, messenger: BinaryMessenger) :
    EventChannel.StreamHandler {
    private val manager = context.getSystemService(ConnectivityManager::class.java)
    private val main = Handler(Looper.getMainLooper())
    private var watching: ConnectivityManager.NetworkCallback? = null

    init {
        EventChannel(messenger, "return_assistant/connection").setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        stop()
        // 처음부터 끊겨 있으면 안드로이드는 아무것도 알리지 않는다.
        if (manager.activeNetwork == null) events.success(false)
        val callback = object : ConnectivityManager.NetworkCallback() {
            // 와이파이에 붙기만 하고 인터넷이 안 되는 때는 끊긴 것으로 본다.
            override fun onCapabilitiesChanged(
                network: Network, capabilities: NetworkCapabilities
            ) = tell(capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED))

            override fun onLost(network: Network) = tell(false)

            // 이 알림은 다른 스레드로 오고 Flutter는 메인 스레드에서만 받는다.
            private fun tell(online: Boolean) {
                main.post { events.success(online) }
            }
        }
        manager.registerDefaultNetworkCallback(callback)
        watching = callback
    }

    override fun onCancel(arguments: Any?) = stop()

    fun stop() {
        watching?.let(manager::unregisterNetworkCallback)
        watching = null
    }
}
