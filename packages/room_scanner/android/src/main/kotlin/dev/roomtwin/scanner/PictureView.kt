package dev.roomtwin.scanner

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/**
 * Where the screen shows what.
 *
 * ARCore gives two pictures of the same moment. The sharp one for the screen is
 * cut to 16:9 on most phones. The one for computers is small, but on many phones
 * it shows more to the sides. The screen shows whichever is wider, and the sharp
 * one wherever it has something to show.
 *
 * All places are pixels of the small picture, as x and y pairs.
 */
internal class PictureView(
    /** Where the middle of the screen, its right edge and its top edge are. */
    middle: FloatArray,
    rightEdge: FloatArray,
    topEdge: FloatArray,
    /** Where (0, 0), (1, 0) and (0, 1) of the sharp picture are. */
    private val sharpOrigin: FloatArray,
    private val sharpRight: FloatArray,
    private val sharpDown: FloatArray,
    private val imageWidth: Int,
    private val imageHeight: Int,
    /** Of the small picture, in its pixels. */
    focal: FloatArray,
    principal: FloatArray,
) {
    // Phones are held at right angles to their camera, so each direction on the
    // screen is one side of the picture.
    private val right = side(middle, rightEdge)
    private val up = side(middle, topEdge)

    private val image = Box(floatArrayOf(0f, 0f, imageWidth.toFloat(), imageHeight.toFloat()))
    private val sharp = Box(
        floatArrayOf(
            min(sharpOrigin[0], min(sharpRight[0], sharpDown[0])),
            min(sharpOrigin[1], min(sharpRight[1], sharpDown[1])),
            max(sharpOrigin[0], max(sharpRight[0], sharpDown[0])),
            max(sharpOrigin[1], max(sharpRight[1], sharpDown[1])),
        ),
    )
    private val shown = if (image.along(right) > sharp.along(right) + 1f) image else sharp

    /** The sharp picture does not reach the edges of the screen. */
    val needsImage: Boolean = shown === image

    /** Half of the view is `1 / focal` wide and high, one metre away. */
    val focalX: Float = 2f * abs(focal[0] * right[0] + focal[1] * right[1]) / shown.along(right)
    val focalY: Float = 2f * abs(focal[0] * up[0] + focal[1] * up[1]) / shown.along(up)

    /** Where the middle of the view is, one metre in front of the camera. */
    val centreX: Float = offCentre(right, principal, focal)
    val centreY: Float = offCentre(up, principal, focal)

    /** The corners of the screen: bottom left, bottom right, top left, top right. */
    private val corners = listOf(-1f to -1f, 1f to -1f, -1f to 1f, 1f to 1f).map { (x, y) ->
        val halfRight = shown.along(right) / 2f * x
        val halfUp = shown.along(up) / 2f * y
        floatArrayOf(
            shown.middle[0] + right[0] * halfRight + up[0] * halfUp,
            shown.middle[1] + right[1] * halfRight + up[1] * halfUp,
        )
    }

    /** From 0 to 1 over the small picture, for each corner of the screen. */
    fun imageCorners(): FloatArray =
        corners.flatMap { listOf(it[0] / imageWidth, it[1] / imageHeight) }.toFloatArray()

    /** The same for the sharp picture. Beyond 0 and 1 it shows nothing. */
    fun sharpCorners(): FloatArray = corners.flatMap { at ->
        val x = at[0] - sharpOrigin[0]
        val y = at[1] - sharpOrigin[1]
        val a = sharpRight[0] - sharpOrigin[0]
        val b = sharpDown[0] - sharpOrigin[0]
        val c = sharpRight[1] - sharpOrigin[1]
        val d = sharpDown[1] - sharpOrigin[1]
        val size = a * d - b * c
        listOf((x * d - y * b) / size, (y * a - x * c) / size)
    }.toFloatArray()

    private fun offCentre(way: FloatArray, principal: FloatArray, focal: FloatArray): Float {
        val away = (shown.middle[0] - principal[0]) * way[0] +
            (shown.middle[1] - principal[1]) * way[1]
        return away / abs(focal[0] * way[0] + focal[1] * way[1])
    }

    private class Box(private val edges: FloatArray) {
        val middle = floatArrayOf((edges[0] + edges[2]) / 2f, (edges[1] + edges[3]) / 2f)

        fun along(way: FloatArray): Float =
            abs(way[0]) * (edges[2] - edges[0]) + abs(way[1]) * (edges[3] - edges[1])
    }

    private companion object {
        /** The side of the picture that is nearest to this direction, length 1. */
        fun side(from: FloatArray, to: FloatArray): FloatArray {
            val x = to[0] - from[0]
            val y = to[1] - from[1]
            return if (abs(x) > abs(y)) {
                floatArrayOf(if (x > 0) 1f else -1f, 0f)
            } else {
                floatArrayOf(0f, if (y > 0) 1f else -1f)
            }
        }
    }
}
