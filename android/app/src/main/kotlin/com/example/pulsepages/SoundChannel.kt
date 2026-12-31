package com.example.pulsepages

import android.app.Activity
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaPlayer
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.concurrent.thread

/**
 * Lets the user pick a song, reads it, and plays the sound of a video.
 * SoundService in the Flutter code is the other side.
 */
class SoundChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "pulsepages/sound")
    private var picking: MethodChannel.Result? = null
    private var player: MediaPlayer? = null

    init {
        channel.setMethodCallHandler(::onCall)
    }

    fun close() {
        channel.setMethodCallHandler(null)
        stop()
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickSong" -> pickSong(result)
            "readSong" -> readSong(
                call.argument<String>("uri")!!,
                call.argument<Number>("start")!!.toDouble(),
                call.argument<Number>("length")!!.toDouble(),
                result,
            )
            "play" -> play(
                call.argument<String>("path")!!,
                call.argument<Number>("start")!!.toDouble(),
                result,
            )
            "stop" -> {
                stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    // The user's own file picker needs no permission.
    private fun pickSong(result: MethodChannel.Result) {
        picking?.success(null)
        picking = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("audio/*")
        try {
            activity.startActivityForResult(intent, PICK_SONG)
        } catch (e: Exception) {
            picking = null
            result.error("picker", e.toString(), null)
        }
    }

    /** Returns false for the result of something else. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_SONG) return false
        val result = picking ?: return true
        picking = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return true
        }
        thread {
            try {
                val song = mapOf(
                    "uri" to uri.toString(),
                    "name" to nameOf(uri),
                    "duration" to open(uri) { _, format ->
                        format.getLong(MediaFormat.KEY_DURATION) / 1e6
                    },
                )
                activity.runOnUiThread { result.success(song) }
            } catch (e: Exception) {
                activity.runOnUiThread { result.error("song", e.toString(), null) }
            }
        }
        return true
    }

    private fun nameOf(uri: Uri): String {
        val columns = arrayOf(OpenableColumns.DISPLAY_NAME)
        activity.contentResolver.query(uri, columns, null, null, null)?.use {
            if (it.moveToFirst()) return it.getString(0).substringBeforeLast('.')
        }
        return "Your song"
    }

    private fun readSong(
        uri: String,
        start: Double,
        length: Double,
        result: MethodChannel.Result,
    ) {
        thread {
            try {
                val song = open(Uri.parse(uri)) { extractor, format ->
                    decode(extractor, format, start, length)
                }
                activity.runOnUiThread { result.success(song) }
            } catch (e: Exception) {
                activity.runOnUiThread { result.error("song", e.toString(), null) }
            }
        }
    }

    /** Opens the first audio track. */
    private fun <T> open(uri: Uri, read: (MediaExtractor, MediaFormat) -> T): T {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(activity, uri, null)
            for (track in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(track)
                if (format.getString(MediaFormat.KEY_MIME)!!.startsWith("audio/")) {
                    extractor.selectTrack(track)
                    return read(extractor, format)
                }
            }
            throw IllegalArgumentException("No audio in the file")
        } finally {
            extractor.release()
        }
    }

    /** Turns a part of an MP3, M4A or similar into 16-bit samples with one channel. */
    private fun decode(
        extractor: MediaExtractor,
        format: MediaFormat,
        start: Double,
        length: Double,
    ): Map<String, Any> {
        val startTime = (start * 1e6).toLong()
        val endTime = startTime + (length * 1e6).toLong()
        extractor.seekTo(startTime, MediaExtractor.SEEK_TO_CLOSEST_SYNC)

        val samples = ByteArrayOutputStream()
        var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        var isFloat = false
        val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        try {
            codec.configure(format, null, null, 0)
            codec.start()
            val info = MediaCodec.BufferInfo()
            var isAllRead = false
            while (true) {
                if (!isAllRead) {
                    val input = codec.dequeueInputBuffer(10_000)
                    if (input >= 0) {
                        val size = extractor.readSampleData(codec.getInputBuffer(input)!!, 0)
                        val time = extractor.sampleTime
                        isAllRead = size < 0 || time > endTime
                        if (isAllRead) {
                            codec.queueInputBuffer(
                                input, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                            )
                        } else {
                            codec.queueInputBuffer(input, 0, size, time, 0)
                            extractor.advance()
                        }
                    }
                }
                val output = codec.dequeueOutputBuffer(info, 10_000)
                if (output == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val decoded = codec.outputFormat
                    rate = decoded.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = decoded.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    isFloat = decoded.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                        decoded.getInteger(MediaFormat.KEY_PCM_ENCODING) ==
                        AudioFormat.ENCODING_PCM_FLOAT
                } else if (output >= 0) {
                    val buffer = codec.getOutputBuffer(output)!!
                    buffer.position(info.offset)
                    buffer.limit(info.offset + info.size)
                    samples.write(toOneChannel(buffer, channels, isFloat))
                    codec.releaseOutputBuffer(output, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                }
            }
            codec.stop()
        } finally {
            codec.release()
        }
        return mapOf("rate" to rate, "samples" to samples.toByteArray())
    }

    private fun toOneChannel(buffer: ByteBuffer, channels: Int, isFloat: Boolean): ByteArray {
        buffer.order(ByteOrder.nativeOrder())
        val count = buffer.remaining() / (if (isFloat) 4 else 2) / channels
        val result = ByteBuffer.allocate(count * 2).order(ByteOrder.LITTLE_ENDIAN)
        repeat(count) {
            var sum = 0f
            repeat(channels) {
                sum += if (isFloat) buffer.getFloat() * 32767 else buffer.getShort().toFloat()
            }
            result.putShort((sum / channels).toInt().coerceIn(-32768, 32767).toShort())
        }
        return result.array()
    }

    private fun play(path: String, start: Double, result: MethodChannel.Result) {
        stop()
        try {
            val next = MediaPlayer()
            player = next
            next.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
            next.setDataSource(path)
            next.prepare()
            if (start > 0) next.seekTo((start * 1000).toInt())
            next.start()
            result.success(null)
        } catch (e: Exception) {
            stop()
            result.error("play", e.toString(), null)
        }
    }

    fun stop() {
        player?.release()
        player = null
    }

    private companion object {
        const val PICK_SONG = 7301
    }
}
