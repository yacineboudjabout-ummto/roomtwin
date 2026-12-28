package dev.roomtwin.scanner

import android.media.Image
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLContext
import android.opengl.EGLDisplay
import android.opengl.EGLSurface
import android.opengl.GLES11Ext
import android.opengl.GLES20
import android.view.Surface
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
    private val sharpPlaces = floats(0f, 0f, 0f, 0f, 0f, 0f, 0f, 0f)
    private val imagePlaces = floats(0f, 0f, 0f, 0f, 0f, 0f, 0f, 0f)

    /** Brightness and the two colours of the small picture. */
    private val imageTextures = IntArray(3)
    private val imageScales = FloatArray(3)
    private var hasImage = false
    private var scratch: ByteBuffer = ByteBuffer.allocateDirect(0)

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

        val names = IntArray(4)
        GLES20.glGenTextures(4, names, 0)
        cameraTexture = names[0]
        names.copyInto(imageTextures, startIndex = 1)
        makeSmooth(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, cameraTexture)
        imageTextures.forEach { makeSmooth(GLES20.GL_TEXTURE_2D, it) }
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
    }

    /** Lets go of the surface from [show]. */
    fun hide() {
        if (window == EGL14.EGL_NO_SURFACE) return
        use(hidden)
        EGL14.eglDestroySurface(display, window)
        window = EGL14.EGL_NO_SURFACE
    }

    /** Brightness or one colour of a picture. */
    class Plane(val buffer: ByteBuffer, val rowStride: Int, val pixelStride: Int)

    /** Takes over the small picture. [image] may be closed afterwards. */
    fun use(image: Image) = use(
        image.width,
        image.height,
        image.planes.map { Plane(it.buffer, it.rowStride, it.pixelStride) },
    )

    internal fun use(width: Int, height: Int, planes: List<Plane>) {
        GLES20.glPixelStorei(GLES20.GL_UNPACK_ALIGNMENT, 1)
        planes.forEachIndexed { index, plane ->
            val rows = if (index == 0) height else height / 2
            val columns = if (index == 0) width else width / 2
            // Colours often share their rows, so every second byte is another.
            val isPaired = plane.pixelStride == 2
            val format = if (isPaired) GLES20.GL_LUMINANCE_ALPHA else GLES20.GL_LUMINANCE
            val stored = plane.rowStride / plane.pixelStride
            // The last row is often cut short, and OpenGL would read past its end.
            val size = plane.rowStride * rows
            if (scratch.capacity() < size) scratch = ByteBuffer.allocateDirect(size)
            scratch.clear()
            plane.buffer.rewind()
            scratch.put(plane.buffer)
            scratch.rewind()
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, imageTextures[index])
            GLES20.glTexImage2D(
                GLES20.GL_TEXTURE_2D, 0, format, stored, rows, 0,
                format, GLES20.GL_UNSIGNED_BYTE, scratch,
            )
            imageScales[index] = columns.toFloat() / stored
        }
        hasImage = true
    }

    /** Draws what [view] shows. False when there is nothing to draw on. */
    fun draw(view: PictureView): Boolean {
        if (window == EGL14.EGL_NO_SURFACE) return false
        paint(view, width, height)
        // Fails when Flutter has just taken the surface back. A new one follows.
        return EGL14.eglSwapBuffers(display, window)
    }

    /** Fills the current surface. */
    internal fun paint(view: PictureView, width: Int, height: Int) {
        corners.rewind()
        sharpPlaces.replace(view.sharpCorners())
        imagePlaces.replace(view.imageCorners())
        GLES20.glViewport(0, 0, width, height)
        GLES20.glClearColor(0f, 0f, 0f, 1f)
        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT)
        GLES20.glUseProgram(program)
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, cameraTexture)
        uniform("sharp") { GLES20.glUniform1i(it, 0) }
        imageTextures.forEachIndexed { index, texture ->
            GLES20.glActiveTexture(GLES20.GL_TEXTURE1 + index)
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, texture)
            uniform("image$index") { GLES20.glUniform1i(it, 1 + index) }
        }
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
        uniform("scales") { GLES20.glUniform3fv(it, 1, imageScales, 0) }
        uniform("wide") { GLES20.glUniform1f(it, if (view.needsImage && hasImage) 1f else 0f) }
        for ((name, values) in listOf(
            "corner" to corners,
            "sharpPlace" to sharpPlaces,
            "imagePlace" to imagePlaces,
        )) {
            val place = GLES20.glGetAttribLocation(program, name)
            GLES20.glVertexAttribPointer(place, 2, GLES20.GL_FLOAT, false, 0, values)
            GLES20.glEnableVertexAttribArray(place)
        }
        GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
    }

    private inline fun uniform(name: String, set: (Int) -> Unit) =
        set(GLES20.glGetUniformLocation(program, name))

    fun release() {
        hide()
        GLES20.glDeleteProgram(program)
        GLES20.glDeleteTextures(1, intArrayOf(cameraTexture), 0)
        GLES20.glDeleteTextures(3, imageTextures, 0)
        EGL14.eglMakeCurrent(
            display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT,
        )
        EGL14.eglDestroySurface(display, hidden)
        EGL14.eglDestroyContext(display, context)
        // The display is shared with Flutter, so it stays open.
        EGL14.eglReleaseThread()
    }

    private fun makeSmooth(target: Int, texture: Int) {
        GLES20.glBindTexture(target, texture)
        for ((name, value) in listOf(
            GLES20.GL_TEXTURE_WRAP_S to GLES20.GL_CLAMP_TO_EDGE,
            GLES20.GL_TEXTURE_WRAP_T to GLES20.GL_CLAMP_TO_EDGE,
            GLES20.GL_TEXTURE_MIN_FILTER to GLES20.GL_LINEAR,
            GLES20.GL_TEXTURE_MAG_FILTER to GLES20.GL_LINEAR,
        )) {
            GLES20.glTexParameteri(target, name, value)
        }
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

    private fun FloatBuffer.replace(values: FloatArray) {
        rewind()
        put(values)
        rewind()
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
            attribute vec2 sharpPlace;
            attribute vec2 imagePlace;
            varying vec2 onSharp;
            varying vec2 onImage;
            void main() {
                gl_Position = vec4(corner, 0.0, 1.0);
                onSharp = sharpPlace;
                onImage = imagePlace;
            }
        """

        // The extension line must be the very first one. The colours are those
        // of JPEG, as Android defines them for camera pictures. The two pictures
        // melt into each other over a twentieth of their size.
        const val FRAGMENT_SHADER = "#extension GL_OES_EGL_image_external : require\n" + """
            precision highp float;
            uniform samplerExternalOES sharp;
            uniform sampler2D image0;
            uniform sampler2D image1;
            uniform sampler2D image2;
            uniform vec3 scales;
            uniform float wide;
            varying vec2 onSharp;
            varying vec2 onImage;

            vec3 small(vec2 at) {
                float y = texture2D(image0, vec2(at.x * scales.x, at.y)).r;
                float u = texture2D(image1, vec2(at.x * scales.y, at.y)).r - 0.5;
                float v = texture2D(image2, vec2(at.x * scales.z, at.y)).r - 0.5;
                return vec3(y + 1.402 * v, y - 0.344 * u - 0.714 * v, y + 1.772 * u);
            }

            void main() {
                vec3 color = texture2D(sharp, clamp(onSharp, 0.0, 1.0)).rgb;
                if (wide > 0.5) {
                    vec2 inside = min(onSharp, 1.0 - onSharp);
                    // An edge that both pictures share needs no melting.
                    vec2 shared = step(abs(onSharp - onImage), vec2(0.001));
                    inside = max(inside, shared);
                    float share = smoothstep(0.0, 0.05, min(inside.x, inside.y));
                    color = mix(small(onImage), color, share);
                }
                gl_FragColor = vec4(color, 1.0);
            }
        """
    }
}
