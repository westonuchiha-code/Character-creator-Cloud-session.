import 'dart:io';
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/flush_subjects.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('p', () async {
    for (final s in objectSubjects()) {
      if (s.name != 'obj:reRatCage' && s.name != 'obj:reRatCage:open') continue;
      s.scene.sky = 0xFF8A8F96;
      final cam = flushCamera(visibleBounds(s.subject ?? s.scene.root)!, .45, -.35);
      s.prepare?.call(cam);
      final rec = ui.PictureRecorder();
      Renderer().draw(ui.Canvas(rec), 900, 900, s.scene, cam, RenderOptions.clean);
      final img = await rec.endRecording().toImage(900, 900);
      final b = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/claude-0/s/954265419635/scratchpad/cage_${s.name.endsWith('open') ? 'open' : 'shut'}.png').writeAsBytesSync(b!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
