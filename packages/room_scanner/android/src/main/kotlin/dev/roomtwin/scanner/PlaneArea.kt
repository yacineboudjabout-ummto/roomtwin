package dev.roomtwin.scanner

import com.google.ar.core.Plane
import java.nio.FloatBuffer
import kotlin.math.abs
import kotlin.math.hypot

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

/**
 * The two ends of an upright surface that are furthest apart on the floor. Null
 * while its shape is not known.
 */
internal fun seenFromAbove(plane: Plane): UprightMessage? {
    val shape = plane.polygon
    val pose = plane.centerPose
    val points = List(shape.limit() / 2) { i ->
        val at = pose.transformPoint(floatArrayOf(shape[i * 2], 0f, shape[i * 2 + 1]))
        at[0].toDouble() to at[2].toDouble()
    }
    return furthestApart(points)
}

internal fun furthestApart(points: List<Pair<Double, Double>>): UprightMessage? {
    var best: UprightMessage? = null
    var length = 0.0
    for ((i, a) in points.withIndex()) {
        for (b in points.drop(i + 1)) {
            val apart = hypot(b.first - a.first, b.second - a.second)
            if (apart > length) {
                length = apart
                best = UprightMessage(a.first, a.second, b.first, b.second)
            }
        }
    }
    return best
}
