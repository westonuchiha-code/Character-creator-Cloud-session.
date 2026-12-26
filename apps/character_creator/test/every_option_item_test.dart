// Every option of the Item Creator reaches the item's files: each choice,
// colour, slider, title and written page of every page's own rows (every
// family's) is made on an item it can be made on, exported through the
// app's own job, and the files must differ in what they draw. The
// design's JSON in the file does not count. A new option or family is
// covered the day it is added. One page alone: --plain-name
// 'Coins Faces / Front'.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/items/item_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

import 'every_option_common.dart';

Uint8List _glb(Map<String, Object?> design) =>
    itemGlbJob((design, FacetLook.ps1.index));

class _Items extends EveryOption<GameItemDesign> {
  _Items(this.family);
  final ItemFamily family;

  @override
  late final bench = ExportBench(_glb);

  final _thumbs = ItemThumbs(ItemFactory(inline: true), enabled: false);

  late final _pages = [
    for (final c in itemCategoriesFor(family.id))
      for (final p in c.pages) (c, p),
  ];

  @override
  late final pages = [for (final (c, p) in _pages) '${c.label} / ${p.label}'];

  @override
  OpenPage<GameItemDesign> open(int page, GameItemDesign d) {
    final ctl = ItemController(d);
    var showed = false;
    return (
      rows: _pages[page].$2.rows(
        ItemCtx(ctl, FacetLook.ps1, _thumbs, shake: () => showed = true),
      ),
      design: () => ctl.design,
      showed: () => showed,
    );
  }

  @override
  List<(String, GameItemDesign Function())>? asked(
    int page,
    GameItemDesign d,
    ActionRow row,
  ) => switch (row.id) {
    // (The title typed.)
    'bookTitle' => [
      for (final w in ['MOON', 'STAR 17'])
        (w, () => ItemKit.repair(d.withText(cleanTitle(w)))),
    ],
    // (What the reader writes on the pages.)
    'bookRead' => [
      for (final w in ['A map to the moon.', 'Buy milk.'])
        (w, () => ItemKit.repair(withBookPage(d, 0, w))),
    ],
    _ => null,
  };

  final _statePages = <int>[];

  @override
  int statePage(int i) => _statePages[i];

  late final _ready = ItemKit.presetsOf(family.id);

  @override
  late final int plain = _ready.length;

  @override
  late final List<GameItemDesign> states = () {
    final out = [for (final r in _ready) ItemKit.repair(r)];
    _statePages.addAll([for (final _ in out) -1]);
    // (Which page each slot is on, whatever it is made on.)
    final on = <String, int>{
      for (final d in out)
        for (var p = 0; p < pages.length; p++)
          for (final r in open(p, d).rows) r.id: p,
    };
    for (final s in ItemKit.slotsOf(family.id)) {
      for (final o in s.options) {
        for (final d in out.sublist(0, plain)) {
          if (!(s.when?.call(d) ?? true)) continue;
          if (!s.optionsFor(d).any((x) => x.id == o.id)) continue;
          out.add(ItemKit.repair(s.setIn(d, o.id)));
          _statePages.add(on['part:${s.id}'] ?? -1);
          break;
        }
      }
    }
    for (var i = 0; i < 40; i++) {
      out.add(ItemKit.shuffle(out[i % plain], null, i));
      _statePages.add(-1);
    }
    return out;
  }();

  // (One name for all: a ready-made one's own would tell them apart.)
  @override
  Map<String, Object?> json(GameItemDesign d) =>
      d.copyWith(name: 'Item').toJson();

  @override
  Uint8List file(GameItemDesign d) => _glb(json(d));

  @override
  Map<String, (String, bool Function(Map<String, Object?>))> get previews => {
    if (family.id == 'potion')
      'Shake it': (
        'a look at the floaties shaken; the file says how each moves',
        // (Asked of a bottle with boba in it, whatever this one holds.)
        (_) {
          final boba = file(
            ItemKit.repair(
              ItemKit.startOf('potion').withPart('floaties', 'boba'),
            ),
          );
          final f = glbHead(boba);
          final moving = [
            for (final n in (f['nodes'] as List).cast<Map>())
              if ((n['extras'] as Map?)?['motion'] == 'boba')
                (n['extras'] as Map)['motionData'] as Map,
          ];
          return moving.isNotEmpty &&
              moving.every((m) => m['speed'] is num && m['hopScale'] is num) &&
              (f['extras'] as Map)['floatRoom'] is Map;
        },
      ),
  };

