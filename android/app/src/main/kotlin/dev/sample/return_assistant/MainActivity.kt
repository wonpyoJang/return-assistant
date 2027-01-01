package dev.sample.return_assistant

import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var lateNotice: LateNotice? = null
    private var connection: Connection? = null
    private var sound: Sound? = null
    private var rideNotice: RideNotice? = null
    private var shutterKeys: ShutterKeys? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        openLikeLink(intent)
        super.onCreate(savedInstanceState)
        keepPhoneUpright(resources.configuration)
    }

    // 접는 휴대폰을 펴면 앱을 다시 켜지 않은 채 큰 화면이 된다.
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        keepPhoneUpright(newConfig)
    }

    override fun onNewIntent(intent: Intent) {
        openLikeLink(intent)
        super.onNewIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        lateNotice = LateNotice(this, messenger)
        connection = Connection(applicationContext, messenger)
        sound = Sound(applicationContext, messenger)
        rideNotice = RideNotice(applicationContext, messenger)
        shutterKeys = ShutterKeys(messenger)
        listenForSettings(messenger)
    }

    // 이 앱의 설정을 연다. 부르는 쪽은 lib/core/camera/device_camera.dart 하나다.
    private fun listenForSettings(messenger: BinaryMessenger) {
        MethodChannel(messenger, "return_assistant/settings").setMethodCallHandler { call, result ->
            if (call.method != "open") {
                result.notImplemented()
            } else {
                startActivity(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", packageName, null),
                    )
                )
                result.success(null)
            }
        }
    }

    // 화면이 닫히면 Dart가 그만 듣는다고 알리지 못해 여기서 멈춘다.
    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        connection?.stop()
        sound?.release()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean =
        shutterKeys?.take(event) == true || super.dispatchKeyEvent(event)

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        lateNotice?.answered(requestCode, grantResults)
    }

    // 매니페스트에 적으면 태블릿까지 막는다. 600dp는 안드로이드가 큰 화면을
    // 나누는 기준이다.
    private fun keepPhoneUpright(screen: Configuration) {
        requestedOrientation =
            if (screen.smallestScreenWidthDp < 600) {
                ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            } else {
                ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
            }
    }

    // 푸시를 누르면 구글이 `link`를 덧붙여 앱을 연다. 링크 자리에 옮기면
    // Flutter가 QR 링크와 똑같이 라우터에 넘긴다. 다른 앱도 붙일 수 있는
    // 값이라 어느 화면을 열지는 lib/app/landing.dart가 거른다.
    private fun openLikeLink(intent: Intent) {
        val link = intent.getStringExtra("link") ?: return
        if (intent.data == null) intent.data = Uri.parse(link)
    }
}
