package com.dsa.babycam_monitor

import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.util.Log

class AudioTrackHandler {

    private var audioTrack:
        AudioTrack? = null
    private var lastUnderrunCount = 0

    fun start() {

        if (audioTrack != null) {
            return
        }

        val bufferSize =
            maxOf(

                AudioTrack
                    .getMinBufferSize(
                        16000,
                        AudioFormat.CHANNEL_OUT_STEREO,
                        AudioFormat.ENCODING_PCM_16BIT
                    ),

                32768
            )

        lastUnderrunCount = 0
        
        audioTrack =
            AudioTrack(

                AudioManager.STREAM_MUSIC,

                16000,

                AudioFormat.CHANNEL_OUT_STEREO,

                AudioFormat.ENCODING_PCM_16BIT,

                bufferSize,

                AudioTrack.MODE_STREAM
            )

        audioTrack?.play()
    }

    fun stop() {

        audioTrack?.pause()

        audioTrack?.flush()

        audioTrack?.release()

        audioTrack = null
    }

    fun write(data: ByteArray) {
        val track = audioTrack ?: return

        var offset = 0

        while (offset < data.size) {
            val written = track.write(
                data,
                offset,
                data.size - offset,
                AudioTrack.WRITE_BLOCKING
            )

            if (written <= 0) {
                Log.e("BabyAudio", "Write failed: $written")
                return
            }

            offset += written
        }

        val underruns = track.underrunCount

        if (underruns != lastUnderrunCount) {
            Log.w(
                "BabyAudio",
                "Underruns: $lastUnderrunCount -> $underruns"
            )
            lastUnderrunCount = underruns
        }
    }
}