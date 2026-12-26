package dev.roomtwin.scanner

import java.nio.FloatBuffer
import kotlin.math.abs

/** Area of a flat shape given as x and z pairs, in square metres. */
internal fun polygonArea(points: FloatBuffer): Double {
    val count = points.limit() / 2
    var doubled = 0.0
    for (i in 0 until count) {
        val next = (i + 1) % count
        val x1 = points[i * 2].toDouble()
        val z1 = points[i * 2 + 1].toDouble()
        val x2 = points[next * 2].toDouble()
        val z2 = points[next * 2 + 1].toDouble()
        doubled += x1 * z2 - x2 * z1
    }
    return abs(doubled) / 2
}
