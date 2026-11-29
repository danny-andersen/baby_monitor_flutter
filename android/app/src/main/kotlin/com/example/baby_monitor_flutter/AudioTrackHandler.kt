package com.example.baby_monitor_flutter

import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack

class AudioTrackHandler {

    private var audioTrack:
        AudioTrack? = null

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

    fun write(
        data: ByteArray
    ) {

        audioTrack?.write(
            data,
            0,
            data.size,
            AudioTrack.WRITE_BLOCKING
        )
    }
}