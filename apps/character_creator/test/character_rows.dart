// Walks some of the Character Creator's pages on several characters, big
// and small, plain and dressed up (a file for each few pages).
import 'dart:convert';

import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show Mesh;
import 'package:flutter_test/flutter_test.dart';

import 'row_walk.dart';

/// What character [d] looks like: every part, its corners, and what they
/// wear of their page; its faces; what is see-through; what it carries.
int characterLook(CharacterDesign d) {
  final m = buildModelJob((d.toJson(), 0));
  var h = 7;
  void add(int v) => h = (h * 31 + v) & 0x3FFFFFFFFFFFFF;
  final body = <Mesh>[], gear = <Mesh>[];
  void mesh(String part, FacetMesh fm, List<Mesh>? page) {
    add(part.hashCode);
    for (final v in fm.mesh.positions) {
      add((v * 10000).round());
    }
    page?.add(fm.mesh);
  }

  for (final MapEntry(:key, :value) in m.parts.entries) {
    mesh(key, value, switch (key) {
      'gear' => gear,
      'head' => null,
      _ => body,
    });
  }
  for (final (mover, fm) in m.movers) {
    mesh('mover', fm, mover.gear ? gear : body);
  }
  add(wornLook(body, m.bodyPage, m.pageSize));
  if (m.gearPage case final page?) add(wornLook(gear, page, m.gearSize));
  for (final f in m.faces.values) {
    f.forEach(add);
  }
  add(m.spec.clear.toString().hashCode);
  add(
    jsonEncode([
      for (final w in [d.rightHand, d.leftHand, d.leftArm]) w?.toJson(),
    ]).hashCode,
  );
  return h;
}

/// The characters looked at: the three base bodies, some of the cast and
/// two made at random.
final walkedCharacters = <(String, CharacterDesign)>[
  ('Juno', junoDesign),
  ('Kei', keiDesign),
  ('Bo', boDesign),
  for (final c in castDesigns.take(3)) (c.name, c),
  ('Juno in socks', junoDesign.copyWith(socks: 'socks_crew_white')),
  for (final s in [10, 24]) ('Random $s', CharacterDesign.random(s)),
];

/// Rows that may show nothing where their page (or their own help) says
/// why.
const characterSaid = <Said>[
  ('Socks', 'cover the socks'),
  ('colour:sock', 'cover the socks'),
  ('colour:accent', 'cover the socks these bottoms have'),
  ('colour:bottomMetal', 'some tops cover those'),
  ('colour:bottomTrim', 'some tops cover those'),
  ('print', 'worn over the top'),
  ('print', 'zipped up over the top'),
  ('backPrint', 'covers the back print'),
  ('backPrint', 'worn over the top'),
  ('backPrint', 'zipped up over the top'),
];

/// (Your own print is blank until it is painted; Cola's own word is on
/// Cola from the start.)
final _asMade = RegExp(r'/Paint your own$|^word/COLA$');

void walkCharacters(bool Function(String category) which) =>
    test('every row changes the character or says why', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      final c = CreatorController();
      final ctx = TabCtx(c, FacetLook.values.first);
      walkRows<CharacterDesign>(
        designs: walkedCharacters,
        said: characterSaid,
        asMade: _asMade,
        // (The mood page plays a face: every mood is in every export.)
        preview: (r, page) => page.endsWith('Mood'),
        load: c.load,
        design: () => c.design,
        pages: () => [
          for (final cat in categories)
            // (Moves and poses to look at: no part of the character.)
            if (cat.id != 'moves' && which(cat.id))
              for (final p in cat.subs)
                ('${cat.label} > ${p.label}', () => p.rows(ctx)),
        ],
        json: (d) => d.toJson(),
        look: characterLook,
      );
    }, timeout: const Timeout(Duration(minutes: 5)));
