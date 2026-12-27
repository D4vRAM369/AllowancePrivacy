package dev.d4vram.allowanceenhanced

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaDataSource
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import kotlin.concurrent.thread

/**
 * Voice notes without files: the recorder writes into a pipe we read in memory,
 * the result is sealed with a Keystore key and playback reads from memory.
 */
class VoiceBridge(
    messenger: BinaryMessenger,
    private val activity: Activity? = null
) : MethodChannel.MethodCallHandler {
    companion object {
        private const val CHANNEL = "allowance_privacy/voice"
        private const val REQUEST = 47203
        private const val ALIAS = "allowance_privacy_voice_v1"
        private const val IV_BYTES = 12
        private const val MAX_BYTES = 512 * 1024
        // Dart stops at 60 s; this only guards against a stuck UI.
        private const val MAX_MS = 65_000
    }

    private class Recording(val recorder: MediaRecorder, val audio: ByteArrayOutputStream, val reader: Thread, val startedAt: Long)

    private val channel = MethodChannel(messenger, CHANNEL)
    private val main = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()
    private var permission: MethodChannel.Result? = null
    private var recording: Recording? = null
    private var player: MediaPlayer? = null
    private var playing: MethodChannel.Result? = null
    // Changes on every stop, so a note still being decrypted does not start afterwards.
    private var generation = 0
    private var detached = false

    init { channel.setMethodCallHandler(this) }

    fun detach() {
        detached = true
        channel.setMethodCallHandler(null)
        discardRecording()
        endPlayback()
        permission = null
        io.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 23) {
            result.error("unsupported", "Las notas de voz requieren Android 6 o posterior.", null)
            return
        }
        try {
            when (call.method) {
                "requestPermission" -> requestPermission(result)
                "start" -> { startRecording(); result.success(null) }
                "stop" -> stopRecording(result)
                "cancel" -> { discardRecording(); result.success(null) }
                "play" -> {
                    val sealed = call.argument<ByteArray>("bytes")!!
                    val from = call.argument<Int>("from") ?: 0
                    endPlayback()
                    val request = generation
                    work(result, { unseal(sealed) }) {
                        if (request == generation) play(it, from, result) else {
                            it.fill(0)
                            result.success(null)
                        }
                    }
                }
                "pause" -> { player?.pause(); result.success(null) }
                "resume" -> { player?.start(); result.success(null) }
                "seek" -> { player?.seekTo(call.argument<Int>("ms")!!); result.success(null) }
                "progress" -> result.success(player?.let { mapOf("ms" to it.currentPosition, "total" to it.duration) })
                "stopPlayback" -> { endPlayback(); result.success(null) }
                "seal" -> {
                    val plain = call.argument<ByteArray>("bytes")!!
                    work(result, { seal(plain) }) { result.success(it) }
                }
                "unseal" -> {
                    val sealed = call.argument<ByteArray>("bytes")!!
                    work(result, { unseal(sealed) }) { result.success(it) }
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            fail(result)
        }
    }

    private fun fail(result: MethodChannel.Result) =
        result.error("voice_failed", "No se pudo completar la operación de audio.", null)

    /** Keystore work off the main thread; [done] back on it. */
    private fun <T> work(result: MethodChannel.Result, action: () -> T, done: (T) -> Unit) {
        io.execute {
            val value = runCatching(action)
            main.post {
                if (!detached) {
                    try { done(value.getOrThrow()) } catch (e: Exception) { fail(result) }
                }
            }
        }
    }

    @RequiresApi(23)
    private fun requestPermission(result: MethodChannel.Result) {
        val host = activity ?: throw IllegalStateException()
        if (host.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }
        check(permission == null)
        permission = result
        host.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST)
    }

    fun onPermissionResult(requestCode: Int, grants: IntArray) {
        if (requestCode != REQUEST) return
        permission?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permission = null
    }

    private fun startRecording() {
        endPlayback()
        discardRecording()
        val (read, write) = ParcelFileDescriptor.createPipe()
        @Suppress("DEPRECATION")
        val recorder = MediaRecorder()
        try {
            recorder.setAudioSource(MediaRecorder.AudioSource.MIC)
            // ADTS is a plain stream of frames, so it can go through a pipe (MP4 cannot).
            recorder.setOutputFormat(MediaRecorder.OutputFormat.AAC_ADTS)
            recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            recorder.setAudioChannels(1)
            recorder.setAudioSamplingRate(16_000)
            recorder.setAudioEncodingBitRate(24_000)
            recorder.setMaxDuration(MAX_MS)
            recorder.setOutputFile(write.fileDescriptor)
            recorder.prepare()
            recorder.start()
        } catch (e: Exception) {
            recorder.release()
            read.close()
            write.close()
            throw e
        }
        // The recorder owns its duplicate; closing ours lets the reader see the end.
        write.close()
        val audio = ByteArrayOutputStream()
        val reader = thread(name = "voice-note") {
            runCatching {
                ParcelFileDescriptor.AutoCloseInputStream(read).use { input ->
                    val block = ByteArray(4096)
                    while (true) {
                        val n = input.read(block)
                        if (n < 0) break
                        if (audio.size() + n <= MAX_BYTES) audio.write(block, 0, n)
                    }
                }
            }
        }
        recording = Recording(recorder, audio, reader, SystemClock.elapsedRealtime())
    }

    @RequiresApi(23)
    private fun stopRecording(result: MethodChannel.Result) {
        val current = recording ?: throw IllegalStateException()
        recording = null
        val ms = (SystemClock.elapsedRealtime() - current.startedAt).toInt().coerceIn(1, MAX_MS)
        // Throws when no frame was captured; the empty buffer already tells us.
        runCatching { current.recorder.stop() }
        current.recorder.release()
        work(result, {
            current.reader.join(3000)
            check(!current.reader.isAlive)
            val plain = current.audio.toByteArray()
            if (plain.size < 7) null else try {
                mapOf("sealed" to seal(plain), "ms" to ms)
            } finally { plain.fill(0) }
        }) { result.success(it) }
    }

    private fun discardRecording() {
        val current = recording ?: return
        recording = null
        runCatching { current.recorder.stop() }
        current.recorder.release()
    }

    @RequiresApi(23)
    private fun play(audio: ByteArray, from: Int, result: MethodChannel.Result) {
        endPlayback()
        val next = MediaPlayer()
        try {
            next.setAudioAttributes(AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
            next.setDataSource(MemorySource(audio))
            next.setOnCompletionListener { endPlayback() }
            next.setOnErrorListener { _, _, _ ->
                val pending = playing
                playing = null
                endPlayback()
                pending?.let { fail(it) }
                true
            }
            next.prepare()
            if (from > 0) next.seekTo(from)
            next.start()
        } catch (e: Exception) {
            next.release()
            audio.fill(0)
            throw e
        }
        player = next
        playing = result
    }

    /** Also completes the pending "play" call. */
    private fun endPlayback() {
        generation++
        player?.release()
        player = null
        val pending = playing
        playing = null
        if (!detached) pending?.success(null)
    }

    @RequiresApi(23)
    private class MemorySource(private val audio: ByteArray) : MediaDataSource() {
        override fun getSize() = audio.size.toLong()
        override fun readAt(position: Long, buffer: ByteArray, offset: Int, size: Int): Int {
            if (position >= audio.size) return -1
            val n = minOf(size, audio.size - position.toInt())
            System.arraycopy(audio, position.toInt(), buffer, offset, n)
            return n
        }
        // Called when the player is released: no readable copy outlives playback.
        override fun close() = audio.fill(0)
    }

    /** IV (12 bytes) followed by ciphertext and tag. */
    private fun seal(plain: ByteArray): ByteArray {
        require(plain.isNotEmpty() && plain.size <= MAX_BYTES)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, keystoreAesKey(ALIAS))
        check(cipher.iv.size == IV_BYTES)
        return cipher.iv + cipher.doFinal(plain)
    }

    private fun unseal(sealed: ByteArray): ByteArray {
        require(sealed.size > IV_BYTES)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, keystoreAesKey(ALIAS), GCMParameterSpec(128, sealed, 0, IV_BYTES))
        return cipher.doFinal(sealed, IV_BYTES, sealed.size - IV_BYTES)
    }
}
