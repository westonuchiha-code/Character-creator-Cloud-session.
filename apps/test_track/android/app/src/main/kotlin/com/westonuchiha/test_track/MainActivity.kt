package com.westonuchiha.test_track

import android.view.InputDevice
import android.view.MotionEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs
import kotlin.math.max

/// The game's Android side: how far a controller's sticks and triggers
/// are pushed, sent to Dart while a drive listens (its buttons arrive as
/// keys, through Flutter).
///   EventChannel "test_track/pad": a list of 8 doubles, in the order of
///   lib/src/game/android_pad.dart.
///   MethodChannel "test_track/package", "path": where the installed
///   package is, for reading the tracks' files straight out of it
///   (lib/src/exports/package_source.dart).
class MainActivity : FlutterActivity() {
    private var sink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "test_track/package")
            .setMethodCallHandler { call, result ->
                if (call.method == "path") {
                    result.success(applicationInfo.sourceDir)
                } else {
                    result.notImplemented()
                }
            }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "test_track/pad").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    sink = events
                }

                override fun onCancel(arguments: Any?) {
                    sink = null
                }
            }
        )
    }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        val to = sink
        if (to == null ||
            (event.source and InputDevice.SOURCE_JOYSTICK) != InputDevice.SOURCE_JOYSTICK ||
            event.action != MotionEvent.ACTION_MOVE
        ) {
            return super.dispatchGenericMotionEvent(event)
        }
        fun axis(a: Int): Double = event.getAxisValue(a).toDouble()
        val x = axis(MotionEvent.AXIS_X)
        val y = axis(MotionEvent.AXIS_Y)
        val hatX = axis(MotionEvent.AXIS_HAT_X)
        val hatY = axis(MotionEvent.AXIS_HAT_Y)
        to.success(
            listOf(
                x, y, axis(MotionEvent.AXIS_Z), axis(MotionEvent.AXIS_RZ),
                max(axis(MotionEvent.AXIS_LTRIGGER), axis(MotionEvent.AXIS_BRAKE)),
                max(axis(MotionEvent.AXIS_RTRIGGER), axis(MotionEvent.AXIS_GAS)),
                hatX, hatY,
            )
        )
        // Android turns a stick nobody takes into arrow keys, all or
        // nothing, from half way out. So it is taken here past that; under
        // it Android may have it, and lets go of any arrow it still holds
        // from before the drive began.
        val out = max(max(abs(x), abs(y)), max(abs(hatX), abs(hatY)))
        return if (out < 0.5) super.dispatchGenericMotionEvent(event) else true
    }
}
