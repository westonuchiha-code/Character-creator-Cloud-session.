package com.westonuchiha.modern_synth

import android.content.Context
import android.media.midi.MidiDevice
import android.media.midi.MidiDeviceInfo
import android.media.midi.MidiManager
import android.media.midi.MidiReceiver
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val midi = getSystemService(Context.MIDI_SERVICE) as? MidiManager ?: return
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "modern_synth/midi")
            .setStreamHandler(MidiKeys(midi))
    }
}

/** Sends the names of the keyboards plugged in (a map by id) and what they play (id, bytes). */
class MidiKeys(private val midi: MidiManager) :
    MidiManager.DeviceCallback(), EventChannel.StreamHandler {
    private val main = Handler(Looper.getMainLooper())
    private val open = mutableMapOf<Int, MidiDevice>()
    private val names = mutableMapOf<String, String>()
    private var sink: EventChannel.EventSink? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        midi.registerDeviceCallback(this, main)
        midi.devices.forEach(::onDeviceAdded)
    }

    override fun onCancel(arguments: Any?) {
        sink = null
        midi.unregisterDeviceCallback(this)
        open.values.forEach { it.close() }
        open.clear()
        names.clear()
    }

    override fun onDeviceAdded(info: MidiDeviceInfo) {
        // What comes out of a keyboard is its output.
        if (info.outputPortCount == 0 || names.containsKey("${info.id}")) return
        names["${info.id}"] =
            info.properties.getString(MidiDeviceInfo.PROPERTY_NAME) ?: "Keyboard"
        midi.openDevice(info, { device -> opened(info, device) }, main)
    }

    private fun opened(info: MidiDeviceInfo, device: MidiDevice?) {
        val id = "${info.id}"
        if (device == null) {
            names.remove(id)
            return
        }
        if (sink == null || !names.containsKey(id)) {
            device.close()
            return
        }
        open[info.id] = device
        sink?.success(names.filterKeys { open.containsKey(it.toInt()) })
        for (port in 0 until info.outputPortCount) {
            device.openOutputPort(port)?.connect(object : MidiReceiver() {
                override fun onSend(msg: ByteArray, offset: Int, count: Int, timestamp: Long) {
                    val sent = msg.copyOfRange(offset, offset + count)
                    main.post { sink?.success(listOf(id, sent)) }
                }
            })
        }
    }

    override fun onDeviceRemoved(info: MidiDeviceInfo) {
        names.remove("${info.id}")
        open.remove(info.id)?.close() ?: return
        sink?.success(names.filterKeys { open.containsKey(it.toInt()) })
    }
}
