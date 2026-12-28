package dev.roomtwin.scanner

import kotlin.math.atan
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** With the lens of a POCO X4 GT: 68 degrees along the long side. */
class PictureViewTest {
    // 640 x 480, of which the sharp picture shows the middle 640 x 360. Held
    // upright, right on the screen is up in the picture, and up is left.
    private fun upright(
        sharpTop: Float = 60f,
        sharpBottom: Float = 420f,
        principal: FloatArray = floatArrayOf(320f, 240f),
    ) = PictureView(
        middle = floatArrayOf(320f, 240f),
        rightEdge = floatArrayOf(320f, 160f),
        topEdge = floatArrayOf(100f, 240f),
        sharpOrigin = floatArrayOf(0f, sharpTop),
        sharpRight = floatArrayOf(640f, sharpTop),
        sharpDown = floatArrayOf(0f, sharpBottom),
        imageWidth = 640,
        imageHeight = 480,
        focal = floatArrayOf(476f, 476f),
        principal = principal,
    )

    private fun degrees(focal: Float) = Math.toDegrees(2.0 * atan(1.0 / focal))

    @Test
    fun theWiderPictureIsShown() {
        val view = upright()
        assertTrue(view.needsImage)
        // It was 35 degrees before, cut to the shape of the screen.
        assertEquals(53.5, degrees(view.focalX), 0.2)
        assertEquals(67.8, degrees(view.focalY), 0.2)
        // Three to four.
        assertEquals(0.75, (view.focalY / view.focalX).toDouble(), 1e-4)
    }

    @Test
    fun cornersOfTheScreenAreCornersOfThePicture() {
        // Bottom left, bottom right, top left, top right.
        assertArrayEquals(
            floatArrayOf(1f, 1f, 1f, 0f, 0f, 1f, 0f, 0f),
            upright().imageCorners(),
            1e-5f,
        )
        // The sharp picture ends before the left and right edge of the screen.
        assertArrayEquals(
            floatArrayOf(1f, 7 / 6f, 1f, -1 / 6f, 0f, 7 / 6f, 0f, -1 / 6f),
            upright().sharpCorners(),
            1e-5f,
        )
    }

    @Test
    fun aSharpPictureThatShowsMoreIsEnough() {
        val view = upright(sharpTop = -20f, sharpBottom = 500f)
        assertFalse(view.needsImage)
        assertArrayEquals(
            floatArrayOf(1f, 1f, 1f, 0f, 0f, 1f, 0f, 0f),
            view.sharpCorners(),
            1e-5f,
        )
        assertEquals(2 * 476f / 520f, view.focalX, 1e-4f)
    }

    @Test
    fun aLensThatIsMountedOffCentreIsKnown() {
        val view = upright(principal = floatArrayOf(330f, 236f))
        // The middle of the screen looks 4 pixels to the left of the lens axis,
        // and 10 pixels up.
        assertEquals(-4f / 476f, view.centreX, 1e-6f)
        assertEquals(10f / 476f, view.centreY, 1e-6f)
    }

    @Test
    fun aPhoneOnItsSideWorksToo() {
        val view = PictureView(
            middle = floatArrayOf(320f, 240f),
            rightEdge = floatArrayOf(600f, 240f),
            topEdge = floatArrayOf(320f, 100f),
            sharpOrigin = floatArrayOf(0f, 60f),
            sharpRight = floatArrayOf(640f, 60f),
            sharpDown = floatArrayOf(0f, 420f),
            imageWidth = 640,
            imageHeight = 480,
            focal = floatArrayOf(476f, 476f),
            principal = floatArrayOf(320f, 240f),
        )
        // Nothing is gained to the sides, so the sharp picture is enough.
        assertFalse(view.needsImage)
        assertEquals(16f / 9f, view.focalY / view.focalX, 1e-4f)
    }
}
