package com.prayog.lab

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel

/** Magnetometer (raw if the phone has it) plus accelerometer: [t, bx, by, bz, ax, ay, az]. */
class FieldSensor(context: Context) : SensorEventListener, EventChannel.StreamHandler {
    private val manager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val raw = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD_UNCALIBRATED)
    private val magnet = raw ?: manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
    private val accel = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private val gravity = FloatArray(3)
    private var sink: EventChannel.EventSink? = null
    val isRaw get() = raw != null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        magnet?.let { manager.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME) }
        accel?.let { manager.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME) }
    }

    override fun onCancel(arguments: Any?) {
        manager.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(e: SensorEvent) {
        if (e.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            e.values.copyInto(gravity, 0, 0, 3)
            if (magnet != null) return
        }
        val m = if (e.sensor.type == Sensor.TYPE_ACCELEROMETER) floatArrayOf(0f, 0f, 0f) else e.values
        sink?.success(doubleArrayOf(e.timestamp / 1e9, m[0].toDouble(), m[1].toDouble(), m[2].toDouble(),
            gravity[0].toDouble(), gravity[1].toDouble(), gravity[2].toDouble()))
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
