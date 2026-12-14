package com.congolingo.loba.core

import java.nio.ByteBuffer
import java.nio.ByteOrder

enum class KapiClip(val filename: String, val frames: Int, val poster: Int, val loops: Int) {
    MBOTE("kapi_mbote", 84, 24, 2),
    ELONGA("kapi_elonga", 114, 36, 1);

    val totalFrames get() = frames * loops
    val durationMs get() = totalFrames * 1000L / 30
}

/** A stream of standalone WebPs. Index the RIFF lengths once, then decode only the visible frame. */
class KapiReel(val bytes: ByteArray, clip: KapiClip) {
    private val offsets = IntArray(clip.frames + 1)
    init {
        val stream = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        repeat(clip.frames) { i ->
            val p = offsets[i]
            require(bytes.size - p >= 12 && stream.getInt(p) == 0x46464952 && stream.getInt(p + 8) == 0x50424557)
            val size = stream.getInt(p + 4)
            require(size in 4..(bytes.size - p - 8))
            offsets[i + 1] = p + 8 + size
        }
        require(offsets.last() == bytes.size)
    }
    fun offset(frame: Int) = offsets[frame]
    fun length(frame: Int) = offsets[frame + 1] - offsets[frame]
}
