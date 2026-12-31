package dev.sample.return_assistant

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.pm.PackageManager
import android.os.Build
import androidx.lifecycle.Lifecycle
import com.google.firebase.FirebaseApp
import com.google.firebase.installations.FirebaseInstallations
import com.google.firebase.messaging.FirebaseMessaging
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// 늦은 답을 안드로이드 알림창에 띄우고, 앱이 꺼졌을 때 서버가 대신 알리도록
// 푸시 주소를 받아 둔다. 꺼졌을 때 온 푸시는 구글의 라이브러리가 띄운다.
// 앱을 보고 있을 때는 띄우지 않고, 앱 안의 알림이 대신 말한다.
// 호출하는 쪽은 lib/features/return/infrastructure/device/phone_notice.dart 하나다.
class LateNotice(private val activity: FlutterActivity, messenger: BinaryMessenger) {
    private val manager = activity.getSystemService(NotificationManager::class.java)
    private var asking: MethodChannel.Result? = null

    init {
        // 푸시가 오기 전에 있어야 그 푸시도 소리를 내며 뜬다.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    activity.getString(R.string.late_notice_channel),
                    NotificationManager.IMPORTANCE_HIGH,
                )
            )
        }
        MethodChannel(messenger, "return_assistant/late_notice")
            .setMethodCallHandler(::handle)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "askPermission" -> askPermission(result)
            "pushAddress" -> pushAddress(result)
            "waitFor" -> {
                // 맡길 때 바로 쓰게 미리 받는다. 사진을 찍기 전에는 구글에
                // 이 휴대폰을 알리지 않는다.
                register()
                result.success(null)
            }
            "finish" -> {
                val title = call.argument<String>("title")
                val body = call.argument<String>("body")
                if (title != null && body != null) {
                    show(call.argument<String>("id")!!, title, body)
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun askPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return result.success(manager.areNotificationsEnabled())
        }
        asking?.success(false)
        asking = result
        activity.requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS), ASK
        )
    }

    fun answered(requestCode: Int, grants: IntArray) {
        if (requestCode != ASK) return
        asking?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        asking = null
    }

    // google-services.json 없이 빌드한 앱이면 null이다.
    private fun register() =
        if (FirebaseApp.getApps(activity).isEmpty()) null
        else FirebaseMessaging.getInstance().register()

    // 바뀔 수 있어 저장하지 않고 물을 때마다 새로 받는다.
    private fun pushAddress(result: MethodChannel.Result) {
        val registering = register() ?: return result.success(null)
        registering
            .onSuccessTask { FirebaseInstallations.getInstance().id }
            .addOnCompleteListener {
                result.success(if (it.isSuccessful) it.result else null)
            }
    }

    private fun show(id: String, title: String, body: String) {
        if (activity.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED)) return
        val open = activity.packageManager.getLaunchIntentForPackage(activity.packageName)
        val notice =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(activity, CHANNEL)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(activity)
                    .setPriority(Notification.PRIORITY_HIGH)
                    .setDefaults(Notification.DEFAULT_ALL)
            }
        notice
            .setSmallIcon(R.drawable.ic_notice)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(
                PendingIntent.getActivity(activity, 0, open!!, PendingIntent.FLAG_IMMUTABLE)
            )
        // 구글의 라이브러리도 같은 이름과 0번으로 띄워, 둘 다 와도 하나만 남는다.
        manager.notify(id, 0, notice.build())
    }

    private companion object {
        // tool/judge/fcm.py의 CHANNEL과 같아야 한다.
        const val CHANNEL = "late_notice"
        const val ASK = 4001
    }
}
