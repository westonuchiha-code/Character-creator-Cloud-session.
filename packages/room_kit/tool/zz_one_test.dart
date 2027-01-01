import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/flush_subjects.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('m', () async {
    for (final s in objectSubjects()) {
      if (s.name == 'obj:ctDisposable@clearMelon') flushCheck(s.name, s.scene, subject: s.subject, views: flushViews(pitches: flushRoomPitches), size: 128, prepare: s.prepare);
      s.dispose?.call();
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
