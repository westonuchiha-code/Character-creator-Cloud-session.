import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import '../test/flush_subjects.dart';
import 'package:engine3d/engine3d.dart';
void main() { TestWidgetsFlutterBinding.ensureInitialized(); test('t', () { for (final s in objectSubjects()) { if (s.name.startsWith('obj:reRatCage') || s.name.startsWith('obj:reCage')) { var n = 0; void w(Node x) { n += (x.mesh?.indices.length ?? 0) ~/ 3; x.children.forEach(w); } w(s.subject ?? s.scene.root); print('TRI ${s.name} $n'); } } }); }
