package com.togetherapp.together

import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Rect
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val executor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "together/time_capsule_video",
        ).setMethodCallHandler { call, result ->
            if (call.method != "encodeFrames") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val frames = call.argument<List<String>>("frames") ?: emptyList()
            val output = call.argument<String>("outputPath")
            val width = call.argument<Int>("width") ?: 1080
            val height = call.argument<Int>("height") ?: 1920
            val fps = call.argument<Int>("fps") ?: 30
            val seconds = call.argument<Int>("secondsPerFrame") ?: 2
            if (frames.isEmpty() || output == null) {
                result.error("invalid_arguments", "Missing frames or output path", null)
                return@setMethodCallHandler
            }
            executor.execute {
                try {
                    TimeCapsuleVideoEncoder.encode(frames, output, width, height, fps, seconds)
                    Handler(Looper.getMainLooper()).post { result.success(output) }
                } catch (error: Throwable) {
                    Handler(Looper.getMainLooper()).post {
                        result.error("video_encoding_failed", error.message, null)
                    }
                }
            }
        }
    }
}

private object TimeCapsuleVideoEncoder {
    fun encode(
        framePaths: List<String>,
        outputPath: String,
        width: Int,
        height: Int,
        fps: Int,
        secondsPerFrame: Int,
    ) {
        File(outputPath).delete()
        val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, width, height).apply {
            setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
            setInteger(MediaFormat.KEY_BIT_RATE, 4_000_000)
            setInteger(MediaFormat.KEY_FRAME_RATE, fps)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        }
        val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        val surface = codec.createInputSurface()
        codec.start()
        val muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        val info = MediaCodec.BufferInfo()
        var trackIndex = -1
        var muxerStarted = false
        val repeats = maxOf(1, fps * secondsPerFrame)

        fun drain(end: Boolean) {
            if (end) codec.signalEndOfInputStream()
            var waiting = true
            while (waiting) {
                val outputIndex = codec.dequeueOutputBuffer(info, if (end) 10_000 else 0)
                when {
                    outputIndex == MediaCodec.INFO_TRY_AGAIN_LATER -> waiting = end
                    outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        trackIndex = muxer.addTrack(codec.outputFormat)
                        muxer.start()
                        muxerStarted = true
                    }
                    outputIndex >= 0 -> {
                        val buffer = codec.getOutputBuffer(outputIndex)
                        if (buffer != null && info.size > 0 && muxerStarted) {
                            buffer.position(info.offset)
                            buffer.limit(info.offset + info.size)
                            muxer.writeSampleData(trackIndex, buffer, info)
                        }
                        val eos = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                        codec.releaseOutputBuffer(outputIndex, false)
                        if (eos) waiting = false
                        else if (!end) waiting = false
                    }
                }
            }
        }

        try {
            framePaths.forEach { path ->
                val bitmap = BitmapFactory.decodeFile(path)
                    ?: throw IllegalStateException("Could not decode frame")
                repeat(repeats) {
                    val canvas = surface.lockCanvas(null)
                    try {
                        canvas.drawColor(Color.BLACK)
                        canvas.drawBitmap(bitmap, null, Rect(0, 0, width, height), null)
                    } finally {
                        surface.unlockCanvasAndPost(canvas)
                    }
                    drain(false)
                    Thread.sleep((1000L / fps).coerceAtLeast(1))
                }
                bitmap.recycle()
            }
            drain(true)
        } finally {
            try { codec.stop() } catch (_: Throwable) {}
            codec.release()
            surface.release()
            if (muxerStarted) muxer.stop()
            muxer.release()
        }
    }
}
