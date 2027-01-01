import 'package:sfx_kit/sfx_kit.dart';
void main() {
  final r = render(sfxByName('car_indicator_loop')!);
  final c = r.channels[0];
  for (var w = 0; w < 12; w++) {
    final a = w * c.length ~/ 12, b = (w + 1) * c.length ~/ 12;
    print('${w} ${peakOf(c.sublist(a, b)).toStringAsFixed(3)}');
  }
}
