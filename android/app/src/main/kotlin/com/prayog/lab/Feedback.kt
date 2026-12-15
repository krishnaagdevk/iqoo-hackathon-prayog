package com.prayog.lab

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.VibrationEffect
import android.os.VibratorManager
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.pow
import kotlin.math.sin

/** 440 Hz at the centre, an octave up at the right, an octave down at the left. */
fun toneHz(xNorm: Float): Float = 440f * 2f.pow(xNorm.coerceIn(-1f, 1f))

/** Fires once each time the bob passes the centre. */
class CrossingDetector {
    private var side = 0
    fun update(xNorm: Float): Boolean {
        val now = if (xNorm > 0.05f) 1 else if (xNorm < -0.05f) -1 else return false
        val crossed = side != 0 && now != side
        side = now
        return crossed
    }
}

/** Tone and vibration driven straight from the camera thread. */
class Feedback(context: Context) {
    private val vibrator = (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
    private val crossing = CrossingDetector()
    @Volatile private var hz = 440f
    @Volatile private var gain = 0f
    @Volatile private var running = false
    private var worker: Thread? = null

    fun start() {
        if (running) return
        running = true
        worker = thread(name = "tone") {
            val rate = 48000
            val track = AudioTrack.Builder()
                .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
                .setAudioFormat(AudioFormat.Builder().setSampleRate(rate)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
                .setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY)
                .setBufferSizeInBytes(AudioTrack.getMinBufferSize(rate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT))
                .build()
            val buffer = ShortArray(240) // 5 ms
            var phase = 0.0
            var freq = 440.0
            var level = 0.0
            track.play()
            while (running) {
                for (i in buffer.indices) {
                    freq += (hz - freq) * 0.002 // ~10 ms smoothing, no clicks
                    level += (gain - level) * 0.002
                    phase += 2 * PI * freq / rate
                    buffer[i] = (sin(phase) * level * 12000).toInt().toShort()
                }
                track.write(buffer, 0, buffer.size)
            }
            track.stop()
            track.release()
        }
    }

    fun update(xNorm: Float, visible: Boolean, vibrate: Boolean) {
        if (!running) return
        gain = if (visible) 1f else 0f
        if (!visible) return
        hz = toneHz(xNorm)
        if (crossing.update(xNorm) && vibrate) {
            vibrator.vibrate(VibrationEffect.createOneShot(15, VibrationEffect.DEFAULT_AMPLITUDE))
        }
    }

    fun stop() {
        running = false
        gain = 0f
        worker?.join(200)
        worker = null
    }
}