  @override
  Map<String, String> get dataOnly => switch (family.id) {
    'potion' => const {
      'part:material = Glass':
          '`material`, and the see-through look in the body material\'s '
          '`extras.clear` (glass is clearer than plastic)',
      'part:material = Clear plastic': 'as Glass',
      'part:material = Solid plastic':
          '`material`; the creator draws it as it draws carton board',
      'part:material = Carton board': 'as Solid plastic',
    },
    'coin' => const {
      'part:coinFinish = Plastic':
          '`material` and `currency`; the creator draws a plastic milk cap '
          'as it draws a card one',
      'part:coinFinish = Milk-cap card': 'as Plastic',
    },
    'book' => const {
      'bookRead':
          '`pageTexts`: what is written, page by page; the closed book looks '
          'the same',
    },
    _ => const {},
  };

  @override
  Map<String, String> get missing => const {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = [
    for (final f in itemFamilies)
      if (f.ready) _Items(f),
  ];
  for (final items in all) {
    final family = items.family;
    group(family.label, () {
      tearDownAll(() {
        // ignore: avoid_print
        print('${items.bench.files} files compared');
        items.bench.close();
      });

      test('every part, colour and slider of the kit is a row', () {
        final rows = {
          for (var p = 0; p < items.pages.length; p++) ...items.rowsOf(p),
        };
        final wanted = {
          'family',
          for (final s in ItemKit.slotsOf(family.id)) 'part:${s.id}',
          for (final c in ItemKit.channelsOf(family.id)) 'colour:${c.id}',
          for (final s in ItemKit.slidersOf(family.id)) 'slider:${s.id}',
        };
        expect(wanted.difference(rows), isEmpty, reason: 'on no page');
        expect(items.staleRules, isEmpty, reason: 'listed, but no such row');
      });

      test('the same design is the same file', () async {
        final d = items.json(items.states.last);
        expect((await items.bench.export(d)).drawn, printOfGlb(_glb(d)).drawn);
      });

      test('the sidecar says what the .glb says, and its name', () {
        final d = items.states.first.copyWith(name: 'Moon Thing').toJson();
        final side =
            jsonDecode(itemSidecarJob((d, FacetLook.ps1.index))) as Map;
        final file = glbHead(_glb(d)), extras = file['extras'] as Map;
        expect(side['name'], 'Moon Thing');
        expect(extras['item'], 'Moon Thing');
        for (final k in side.keys.toSet().difference({
          'kind',
          'version',
          'name',
        })) {
          expect(extras[k], side[k], reason: '$k');
        }
      });

      test('what is see-through says how the creator draws it', () {
        for (final d in items.states.take(items.plain)) {
          final model = buildItemJob((items.json(d), FacetLook.ps1.index));
          final f = glbHead(exportItemGlb(model));
          final used = {
            for (final m in f['meshes'] as List)
              for (final p in (m as Map)['primitives'] as List)
                (p as Map)['material'] as int,
          };
          for (final i in used) {
            final m = (f['materials'] as List)[i] as Map;
            final look = itemClear(model, Surf.values[i]);
            expect(
              (m['extras'] as Map?)?['clear'],
              m['alphaMode'] != 'BLEND'
                  ? isNull
                  : {
                      'tint': look!.tint,
                      'cover': look.cover,
                      'edge': look.edge,
                      'shine': look.shine,
                    },
              reason: '${d.name}: ${m['name']}',
            );
          }
        }
      });

      for (var p = 0; p < items.pages.length; p++) {
        test(
          items.pages[p],
          () => items.check(p),
          timeout: const Timeout(Duration(minutes: 10)),
        );
      }
    });
  }
}
