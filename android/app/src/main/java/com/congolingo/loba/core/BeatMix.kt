package com.congolingo.loba.core

import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.*

/** Mix locally at the bed's native rate. Speech is recorded at 32 kHz. */
internal class BeatMix(load:(String)->ByteArray){
    private class Clip(bytes:ByteArray) {
        val raw=ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        val channels=raw.getShort(22).toInt()
        val rate=raw.getInt(24)
        val data:Int
        val frames:Int
        init{
            require(raw.getShort(20).toInt()==1 && raw.getShort(34).toInt()==16 && channels in 1..2)
            var i=12
            while(raw.getInt(i)!=0x61746164) { val n=raw.getInt(i+4);i+=8+n+(n and 1) }
            data=i+8
            frames=raw.getInt(i+4)/(2*channels)
        }
        fun sample(frame:Int,c:Int):Int {
            val index=(frame.toLong()*rate/22050).toInt()
            return if(index !in 0 until frames) 0 else raw.getShort(data+2*(index*channels+c%channels)).toInt()
        }
    }
    private val beds=(0..4).map{Clip(load("kapi_beat_$it.wav"))}
    private val speech=listOf("mbote","ozali_malamu","nazali_malamu","tokende_kobina").map{Clip(load("kc_$it.wav"))}
    fun wav(line:List<Int>,stage:Int):ByteArray{
        require(line.size in 1..4 && line.all{it in 0..3} && stage in 0..4)
        val spacing=if(stage==4)47250.0 else 35437.5
        val frames=(spacing*line.size).roundToInt()
        val buffer=ByteBuffer.allocate(44+frames*4).order(ByteOrder.LITTLE_ENDIAN)
        buffer.put("RIFF".toByteArray()).putInt(frames*4+36).put("WAVEfmt ".toByteArray())
        buffer.putInt(16).putShort(1).putShort(2).putInt(22050).putInt(88200).putShort(4).putShort(16)
        buffer.put("data".toByteArray()).putInt(frames*4)
        for(i in 0 until frames){
            val n=(i/spacing).toInt().coerceAtMost(line.lastIndex)
            val v=speech[line[n]]
            val fade=minOf(1.0,i/120.0,(frames-i)/1800.0)
            for(c in 0..1){
                var bed=0
                for(j in 0..stage)bed+=beds[j].sample(i,c)
                val sample=bed*.34+v.sample(i-(n*spacing).roundToInt(),c)*.91
                buffer.putShort((sample*fade).roundToInt().coerceIn(-32768,32767).toShort())
            }
        }
        return buffer.array()
    }
}
