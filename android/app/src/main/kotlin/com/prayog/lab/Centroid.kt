package com.prayog.lab

import java.nio.ByteBuffer
import kotlin.math.PI
import kotlin.math.sqrt

data class Blob(val x: Float, val y: Float, val area: Float, val conf: Float, val luma: Float)

private const val MAX_DIST = 25f

/** Colour blob in a YUV420 frame. Output is in rotated (screen) pixels, so x is always horizontal. */
fun centroid(
    y: ByteBuffer, u: ByteBuffer, v: ByteBuffer, w: Int, h: Int, yStride: Int, uvStride: Int,
    uvPixelStride: Int, targetU: Int, targetV: Int, rotationDeg: Int,
): Blob {
    var sw = 0.0; var sx = 0.0; var sy = 0.0; var luma = 0L; var count = 0
    val cw = w / 2
    val ch = h / 2
    for (cy in 0 until ch) {
        for (cx in 0 until cw) {
            val l = y.get(cy * 2 * yStride + cx * 2).toInt() and 0xff
            val d = distance(u, v, cy * uvStride + cx * uvPixelStride, targetU, targetV)
            if (d > MAX_DIST || l <= 40) continue
            val weight = MAX_DIST - d + 0.001f
            sw += weight; sx += weight * cx; sy += weight * cy; luma += l; count++
        }
    }
    if (count < 12) return Blob(0f, 0f, 0f, 0f, 0f)
    val mx = sx / sw
    val my = sy / sw
    // Share of matched pixels close to the centre: low means scattered colour, not one ball.
    val limit = 2.25 * count / PI
    var near = 0
    for (cy in 0 until ch) {
        val dy = cy - my
        for (cx in 0 until cw) {
            val dx = cx - mx
            if (dx * dx + dy * dy > limit) continue
            if ((y.get(cy * 2 * yStride + cx * 2).toInt() and 0xff) <= 40) continue
            if (distance(u, v, cy * uvStride + cx * uvPixelStride, targetU, targetV) <= MAX_DIST) near++
        }
    }
    val bx = (mx * 2 + 0.5).toFloat()
    val by = (my * 2 + 0.5).toFloat()
    val (rx, ry) = when (rotationDeg) {
        90 -> (h - 1 - by) to bx
        180 -> (w - 1 - bx) to (h - 1 - by)
        270 -> by to (w - 1 - bx)
        else -> bx to by
    }
    return Blob(rx, ry, count * 4f, near.toFloat() / count, luma.toFloat() / count)
}

private fun distance(u: ByteBuffer, v: ByteBuffer, i: Int, tu: Int, tv: Int): Float {
    val du = (u.get(i).toInt() and 0xff) - tu
    val dv = (v.get(i).toInt() and 0xff) - tv
    return sqrt((du * du + dv * dv).toFloat())
}

/**
 * The colour (U, V) of the 20 x 20 chroma patch around ([cx], [cy]), or null if it is not one clear colour:
 * grey or white backgrounds and mixed patches are refused, so a failed calibration cannot ruin the old target.
 */
fun colourTarget(u: ByteBuffer, v: ByteBuffer, rowStride: Int, pixelStride: Int, cx: Int, cy: Int): Pair<Int, Int>? {
    var su = 0.0; var sv = 0.0; var suu = 0.0; var svv = 0.0; var n = 0
    for (y in cy - 10 until cy + 10) {
        for (x in cx - 10 until cx + 10) {
            val i = y * rowStride + x * pixelStride
            val a = (u.get(i).toInt() and 0xff).toDouble()
            val b = (v.get(i).toInt() and 0xff).toDouble()
            su += a; sv += b; suu += a * a; svv += b * b; n++
        }
    }
    val mu = su / n
    val mv = sv / n
    val sdU = sqrt(maxOf(suu / n - mu * mu, 0.0))
    val sdV = sqrt(maxOf(svv / n - mv * mv, 0.0))
    val saturation = sqrt((mu - 128) * (mu - 128) + (mv - 128) * (mv - 128))
    if (sdU > 12 || sdV > 12 || saturation < 20) return null
    return Pair(mu.toInt(), mv.toInt())
}
