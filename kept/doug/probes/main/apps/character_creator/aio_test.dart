import 'dart:io';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:ui' as ui;
void main() {
  testWidgets('aio', (t) async {
    await t.runAsync(() async {
      final th = WeaponThumbs(WeaponFactory(), enabled: true);
      final o = StringBuffer();
      Future<List<int>> px(WeaponDesign d) async {
        final img = await th.request(repairWeapon(d), FacetLook.values.first)!;
        return (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      }
      int diff(List<int> a, List<int> b) { var n = 0; for (var i = 0; i < a.length; i += 4) { if ((a[i]-b[i]).abs()+(a[i+1]-b[i+1]).abs()+(a[i+2]-b[i+2]).abs() > 6) n++; } return n; }
      for (final id in [for (final t in weaponTypes) t.id]) { for (final sl in weaponSlotsOf(weaponType(id)!.kind)) { if (sl == WeaponSlot.extras) continue;
        final d = repairWeapon(WeaponDesign(id, '', id));
        final base = await px(d);
        final part = d.partAt(sl); if (part == null) continue;
        for (final op in part.options) {
          var best = 0;
          final vals = op.isChoice ? [for (var i = 0; i < op.labels.length; i++) i.toDouble()] : [op.min, op.max];
          for (final v in vals) { final n = diff(base, await px(d.withOption(sl, op, v))); if (n > best) best = n; }
          if (best == 0) o.writeln('${sl.name}.${op.id} on $id (${d.partAt(WeaponSlot.body)?.id}/${part.id})');
        }
      }
      }
      File('/tmp/claude-0/s/106461917821/scratchpad/rows/pix.txt').writeAsStringSync('$o');
    });
  }, timeout: const Timeout(Duration(minutes: 9)));
}
