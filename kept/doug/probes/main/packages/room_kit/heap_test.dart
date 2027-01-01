import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../test/flush_subjects.dart';
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart';
void main() { TestWidgetsFlutterBinding.ensureInitialized();
 test('h', () { for (final s in objectSubjects()) { if (!s.name.startsWith('obj:spHeap')) continue;
  final same = <String,int>{}; var tri = 0; s.subject.visit(Matrix4.identity(), (n, w) { tri += (n.mesh?.indices.length ?? 0) ~/ 3; });
  final w = Stopwatch()..start(); final r = checkSubject(s);
  print('H $r tris $tri ${w.elapsedMilliseconds}ms'); s.dispose?.call(); } }, timeout: const Timeout(Duration(minutes: 5))); }
