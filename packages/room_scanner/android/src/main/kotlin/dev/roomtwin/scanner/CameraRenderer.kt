package dev.roomtwin.scanner

import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLContext
import android.opengl.EGLDisplay
import android.opengl.EGLSurface
import android.opengl.GLES11Ext
import android.opengl.GLES20
import android.view.Surface
import com.google.ar.core.Coordinates2d
import com.google.ar.core.Frame
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer

/**
 * Draws the camera picture. Every call must come from the same thread.
 *
 * ARCore needs an OpenGL context even when nothing is on screen, so a tiny
 * hidden surface stands in until there is a real one.
 */
internal class CameraRenderer {
    private val display: EGLDisplay = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
    private val config: EGLConfig
    private val context: EGLContext
    private val hidden: EGLSurface
    private var window: EGLSurface = EGL14.EGL_NO_SURFACE
    private var width = 0
    private var height = 0

    private val program: Int
    private val corners = floats(-1f, -1f, 1f, -1f, -1f, 1f, 1f, 1f)
    private val picture = floats(0f, 0f, 0f, 0f, 0f, 0f, 0f, 0f)
    private var isPicturePlaced = false

    /** ARCore puts the camera picture here. */
    val cameraTexture: Int

    init {
        val version = IntArray(2)
        check(EGL14.eglInitialize(display, version, 0, version, 1)) { eglProblem("start") }
        val configs = arrayOfNulls<EGLConfig>(1)
        val found = IntArray(1)
        val wanted = intArrayOf(
            EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT,
            EGL14.EGL_SURFACE_TYPE, EGL14.EGL_WINDOW_BIT or EGL14.EGL_PBUFFER_BIT,
            EGL14.EGL_RED_SIZE, 8,
            EGL14.EGL_GREEN_SIZE, 8,
            EGL14.EGL_BLUE_SIZE, 8,
            EGL14.EGL_ALPHA_SIZE, 8,
            EGL14.EGL_NONE,
        )
        EGL14.eglChooseConfig(display, wanted, 0, configs, 0, 1, found, 0)
        config = checkNotNull(configs[0]) { eglProblem("choose a format") }
        context = EGL14.eglCreateContext(
            display,
            config,
            EGL14.EGL_NO_CONTEXT,
            intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE),
            0,
        )
        check(context != EGL14.EGL_NO_CONTEXT) { eglProblem("create a context") }
        hidden = EGL14.eglCreatePbufferSurface(
            display,
            config,
            intArrayOf(EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE),
            0,
        )
        use(hidden)

        val names = IntArray(1)
        GLES20.glGenTextures(1, names, 0)
        cameraTexture = names[0]
        val target = GLES11Ext.GL_TEXTURE_EXTERNAL_OES
        GLES20.glBindTexture(target, cameraTexture)
        GLES20.glTexParameteri(target, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
        GLES20.glTexParameteri(target, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
        GLES20.glTexParameteri(target, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
        GLES20.glTexParameteri(target, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
        program = link(VERTEX_SHADER, FRAGMENT_SHADER)
    }

    /** Draws to [surface] from now on. */
    fun show(surface: Surface, width: Int, height: Int) {
        hide()
        window = EGL14.eglCreateWindowSurface(
            display, config, surface, intArrayOf(EGL14.EGL_NONE), 0,
        )
        check(window != EGL14.EGL_NO_SURFACE) { eglProblem("use the screen") }
        use(window)
        this.width = width
        this.height = height
        isPicturePlaced = false
    }

    /** Lets go of the surface from [show]. */
    fun hide() {
        if (window == EGL14.EGL_NO_SURFACE) return
        use(hidden)
        EGL14.eglDestroySurface(display, window)
        window = EGL14.EGL_NO_SURFACE
    }

    /** Draws the picture of [frame]. False when there is nothing to draw on. */
    fun draw(frame: Frame): Boolean {
        if (window == EGL14.EGL_NO_SURFACE) return false
        if (!isPicturePlaced || frame.hasDisplayGeometryChanged()) {
            corners.rewind()
            picture.rewind()
            frame.transformCoordinates2d(
                Coordinates2d.OPENGL_NORMALIZED_DEVICE_COORDINATES,
                corners,
                Coordinates2d.TEXTURE_NORMALIZED,
                picture,
            )
            isPicturePlaced = true
        }
        corners.rewind()
        picture.rewind()
        GLES20.glViewport(0, 0, width, height)
        GLES20.glClearColor(0f, 0f, 0f, 1f)
        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT)
        GLES20.glUseProgram(program)
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, cameraTexture)
        val corner = GLES20.glGetAttribLocation(program, "corner")
        val place = GLES20.glGetAttribLocation(program, "place")
        GLES20.glVertexAttribPointer(corner, 2, GLES20.GL_FLOAT, false, 0, corners)
        GLES20.glVertexAttribPointer(place, 2, GLES20.GL_FLOAT, false, 0, picture)
        GLES20.glEnableVertexAttribArray(corner)
        GLES20.glEnableVertexAttribArray(place)
        GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
        // Fails when Flutter has just taken the surface back. A new one follows.
        return EGL14.eglSwapBuffers(display, window)
    }

    fun release() {
        hide()
        GLES20.glDeleteProgram(program)
        GLES20.glDeleteTextures(1, intArrayOf(cameraTexture), 0)
        EGL14.eglMakeCurrent(
            display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT,
        )
        EGL14.eglDestroySurface(display, hidden)
        EGL14.eglDestroyContext(display, context)
        // The display is shared with Flutter, so it stays open.
        EGL14.eglReleaseThread()
    }

    private fun use(surface: EGLSurface) {
        check(EGL14.eglMakeCurrent(display, surface, surface, context)) { eglProblem("draw") }
    }

    private fun eglProblem(what: String) =
        "OpenGL could not $what: 0x${Integer.toHexString(EGL14.eglGetError())}"

    private fun link(vertex: String, fragment: String): Int {
        val program = GLES20.glCreateProgram()
        for ((type, source) in listOf(
            GLES20.GL_VERTEX_SHADER to vertex,
            GLES20.GL_FRAGMENT_SHADER to fragment,
        )) {
            val shader = GLES20.glCreateShader(type)
            GLES20.glShaderSource(shader, source)
            GLES20.glCompileShader(shader)
            GLES20.glAttachShader(program, shader)
            GLES20.glDeleteShader(shader)
        }
        GLES20.glLinkProgram(program)
        val linked = IntArray(1)
        GLES20.glGetProgramiv(program, GLES20.GL_LINK_STATUS, linked, 0)
        check(linked[0] == GLES20.GL_TRUE) {
            "The camera shader does not work here: ${GLES20.glGetProgramInfoLog(program)}"
        }
        return program
    }

    private fun floats(vararg values: Float): FloatBuffer =
        ByteBuffer.allocateDirect(values.size * 4)
            .order(ByteOrder.nativeOrder())
            .asFloatBuffer()
            .apply {
                put(values)
                rewind()
            }

    private companion object {
        const val VERTEX_SHADER = """
            attribute vec2 corner;
            attribute vec2 place;
            varying vec2 at;
            void main() {
                gl_Position = vec4(corner, 0.0, 1.0);
                at = place;
            }
        """

        // The extension line must be the very first one.
        const val FRAGMENT_SHADER = "#extension GL_OES_EGL_image_external : require\n" + """
            precision mediump float;
            uniform samplerExternalOES camera;
            varying vec2 at;
            void main() {
                gl_FragColor = vec4(texture2D(camera, at).rgb, 1.0);
            }
        """
    }
}
