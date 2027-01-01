import 'dart:io';
import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../test/car_rows.dart';
void main() => test('x', () {
  final out = File('/tmp/claude-0/s/106461917821/scratchpad/rows/wears2.txt').openWrite();
  CarDesign ch(CarDesign d, String id) => id == 'aeroFinish' ? d.copyWith(parts: {...d.parts, id: 'carbon'})
    : d.copyWith(colors: {...d.colors, id: CarKit.channel(id)!.valueIn(d) ^ 0x7F7F7F});
  for (final p in [for (final p in [CarKit.presets[2], CarKit.presets[3]]) for (final o in CarKit.slot('rearCabin')!.options) p.copyWith(name: '${p.name}/${o.id}', parts: {...p.parts, 'rearCabin': o.id})]) {
    final base = CarKit.repair(p.copyWith(parts: {'body': p.body, 'rearCabin': p.parts['rearCabin']!}));
    final was = {for (final id in ['accent','aeroFinish']) id: carLook(ch(base, id)) != carLook(base)};
    out.writeln('BASE ${p.name} $was');
    for (final s in CarKit.slots) {
      if (s.id != 'backFit') continue;
      for (final o in s.options) {
        final d = CarKit.repair(base.copyWith(parts: {...base.parts, s.id: o.id}));
        if (d.parts[s.id] != o.id || (base.parts[s.id] == o.id && s.id != 'backFit' && s.id != 'seatCover')) continue;
        final l = carLook(d);
        final ids = ['accent', 'aeroFinish', if (s.id == 'seatCover') 'seat3', if (s.id == 'backFit') ...['back','back2']];
        final hit = [for (final id in ids) if (carLook(ch(d, id)) != l) id];
        if (hit.isNotEmpty) out.writeln('${p.name} ${s.id}=${o.id} $hit');
      }
    }
  }
  return out.close();
}, timeout: const Timeout(Duration(minutes: 9)));
