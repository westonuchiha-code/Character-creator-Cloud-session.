import 'package:test_track/src/track.dart';
void main() {
  final t = Track.circuit();
  var worst = 0.0; var at = 0;
  for (var i = 0; i < t.points; i++) {
    final c = t.curvature(i).abs();
    if (c > worst) { worst = c; at = i; }
  }
  print('length ${t.length.round()} min radius ${(1 / worst).toStringAsFixed(1)} m at ${t.xs[at].round()},${t.zs[at].round()}');
}
