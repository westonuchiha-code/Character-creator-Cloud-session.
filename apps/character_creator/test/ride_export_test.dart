// Riding moves in the files (EXPORTS.md, "Riding"): on every base, the
// character's .glb carries every riding clip (each stance class's), and
// played from the file the soles land on the clip's `rideFeet`; put
// under them as the extras say (the ride turned a quarter, the middle of
// its bolts under the middle of the soles), every exported deck of the
// class has the soles inside its `footZones`, on its own deck top.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_creator/src/render.dart' show facetGlbJob;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

import 'equip_fit_common.dart' show equipBases;
import 'ride_common.dart';

Map<String, Object?> _glbJson(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Vector3 _v(Object? l) {
  final a = (l as List).cast<num>();
  return Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble());
}

/// A ride file's point in the rider's axes (the ride turned a quarter
/// about +Y: its nose to the rider's left).
Vector3 _inRider(Vector3 f) => Vector3(f.z, f.y, -f.x);

Matrix4 _world(Node root, String name) {
  Matrix4? out;
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name == name) out ??= w.clone();
  });
  return out!;
}

Quaternion _turn(Matrix4 m) {
  final r = m.getRotation();
  for (var c = 0; c < 3; c++) {
    final col = Vector3(r.entry(0, c), r.entry(1, c), r.entry(2, c))
      ..normalize();
    r.setColumn(c, col);
  }
  return Quaternion.fromRotation(r)..normalize();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Each class's decks, exported (a snowboard class's: every shape on
  // snow at its length).
  final decks = {
    for (final c in rideStances)
      c.id: [
        for (final shape in c.shapes)
          _glbJson(
                exportRideGlb(buildRideModel(rideDeckFor(c, shape))),
              )['extras']
              as Map,
      ],
  };

  for (final (name, design) in equipBases) {
    test(
      '$name: the riding clips in the .glb stand on the exported decks',
      () async {
        final glb = facetGlbJob((design.toJson(), FacetLook.ps1.index));
        final json = _glbJson(glb);
        final clips = (json['extras'] as Map)['clips'] as Map;
        final file = await loadGltfModel(glb, name: name);
        final live = facetRig(FacetModel.build(design.toSpec(), FacetLook.ps1));
        for (final id in rideIds) {
          expect(file.animations[id], isNotNull, reason: '$name: $id');
          final e = clips[id] as Map;
          expect(e['group'], 'ride', reason: id);
          final (kind, stance) = rideMoveOf(id)!;
          expect(e['rideStance'], stance.id);
          final feet = e['rideFeet'] as Map;
          final front = _v(feet['front']), back = _v(feet['back']);
          // Played from the file, the soles are on rideFeet (the sole's
          // middle measured on the live figure: the file's joints are the
          // same).
          final fit = rideFitOf(buildClip(moveById(id)!, live))!;
          file.animations[id]!.apply(0);
          updateSkins(file.node);
          for (final (foot, want) in [('footL', front), ('footR', back)]) {
            if (kind == 'ridePush' && foot == 'footR') continue;
            final w = _world(file.node, foot);
            final at =
                w.getTranslation() +
                _turn(w)
                    .asRotationMatrix()
                    .transform(fit.contact[foot]!.clone());
            expect(
              (at - want).length,
              lessThan(0.004),
              reason: '$name $id $foot: ${at - want}',
            );
          }
          if (kind != 'rideStand') continue;
          // On every deck of the class, put under them as a game does.
          for (final ride in decks[stance.id]!) {
            expect(ride['stance'], stance.id);
            final zones = ride['footZones'] as Map;
            final f = _inRider(_v(ride['frontFoot']));
            final b = _inRider(_v(ride['backFoot']));
            final offset = (front + back) * 0.5 - (f + b) * 0.5;
            Vector3 z(String which, int i) =>
                _inRider(_v((zones[which] as List)[i])) + offset;
            final why =
                '$name ${stance.id} ${(ride['design'] as Map)['parts']}';
            // On the deck's top, inside each zone (outer: the bolts).
            expect(front.y, closeTo(z('front', 0).y, 1e-3), reason: why);
            expect(front.x, lessThanOrEqualTo(z('front', 0).x + 1e-3));
            expect(front.x, greaterThanOrEqualTo(z('front', 1).x - 1e-3));
            expect(back.x, greaterThanOrEqualTo(z('back', 0).x - 1e-3));
            expect(back.x, lessThanOrEqualTo(z('back', 1).x + 1e-3));
            expect(front.z.abs(), lessThan(1e-3), reason: why);
          }
        }
        // On a snowboard the clips carry the shoe its bindings fit
        // (`rideFoot`): a ride .glb made with it has every binding style
        // strapped round this figure's shoes, none of it inside them.
        for (final id in rideIds) {
          final e = clips[id] as Map;
          final (_, stance) = rideMoveOf(id)!;
          if (!stance.bound) {
            expect(e.containsKey('rideFoot'), isFalse, reason: id);
            continue;
          }
          expect(
            e['rideFoot'],
            rideFootOf(design.toSpec()).toJson(),
            reason: '$name $id',
          );
        }
        final c = snowStanceOf('mid');
        final foot = RideFoot.fromJson(
          (clips[rideMoveId('rideStand', c.id)] as Map)['rideFoot'] as Map,
        );
        for (final style in ['strap', 'shell', 'plate']) {
          final d = rideDeckFor(c, 'twinTip');
          final glb = exportRideGlb(
            buildRideModel(
              d.copyWith(parts: {...d.parts, 'bindings': style}),
              FacetLook.ps1,
              const {},
              foot,
            ),
          );
          final snow = (_glbJson(glb)['extras'] as Map)['snowboard'] as Map;
          expect(snow['fitTo'], foot.toJson());
          expect(
            await bindingsOffShoe(glb, design.toSpec()),
            isEmpty,
            reason: '$name $style',
          );
        }
      },
    );
  }
}
