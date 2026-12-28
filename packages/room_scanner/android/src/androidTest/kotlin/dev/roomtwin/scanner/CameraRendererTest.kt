package dev.roomtwin.scanner

import android.graphics.Color
import android.graphics.SurfaceTexture
import android.opengl.GLES20
import android.view.Surface
import java.nio.ByteBuffer
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Runs the real drawing on a real graphics chip, without ARCore. */
class CameraRendererTest {
    // Upright: 640 x 480, the sharp picture shows the middle 640 x 360.
    private val view = PictureView(
        middle = floatArrayOf(320f, 240f),
        rightEdge = floatArrayOf(320f, 160f),
        topEdge = floatArrayOf(100f, 240f),
        sharpOrigin = floatArrayOf(0f, 60f),
        sharpRight = floatArrayOf(640f, 60f),
        sharpDown = floatArrayOf(0f, 420f),
        imageWidth = 640,
        imageHeight = 480,
        focal = floatArrayOf(476f, 476f),
        principal = floatArrayOf(320f, 240f),
    )

    /** A picture in one colour, with unused bytes in every row. */
    private fun plain(y: Int, u: Int, v: Int, isPaired: Boolean): List<CameraRenderer.Plane> {
        fun plane(value: Int, columns: Int, rows: Int, step: Int): CameraRenderer.Plane {
            val stride = columns * step + 32
            // Cameras leave out the unused end of the last row.
            val size = stride * (rows - 1) + (columns - 1) * step + 1
            val bytes = ByteBuffer.allocateDirect(size)
            for (i in 0 until size) {
                val column = i % stride
                val isUsed = column < columns * step && column % step == 0
                bytes.put(i, (if (isUsed) value else 255).toByte())
            }
            return CameraRenderer.Plane(bytes, stride, step)
        }
        val step = if (isPaired) 2 else 1
        return listOf(
            plane(y, 640, 480, 1),
            plane(u, 320, 240, step),
            plane(v, 320, 240, step),
        )
    }

    private fun fillSharp(renderer: CameraRenderer, color: Int) {
        val texture = SurfaceTexture(renderer.cameraTexture).apply { setDefaultBufferSize(64, 36) }
        val arrived = CountDownLatch(1)
        texture.setOnFrameAvailableListener(
            { arrived.countDown() },
            android.os.Handler(android.os.Looper.getMainLooper()),
        )
        val surface = Surface(texture)
        val canvas = surface.lockCanvas(null)
        canvas.drawColor(color)
        surface.unlockCanvasAndPost(canvas)
        assertTrue(arrived.await(5, TimeUnit.SECONDS))
        texture.updateTexImage()
    }

    /** Red, green and blue at places from 0 to 1 across the middle of the screen. */
    private fun colours(renderer: CameraRenderer, vararg places: Float): List<List<Int>> {
        val (width, height) = 300 to 400
        val names = IntArray(2)
        GLES20.glGenTextures(1, names, 0)
        GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, names[0])
        GLES20.glTexImage2D(
            GLES20.GL_TEXTURE_2D, 0, GLES20.GL_RGBA, width, height, 0,
            GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, null,
        )
        GLES20.glGenFramebuffers(1, names, 1)
        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, names[1])
        GLES20.glFramebufferTexture2D(
            GLES20.GL_FRAMEBUFFER, GLES20.GL_COLOR_ATTACHMENT0,
            GLES20.GL_TEXTURE_2D, names[0], 0,
        )
        renderer.paint(view, width, height)
        assertEquals(GLES20.GL_NO_ERROR, GLES20.glGetError())
        return places.map {
            val pixel = ByteBuffer.allocateDirect(4)
            GLES20.glReadPixels(
                (it * (width - 1)).toInt(), height / 2, 1, 1,
                GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, pixel,
            )
            (0..2).map { i -> pixel.get(i).toInt() and 0xFF }
        }
    }

    private fun assertNear(expected: List<Int>, found: List<Int>) = expected.zip(found).forEach {
        assertEquals("$expected and $found", it.first.toDouble(), it.second.toDouble(), 12.0)
    }

    @Test
    fun theSmallPictureContinuesTheSharpOne() {
        for (isPaired in listOf(true, false)) {
            val renderer = CameraRenderer()
            fillSharp(renderer, Color.rgb(200, 30, 30))
            // Green, as brightness and two colours.
            renderer.use(640, 480, plain(y = 120, u = 90, v = 80, isPaired))
            val green = listOf(53, 167, 53)
            val red = listOf(200, 30, 30)
            val (left, inside, middle, right) = colours(renderer, 0.05f, 0.25f, 0.5f, 0.95f)
            assertNear(green, left)
            assertNear(red, inside)
            assertNear(red, middle)
            assertNear(green, right)
            renderer.release()
        }
    }

    @Test
    fun withoutASmallPictureNothingIsMissing() {
        val renderer = CameraRenderer()
        fillSharp(renderer, Color.rgb(20, 60, 180))
        assertNear(listOf(20, 60, 180), colours(renderer, 0.5f).single())
        renderer.release()
    }
}
