package dev.sample.return_assistant

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import android.os.Bundle
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// 잠금 화면과 알림창에 지금 주행을 보인다. 시간은 안드로이드가 스스로 흐르게
// 해서 앱이 꺼져도 멈추지 않는다. 소리는 내지 않는다.
// 호출하는 쪽은 lib/features/return/infrastructure/device/phone_ride_display.dart
// 하나다.
class RideNotice(private val context: Context, messenger: BinaryMessenger) {
    private val manager = context.getSystemService(NotificationManager::class.java)

    init {
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL,
                context.getString(R.string.ride_channel),
                NotificationManager.IMPORTANCE_LOW,
            ).apply { setShowBadge(false) }
        )
        MethodChannel(messenger, "return_assistant/ride_display")
            .setMethodCallHandler(::handle)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "show") return result.notImplemented()
        val isNew = call.argument<String>("state") == "riding"
        // 이용자가 지웠으면 같은 주행에서 다시 띄우지 않는다.
        if (isNew || manager.activeNotifications.any { it.tag == TAG }) {
            manager.notify(TAG, 0, notice(call))
        }
        result.success(null)
    }

    private fun notice(call: MethodCall): Notification {
        val state = call.argument<String>("state")
        val body = call.argument<String>("body")
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val notice = Notification.Builder(context, CHANNEL)
            .setContentTitle(call.argument<String>("title"))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(
                PendingIntent.getActivity(context, 0, open!!, PendingIntent.FLAG_IMMUTABLE)
            )
        if (state == "ended") {
            return notice
                .setSmallIcon(R.drawable.ic_ride_ended)
                .setColor(context.getColor(R.color.ride))
                .setAutoCancel(true)
                .setTimeoutAfter(ENDED_SHOWN_MS)
                .build()
        }
        notice.setOngoing(true).addExtras(
            // android.jar에는 아직 이름이 없어 androidx.core와 같은 값을 적는다.
            Bundle().apply { putBoolean("android.requestPromotedOngoing", true) }
        )
        if (state == "riding") {
            return notice
                .setSmallIcon(R.drawable.ic_ride)
                .setColor(context.getColor(R.color.ride))
                .setWhen(call.argument<Number>("startedAtMs")!!.toLong())
                .setShowWhen(true)
                .setUsesChronometer(true)
                .build()
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
            notice.setShortCriticalText(call.argument<String>("brief"))
        }
        return notice
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(context.getColor(R.color.ride_pending))
            .build()
    }

    private companion object {
        const val CHANNEL = "ride"
        const val TAG = "ride"
        const val ENDED_SHOWN_MS = 15 * 60 * 1000L
    }
}
