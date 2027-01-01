import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('x', () {
    final sw = Stopwatch()..start();
    for (final t in roomObjects.where((t)=>const {'rdBiplanes','rdCarousel','spHeapBig','pdPondLRailed','rdTunnelBore','rdTunnelMouth'}.contains(t.id))) {
      final t0 = sw.elapsedMilliseconds;
      final s = objectSolids(t);
      final ms = sw.elapsedMilliseconds - t0;
      print(
        'ROW ${t.id} ${s.length} ${s.fold(0, (a, b) => a > b.outline.length ? a : b.outline.length)} ${s.fold(0.0, (a, b) => a + b.volume).toStringAsFixed(3)} $ms',
      );
    }
    print('total ${sw.elapsedMilliseconds}');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
