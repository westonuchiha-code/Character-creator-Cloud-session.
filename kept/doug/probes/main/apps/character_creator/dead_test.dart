// Every page of one creator at one size: a picture each, and every text cut off.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/weapons/weapon_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:car_kit/car_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';


const out = String.fromEnvironment('OUT');
const which = String.fromEnvironment('WHICH');
const sizeName = 'phone';
const secs = int.fromEnvironment('SECS', defaultValue: 90);
const pics = false;
const only = String.fromEnvironment('ONLY');
const sizes = {'phone': Size(390, 844), 'retroid': Size(451, 393), 'desk': Size(1280, 800)};
const root = '/opt/flutter/bin/cache/artifacts/material_fonts';

Future<void> fonts() async {
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    ('MaterialIcons', ['$root/MaterialIcons-Regular.otf']),
    ('Roboto', ['$root/Roboto-Regular.ttf']),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  testWidgets('dead $which', (tester) async {
    final log = StringBuffer();
    final errors = <String>[];
    tester.view.physicalSize = sizes[sizeName]!;
    tester.view.devicePixelRatio = 1;
    final dir = Directory.systemTemp.createTempSync('walk');
    final services = (await tester.runAsync(() async {
      await fonts();
      return ShellServices.create(appConfig, root: dir);
    }))!;
    final k = SubjectKind.values.byName(which);
    final factory = ModelFactory(inline: true);
    await tester.pumpWidget(RepaintBoundary(
      key: const Key('s'),
      child: ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: pics),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            startSubject: k,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    final dynamic v = tester.state(find.byType(switch (k) {
      SubjectKind.rides => RideHome, SubjectKind.weapons => WeaponHome,
      SubjectKind.rooms => RoomHome, SubjectKind.vehicles => VehicleHome,
      SubjectKind.items => ItemHome, SubjectKind.cars => CarHome,
      SubjectKind.monsters => MonsterHome, SubjectKind.character => CreatorHome,
    }));
    final CreatorInput input = v;
    if (sizeName != 'phone') input.setInputMode(InputMode.pad);
    final designs = <(String, Object?)>[
      ...switch (k) {
        SubjectKind.items => [for (final d in gameItemPresets) ('${d.family} ${d.name}', d)],
        SubjectKind.monsters => [for (final t in MonsterKit.types.values) for (final d in t.presets) (d.name, d)],
        SubjectKind.rides => [for (final t in RideKit.types.values) for (final d in t.presets) (d.name, d)],
        SubjectKind.weapons => [for (final t in weaponTypes) (t.id, WeaponDesign(t.id, '', t.id))],
        SubjectKind.vehicles => [for (final d in vehiclePresets) (d.name, d)],
        SubjectKind.cars => [for (final d in CarKit.presets) (d.name, d)],
        SubjectKind.character => [for (final d in castDesigns) (d.name, d)],
        _ => [('all', null)],
      }
    ];

    int hash(Uint8List b, bool extras) {
      final v = ByteData.sublistView(b);
      final jl = v.getUint32(12, Endian.little);
      final j = jsonDecode(utf8.decode(b.sublist(20, 20 + jl)));
      Object? strip(Object? x) => x is Map
          ? {for (final e in x.entries) if (!(const {'name', 'design', 'asset'}.contains(e.key)) && (extras || e.key != 'extras')) e.key: strip(e.value)}
          : x is List ? [for (final e in x) strip(e)] : x;
      var h = jsonEncode(strip(j)).hashCode & 0xFFFFFFFF;
      for (var i = 20 + jl; i < b.length; i++) h = ((h ^ b[i]) * 0x01000193) & 0xFFFFFFFF;
      return h;
    }
    final cache = <String, (int, int)>{};
    (int, int) model() {
      final Map<String, Object?> json = (v.ctl.design.toJson() as Map).cast();
      final key = jsonEncode({...json}..remove('name'));
      return cache[key] ??= () {
        final glb = switch (which) {
          'items' => itemGlbJob((json, 0)), 'weapons' => gearGlbJob((json, 0))!,
          'monsters' => monsterGlbJob((json, 0)), 'vehicles' => vehicleGlbJob((json, 0)),
          'character' => exportFacetGlb(buildModelJob((json, 0)), design: json, clips: const []),
          'cars' => carGlbJob((json, 0)), _ => rideGlbJob((json, 0, null)),
        };
        return (hash(glb, false), hash(glb, true));
      }();
    }
    // row -> times it changed the model, and designs where it did nothing.
    final works = <String, int>{}, dead = <String, List<String>>{};
    final sw = Stopwatch()..start();
    void go(int c, int p) => which == 'character' ? v.goCategory(c, subIndex: p) : v.goCategory(c, pageIndex: p);
    var n = 0;
    final order = [...designs]..shuffle(math.Random(int.fromEnvironment('SEED', defaultValue: 1)));
    for (final (label, d) in order) {
      if (sw.elapsed.inSeconds > secs) break;
      n++;
      v.ctl.load(d);
      await tester.pump();
      for (var c = 0; c < 40 && sw.elapsed.inSeconds <= secs; c++) {
        go(c, 0);
        await tester.pump();
        if ((v.cat as int) != c) break;
        for (var p = 0; p < input.pageCount; p++) {
          go(c, p);
          await tester.pump();
          final rows = input.panelNav.rows();
          final notes = [for (final r in rows) if (r is NoteRow) r.label].join(' / ');
          for (var ri = 0; ri < rows.length; ri++) {
            if (sw.elapsed.inSeconds > secs) break;
            final now = input.panelNav.rows();
            if (ri >= now.length || !now[ri].steps) continue;
            final r = now[ri];
            final before = jsonEncode(v.ctl.design.toJson());
            final was = model();
            var res = 0; // 0: no change of the design
            for (final dir in [1, 1, 1]) {
              final again = input.panelNav.rows();
              if (ri >= again.length || again[ri].label != r.label) break;
              again[ri].step(dir);
              await tester.pump();
              if (jsonEncode(v.ctl.design.toJson()) == before) continue;
              final m = model();
              res = math.max(res, m.$1 != was.$1 ? 3 : m.$2 != was.$2 ? 2 : 1);
              if (res == 3) break;
            }
            v.ctl.load(d);
            await tester.pump();
            go(c, p);
            await tester.pump();
            final key = '${input.panelNav.page} > ${r.label} (${r.runtimeType})';
            if (res == 3) { works[key] = (works[key] ?? 0) + 1; }
            else { (dead[key] ??= []).add('$label${res == 2 ? ' [data only]' : res == 0 ? ' [design same]' : ''}${notes.isEmpty ? '' : ' NOTE: $notes'}'); }
          }
        }
      }
    }
    final s = StringBuffer('$which $n designs\n');
    for (final e in dead.entries) s.writeln('${e.key}: dead ${e.value.length}, works ${works[e.key] ?? 0}\n    ${e.value.toSet().take(4).join('\n    ')}');
    File('$out/dead_$which.txt').writeAsStringSync('$s');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
