package com.example.kataglyphis_native_inference

import android.content.Context
import android.util.Log
import android.view.Surface
import io.flutter.view.TextureRegistry

internal class GStreamerController(
    private val context: Context,
    private val textureRegistry: TextureRegistry,
) {

    private var textureEntry: TextureRegistry.SurfaceTextureEntry? = null
    private var surface: Surface? = null
    // create() sets it on the platform thread; the pipeline commands read it on theirs.
    @Volatile
    private var nativeInitialized = false

    companion object {
        private const val TAG = "GStreamerController"
    }

    fun createTexture(width: Int, height: Int): Long {
        ensureNativeReady()
        releaseSurface()

        val entry = textureRegistry.createSurfaceTexture()
        entry.surfaceTexture().setDefaultBufferSize(width, height)
        val targetSurface = Surface(entry.surfaceTexture())

        val created = GStreamerNative.create(targetSurface, width, height)
        if (!created) {
            entry.release()
            targetSurface.release()
            throw IllegalStateException("Native GStreamer create() returned false")
        }

        textureEntry = entry
        surface = targetSurface
        return entry.id()
    }

    /** Numbers a new command, which ends the wait of the one that runs. */
    fun supersede(): Int = if (nativeInitialized) GStreamerNative.supersede() else 0

    fun setPipeline(pipeline: String, command: Int) {
        ensureNativeReady()
        val success = GStreamerNative.setPipeline(pipeline, command)
        if (!success) throw IllegalStateException("setPipeline failed")
    }

    fun play(command: Int) {
        ensureNativeReady()
        if (!GStreamerNative.play(command)) throw IllegalStateException("play failed")
    }

    fun pause(command: Int) {
        ensureNativeReady()
        if (!GStreamerNative.pause(command)) throw IllegalStateException("pause failed")
    }

    /** Why the pipeline gives no more pictures, or null while it does. */
    fun failure(silentMs: Int): String? =
        if (nativeInitialized) GStreamerNative.failure(silentMs) else "no pipeline"

    fun stop() {
        if (!nativeInitialized) return
        if (!GStreamerNative.stop()) throw IllegalStateException("stop failed")
    }

    fun setColor(r: Int, g: Int, b: Int) {
        ensureNativeReady()
        if (!GStreamerNative.setColor(r, g, b)) throw IllegalStateException("setColor failed")
    }

    /** The newest frame of the pipeline's `appsink name=frames` as width, height and packed RGBA; null without one. */
    fun latestFrame(): Map<String, Any>? {
        if (!nativeInitialized) return null
        val dims = IntArray(2)
        val rgba = GStreamerNative.latestFrame(dims) ?: return null
        return mapOf("width" to dims[0], "height" to dims[1], "rgba" to rgba)
    }

    /**
     * The `.onnx` the APK ships under `assets/models/`, with its LICENSE and NOTICE, copied to the files directory;
     * ORT needs a file path. A copy newer than the APK's install stays; it is written beside and renamed, so a killed
     * copy never leaves half a model. Null when the APK ships no model.
     */
    fun detectorModel(): String? {
        val names = context.assets.list("models").orEmpty()
        val onnx = names.firstOrNull { it.endsWith(".onnx") } ?: return null
        val installed = context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime
        val dir = java.io.File(context.filesDir, "models").apply { mkdirs() }
        for (name in names) {
            val target = java.io.File(dir, name)
            if (target.isFile && target.lastModified() > installed) continue
            val part = java.io.File(dir, "$name.part")
            context.assets.open("models/$name").use { input -> part.outputStream().use { input.copyTo(it) } }
            if (!part.renameTo(target)) throw IllegalStateException("could not move $part to $target")
        }
        return java.io.File(dir, onnx).absolutePath
    }

    fun dispose() {
        runCatching {
            if (nativeInitialized) {
                // The platform thread runs this: a start that still waits for its camera must not hold it up.
                GStreamerNative.supersede()
                GStreamerNative.stop()
                GStreamerNative.dispose()
            }
        }
        nativeInitialized = false
        releaseSurface()
    }

    @Synchronized
    private fun ensureNativeReady() {
        if (nativeInitialized) return
        GStreamerNative.ensureLoaded()
        
        // First: it gives androidmedia the context and class loader for the camera APIs.
        try {
            org.freedesktop.gstreamer.GStreamer.init(context.applicationContext)
            Log.i(TAG, "GStreamer.init() completed successfully")
        } catch (e: Exception) {
            Log.e(TAG, "GStreamer.init() failed: ${e.message}", e)
            // Continue anyway - the native init might still work for basic functionality
        }
        
        GStreamerNative.init(context.applicationContext)
        nativeInitialized = true
    }

    private fun releaseSurface() {
        surface?.release()
        surface = null
        textureEntry?.release()
        textureEntry = null
    }
}

internal object GStreamerNative {
    private const val LIB_NAME = "kataglyphis_native_inference"
    private val loadResult = kotlin.runCatching { System.loadLibrary(LIB_NAME) }

    fun ensureLoaded() {
        loadResult.getOrThrow()
    }

    external fun init(context: Context)
    external fun create(surface: Surface, width: Int, height: Int): Boolean
    external fun supersede(): Int
    external fun setPipeline(pipeline: String, command: Int): Boolean
    external fun getLastError(): String
    external fun diagnose(): String
    external fun play(command: Int): Boolean
    external fun pause(command: Int): Boolean
    external fun failure(silentMs: Int): String?
    external fun stop(): Boolean
    external fun setColor(r: Int, g: Int, b: Int): Boolean
    external fun latestFrame(dims: IntArray): ByteArray?
    external fun dispose()
}
