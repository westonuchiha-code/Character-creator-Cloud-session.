/// tool/video_test.dart's pictures as a GIF, half size (each dot
/// the middle of four): dart run bin/gif.dart <run.rgba> <out.gif> [take every n-th].
import 'dart:io';
import 'dart:isolate';

// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;

const w = 640, h = 480, fps = 20;

Future<void> main(List<String> a) async {
  final every = a.length > 2 ? int.parse(a[2]) : 1;
  final n = File(a[0]).lengthSync() ~/ (w * h * 4);
  final frames = [for (var i = 0; i < n; i += every) i];
  final done = <img.Image>[];
  const at = 4;
  final parts = [
    for (var k = 0; k < at; k++)
      frames.sublist(frames.length * k ~/ at, frames.length * (k + 1) ~/ at),
  ];
  for (final p in await Future.wait([
    for (final p in parts) Isolate.run(() => _read(a[0], p)),
  ])) {
    done.addAll(p);
  }
  final enc = img.GifEncoder(repeat: 0, dither: img.DitherKernel.none);
  for (final f in done) {
    enc.addFrame(f, duration: 100 * every ~/ fps);
  }
  File(a[1]).writeAsBytesSync(enc.finish()!);
}

List<img.Image> _read(String path, List<int> frames) {
  final f = File(path).openSync();
  final out = <img.Image>[];
  for (final i in frames) {
    f.setPositionSync(i * w * h * 4);
    final b = f.readSync(w * h * 4);
    final m = img.Image(width: w ~/ 2, height: h ~/ 2);
    for (var y = 0; y < h ~/ 2; y++) {
      for (var x = 0; x < w ~/ 2; x++) {
        final o = (y * 2 * w + x * 2) * 4;
        int of(int c) =>
            (b[o + c] +
                b[o + 4 + c] +
                b[o + w * 4 + c] +
                b[o + w * 4 + 4 + c]) ~/
            4;
        m.setPixelRgb(x, y, of(0), of(1), of(2));
      }
    }
    out.add(
      img.quantize(
        m,
        numberOfColors: 255,
        method: img.QuantizeMethod.octree,
        dither: img.DitherKernel.none,
      ),
    );
  }
  f.closeSync();
  return out;
}
