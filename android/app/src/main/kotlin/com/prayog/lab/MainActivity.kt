package com.prayog.lab

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.PowerManager
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class MainActivity : FlutterFragmentActivity() {
    private var tracker: BobTracker? = null
    private var permission: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val tracker = BobTracker(this, this, Feedback(this)).also { this.tracker = it }
        val field = FieldSensor(this)
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager

        flutterEngine.platformViewsController.registry.registerViewFactory(
            "prayog/preview",
            object : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
                override fun create(context: Context, viewId: Int, args: Any?): PlatformView = tracker.createView()
            })
        EventChannel(messenger, "prayog/bob").setStreamHandler(tracker)
        EventChannel(messenger, "prayog/field").setStreamHandler(field)
        EventChannel(messenger, "prayog/thermal").setStreamHandler(object : EventChannel.StreamHandler {
            private var listener: PowerManager.OnThermalStatusChangedListener? = null
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                listener = PowerManager.OnThermalStatusChangedListener { events.success(it) }
                    .also { power.addThermalStatusListener(mainExecutor, it) }
            }
            override fun onCancel(arguments: Any?) {
                listener?.let(power::removeThermalStatusListener)
            }
        })

        MethodChannel(messenger, "prayog/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "startRun" -> {
                    tracker.eyesFree = call.argument<Boolean>("eyesFree") == true
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    tracker.startRun()
                    result.success(null)
                }
                "stopRun" -> {
                    tracker.stopRun()
                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    result.success(null)
                }
                "voicePack" -> VoicePack.check(this, call.argument<String>("tag") ?: "hi-IN", result)
                "downloadVoicePack" -> VoicePack.download(this, call.argument<String>("tag") ?: "hi-IN", result)
                "dim" -> { setBrightness(call.argument<Boolean>("on") == true); result.success(null) }
                "calibrateColour" -> tracker.calibrateColour { ok -> result.success(ok) }
                "rawField" -> result.success(field.isRaw)
                "requestCamera" -> {
                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else {
                        permission = result
                        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), 7)
                    }
                }
                "writePdf" -> result.success(writeRecordPdf(this, call.argument("title")!!,
                    call.argument("sections")!!, call.argument("plot")!!, call.argument<Int>("plotAfter") ?: -1,
                    call.argument<String>("xLabel") ?: "", call.argument<String>("yLabel") ?: ""))
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7) {
            permission?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            permission = null
        }
    }

    private fun setBrightness(dim: Boolean) {
        val lp = window.attributes
        lp.screenBrightness = if (dim) 0.01f else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
        window.attributes = lp
    }

    override fun onPause() {
        setBrightness(false)
        tracker?.stopRun()
        super.onPause()
    }
}
