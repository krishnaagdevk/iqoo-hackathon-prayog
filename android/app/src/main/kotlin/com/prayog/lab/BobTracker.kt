package com.prayog.lab

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.os.Handler
import android.os.Looper
import android.util.Range
import android.view.View
import androidx.annotation.OptIn
import androidx.camera.camera2.interop.Camera2CameraControl
import androidx.camera.camera2.interop.Camera2Interop
import androidx.camera.camera2.interop.CaptureRequestOptions
import androidx.camera.camera2.interop.ExperimentalCamera2Interop
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.platform.PlatformView
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.min

/** Camera preview plus per-frame tracking. Only small numbers leave this class. */
@OptIn(ExperimentalCamera2Interop::class)
class BobTracker(private val context: Context, private val owner: LifecycleOwner, private val feedback: Feedback) :
    EventChannel.StreamHandler {
    @Volatile var sink: EventChannel.EventSink? = null
    @Volatile var eyesFree = false
    @Volatile var haptics = true
    @Volatile private var running = false
    @Volatile private var calibrate = false
    @Volatile private var targetU = 50
    @Volatile private var targetV = 150
    private var minX = 0f
    private var maxX = 0f
    private var camera: Camera? = null
    private val executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { sink = events }
    override fun onCancel(arguments: Any?) { sink = null }

    fun startRun() {
        running = true
        minX = Float.MAX_VALUE
        maxX = -Float.MAX_VALUE
        lock(true)
        if (eyesFree) feedback.start()
    }

    fun stopRun() {
        running = false
        lock(false)
        feedback.stop()
    }

    @Volatile private var calibrateDone: ((Boolean) -> Unit)? = null

    /** [done] is told, on the main thread, whether a clear colour was found and kept. */
    fun calibrateColour(done: (Boolean) -> Unit) {
        calibrateDone = done
        calibrate = true
    }

    private fun lock(on: Boolean) {
        camera?.let {
            Camera2CameraControl.from(it.cameraControl).setCaptureRequestOptions(CaptureRequestOptions.Builder()
                .setCaptureRequestOption(CaptureRequest.CONTROL_AE_LOCK, on)
                .setCaptureRequestOption(CaptureRequest.CONTROL_AWB_LOCK, on)
                .build())
        }
    }

    /** Highest fixed frame rate up to 60 that the back camera offers. */
    private fun fpsRange(): Range<Int>? {
        val manager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val back = manager.cameraIdList.firstOrNull {
            manager.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_BACK
        } ?: return null
        val ranges = manager.getCameraCharacteristics(back)
            .get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES) ?: return null
        return ranges.filter { it.upper <= 60 }.maxWithOrNull(compareBy<Range<Int>> { it.upper }.thenBy { it.lower })
    }

    fun createView(): PlatformView {
        val view = PreviewView(context).apply {
            implementationMode = PreviewView.ImplementationMode.COMPATIBLE
            scaleType = PreviewView.ScaleType.FIT_CENTER
        }
        val future = ProcessCameraProvider.getInstance(context)
        var provider: ProcessCameraProvider? = null
        future.addListener({
            val p = future.get()
            provider = p
            val size = ResolutionSelector.Builder().setResolutionStrategy(
                ResolutionStrategy(android.util.Size(640, 480), ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER)
            ).build()
            val previewBuilder = Preview.Builder().setResolutionSelector(size)
            val analysisBuilder = ImageAnalysis.Builder().setResolutionSelector(size)
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            fpsRange()?.let {
                Camera2Interop.Extender(analysisBuilder).setCaptureRequestOption(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, it)
                android.util.Log.i("Prayog", "camera fps range $it")
            }
            val preview = previewBuilder.build().also { it.surfaceProvider = view.surfaceProvider }
            val analysis = analysisBuilder.build().also { it.setAnalyzer(executor, ::analyse) }
            p.unbindAll()
            camera = p.bindToLifecycle(owner, CameraSelector.DEFAULT_BACK_CAMERA, preview, analysis)
        }, ContextCompat.getMainExecutor(context))

        return object : PlatformView {
            override fun getView(): View = view
            override fun dispose() {
                stopRun()
                provider?.unbindAll()
                camera = null
            }
        }
    }

    private fun analyse(image: ImageProxy) {
        image.use {
            val (y, u, v) = Triple(it.planes[0], it.planes[1], it.planes[2])
            if (calibrate) {
                calibrate = false
                val found = colourTarget(u.buffer, v.buffer, u.rowStride, u.pixelStride, it.width / 4, it.height / 4)
                if (found != null) {
                    targetU = found.first
                    targetV = found.second
                }
                val callback = calibrateDone
                calibrateDone = null
                if (callback != null) main.post { callback(found != null) }
            }
            val rotation = it.imageInfo.rotationDegrees
            val blob = centroid(y.buffer, u.buffer, v.buffer, it.width, it.height, y.rowStride, u.rowStride,
                u.pixelStride, targetU, targetV, rotation)
            val width = if (rotation % 180 == 0) it.width else it.height
            val t = it.imageInfo.timestamp / 1e9
            val visible = blob.conf >= 0.5f
            if (running && eyesFree) {
                if (visible) { minX = min(minX, blob.x); maxX = max(maxX, blob.x) }
                val centre = if (maxX >= minX) (maxX + minX) / 2 else width / 2f
                val amplitude = max((maxX - minX) / 2, 10f)
                feedback.update((blob.x - centre) / amplitude, visible, haptics)
            }
            val data = doubleArrayOf(t, blob.x.toDouble(), blob.y.toDouble(), blob.area.toDouble(),
                blob.conf.toDouble(), blob.luma.toDouble(), width.toDouble())
            main.post { sink?.success(data) }
        }
    }
}
