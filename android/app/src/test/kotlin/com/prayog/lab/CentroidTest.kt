package com.prayog.lab

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import kotlin.math.PI

class CentroidTest {
    private fun frame(cx: Double, cy: Double, r: Double, stride: Int = 640, rotation: Int = 0): Blob {
        val w = 640; val h = 480
        val y = ByteBuffer.allocate(stride * h)
        val u = ByteBuffer.allocate(stride / 2 * h / 2)
        val v = ByteBuffer.allocate(stride / 2 * h / 2)
        for (j in 0 until h / 2) for (i in 0 until w / 2) {
            val dx = i * 2 + 0.5 - cx; val dy = j * 2 + 0.5 - cy
            val inside = dx * dx + dy * dy <= r * r
            y.put(j * 2 * stride + i * 2, (if (inside) 180 else 20).toByte())
            u.put(j * stride / 2 + i, (if (inside) 50 else 128).toByte())
            v.put(j * stride / 2 + i, (if (inside) 150 else 128).toByte())
        }
        return centroid(y, u, v, w, h, stride, stride / 2, 1, 50, 150, rotation)
    }

    @Test fun findsDisc() {
        val b = frame(200.0, 120.0, 14.0)
        assertEquals(200f, b.x, 0.5f)
        assertEquals(120f, b.y, 0.5f)
        assertEquals((PI * 14 * 14).toFloat(), b.area, (PI * 14 * 14 * 0.05).toFloat())
        assertEquals(180f, b.luma, 0.5f)
        assertTrue(b.conf > 0.9f)
    }

    @Test fun emptyFrame() = assertEquals(0f, frame(-100.0, -100.0, 14.0).conf, 0f)

    @Test fun paddedRows() = assertEquals(200f, frame(200.0, 120.0, 14.0, stride = 704).x, 0.5f)

    @Test fun rotationKeepsXHorizontal() {
        val b = frame(200.0, 120.0, 14.0, rotation = 90)
        assertEquals(359f, b.x, 0.5f)
        assertEquals(200f, b.y, 0.5f)
    }

    private fun patch(fill: (Int) -> Pair<Int, Int>): Pair<Int, Int>? {
        val stride = 320
        val u = ByteBuffer.allocate(stride * 240)
        val v = ByteBuffer.allocate(stride * 240)
        for (i in 0 until stride * 240) {
            val (a, b) = fill(i)
            u.put(i, a.toByte()); v.put(i, b.toByte())
        }
        return colourTarget(u, v, stride, 1, 160, 120)
    }

    @Test fun clearColourIsAccepted() = assertEquals(Pair(50, 150), patch { Pair(50, 150) })

    @Test fun greyIsNotABall() = assertNull(patch { Pair(128, 128) })

    @Test fun mixedColoursAreNotABall() = assertNull(patch { i -> if (i % 2 == 0) Pair(40, 200) else Pair(200, 40) })

    @Test fun tone() {
        assertEquals(440f, toneHz(0f), 0f)
        assertEquals(880f, toneHz(1f), 0.01f)
        assertEquals(220f, toneHz(-5f), 0.01f)
    }

    @Test fun crossingFiresOncePerPass() {
        val d = CrossingDetector()
        assertFalse(d.update(0.5f))
        assertFalse(d.update(0.03f))
        assertFalse(d.update(-0.03f))
        assertTrue(d.update(-0.5f))
        assertFalse(d.update(-0.4f))
        assertTrue(d.update(0.4f))
    }
}
