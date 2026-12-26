package dev.roomtwin.scanner

import java.nio.FloatBuffer
import org.junit.Assert.assertEquals
import org.junit.Test

class PlaneAreaTest {
    private fun area(vararg points: Float) = polygonArea(FloatBuffer.wrap(points))

    @Test
    fun `a rectangle has the same area in both directions`() {
        assertEquals(6.0, area(1f, 1f, 4f, 1f, 4f, 3f, 1f, 3f), 1e-9)
        assertEquals(6.0, area(1f, 3f, 4f, 3f, 4f, 1f, 1f, 1f), 1e-9)
    }

    @Test
    fun `a shape that is not known yet has no area`() {
        assertEquals(0.0, area(), 0.0)
        assertEquals(0.0, area(1f, 1f, 2f, 2f), 1e-9)
    }
}
