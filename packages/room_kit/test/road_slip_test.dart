// Slip roads on curves and at bridges ([RoadSlip.beside], road_lead.dart):
// one runs beside its street first, round its curve, up its climb, leaning
// with it, on its bridge's deck, then parts from it. Everything is measured
// on the exported .glb read back.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

RoomDesign _area(List<RoomStreet> streets) {
  const d = RoomDesign(
    name: 'Slips',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d), streets: streets);
}

const _bend = RoadPieceKind.curve;

RoomStreet _host(List<RoadPiece> pieces, int x, {double walk = 0}) =>
    RoomStreet(
      id: 'h',
      points: [(x, 6)],
      walk: walk,
      crossings: false,
      edges: true,
      rails: StreetRails.both,
      pieces: pieces,
    ).withLanes(forward: 2, backward: 2, lane: 3.5);

RoomStreet _slip(RoadSlip slip, List<RoadPiece> pieces) => RoomStreet(
  id: 'off',
  points: const [(10, 10)],
  pieces: pieces,
  walk: 0,
  crossings: false,
  edges: true,
  rails: StreetRails.both,
  slip: slip,
).withLanes(forward: 1, backward: 0, lane: 3.5).fitted;

bool _road(String n) =>
    n.startsWith('street_') &&
    !n.startsWith('street_rails') &&
    !n.endsWith('_shine');

void main() {
  test('saved with the design; one with none saves as it did', () {
    const s = RoadSlip(street: 'h', at: 20, beside: 26);
    expect(RoadSlip.fromJson(s.toJson()), s);
    expect(
      const RoadSlip(street: 'h', at: 20).toJson().containsKey('beside'),
      isFalse,
    );
  });

  for (final (what, d) in [
    (
      'off a bend banked 8 degrees and climbing',
      _area([
        _host(const [
          RoadPiece(length: 14),
          RoadPiece(kind: _bend, radius: 60, angle: -90, bank: 8, rise: 3),
          RoadPiece(length: 10),
        ], 60),
        _slip(const RoadSlip(street: 'h', at: 26, beside: 26), const [
          RoadPiece(kind: _bend, radius: 40, angle: 50, rise: -2.5),
          RoadPiece(length: 12),
        ]),
      ]),
    ),
    (
      'inside a level bend, joining it',
      _area([
        _host(const [
          RoadPiece(length: 14),
          RoadPiece(kind: _bend, radius: 60, angle: 80),
          RoadPiece(length: 10),
        ], 166),
        _slip(
          const RoadSlip(
            street: 'h',
            at: 70,
            beside: 30,
            right: true,
            kind: SlipKind.on,
          ),
          const [
            RoadPiece(kind: _bend, radius: 30, angle: -60),
            RoadPiece(length: 12),
          ],
        ),
      ]),
    ),
    (
      'on a curved bridge',
      _area([
        _host(const [
          RoadPiece(length: 34, rise: 4.4),
          RoadPiece(kind: _bend, radius: 60, angle: 60, bridge: true, bank: 5),
          RoadPiece(length: 34, rise: -4.4),
        ], 166),
        _slip(
          const RoadSlip(
            street: 'h',
            at: 44,
            beside: 24,
            right: false,
            kind: SlipKind.on,
          ),
          const [
            RoadPiece(kind: _bend, radius: 45, angle: -40, bridge: true),
            RoadPiece(length: 34, rise: -4.4),
          ],
        ),
      ]),
    ),
    (
      'just past a bridge',
      _area([
        _host(const [
          RoadPiece(length: 34, rise: 4.4),
          RoadPiece(length: 25, bridge: true),
          RoadPiece(length: 36, rise: -2),
        ], 100),
        _slip(const RoadSlip(street: 'h', at: 55, beside: 14), const [
          RoadPiece(kind: _bend, radius: 45, angle: 40, rise: -1.5),
          RoadPiece(length: 12),
        ]),
      ]),
    ),
    (
      'just before a bridge, running onto it',
      _area([
        _host(const [
          RoadPiece(length: 40, rise: 4.4),
          RoadPiece(length: 40, bridge: true),
          RoadPiece(length: 15),
        ], 100),
        _slip(const RoadSlip(street: 'h', at: 30, beside: 24), const [
          RoadPiece(kind: _bend, radius: 45, angle: 40, bridge: true),
          RoadPiece(length: 20),
        ]),
      ]),
    ),
  ]) {
    test('$what: one road where they run together, each whole', () async {
      final g = await exportedRoads(d);
      final net = streetNetOf(d);
      final slip = d.streets[1].slip!;
      final lead = net.leadOf(1)!;
      expect(
        lead.runs.last.$4,
        closeTo(slip.at + slip.beside * lead.way, 1e-6),
      );
      final f = RoadFaces(g.node, _road);
      var off = 0.0;
      (double, double) worst = (0, 0);
      for (var i = 0; i < 2; i++) {
        for (var s = 0.7; s < net.length(i) - 0.7; s += 0.43) {
          final (x, z, fx, fz) = net.frameAt(i, s);
          final (lo, hi) = roadEdges(net, i, s);
          for (var o = lo + 0.15; o < hi - 0.15; o += 0.37) {
            // (Past the area's edge it is cut off.)
            if ((x - fz * o).abs() > 49.4 || (z + fx * o).abs() > 49.4)
              continue;
            final top = f.top(x - fz * o, z + fx * o);
            final e = top == null
                ? 99.0
                : (top - streetSurfaceAt(d, net, i, s, o)).abs();
            if (e > off) (off, worst) = (e, (i.toDouble(), s));
          }
        }
      }
      // (The whole road there and nothing standing on it: no parapet, no
      // kerb, no pavement of the other's.)
      // (On land the ground between the two blends their heights: a few
      // centimetres at the very edge where they part.)
      expect(off, lessThan(0.05), reason: 'at $worst');
      // On a bridge: no hole and no step between the two where they part,
      // and a parapet each once they have.
      var open = 0;
      for (final (a, b) in net.bridges(1)) {
        for (var s = a + 0.6; s < b - 0.6; s += 0.5) {
          final right = net.slipSide(1) > 0;
          // (The parapets start again at a whole metre near there.)
          if (!deckOpen(d, net, 1, s, right: right) ||
              !deckOpen(d, net, 1, s + 1.2, right: right)) {
            continue;
          }
          final gore = deckGore(d, net, 1, s, right: right);
          if (gore == null) continue;
          open++;
          final (lo, hi) = roadEdges(net, 1, s);
          final (x, z, fx, fz) = net.frameAt(1, s);
          final o = right ? hi : lo;
          final y = streetSurfaceAt(d, net, 1, s, o);
          for (final t in const [0.25, 0.5, 0.75]) {
            final px = x - fz * o + (gore.$1 - (x - fz * o)) * t;
            final pz = z + fx * o + (gore.$3 - (z + fx * o)) * t;
            final top = f.top(px, pz);
            expect(top, isNotNull, reason: 'a hole at $s');
            expect(top, closeTo(y + (gore.$2 - y) * t, 0.06), reason: 'at $s');
          }
        }
      }
      final decks = net.bridges(1);
      expect(decks.isNotEmpty, what.contains('bridge'));
      if (decks.isNotEmpty && decks.last.$2 > lead.len + 8) {
        expect(open, greaterThan(3));
      }
      // It lies on its street's plane, against its lanes, all the way.
      for (var s = 0.0; s <= lead.len; s += 0.5) {
        final (x, z, _, _) = net.frameAt(1, s);
        final sp = net.spot(0, x, z);
        expect(sp.o, closeTo(lead.off, 1e-3));
        expect(
          streetSurfaceAt(d, net, 1, s),
          closeTo(streetSurfaceAt(d, net, 0, sp.s, sp.o), 0.01),
        );
        expect(net.bankAt(1, s), closeTo(net.bankAt(0, sp.s) * lead.way, 0.05));
      }
      // And leaves it with no step in height or lean.
      for (var s = lead.len - 1; s < lead.len + 25; s += 0.25) {
        double y(double s) => streetSurfaceAt(d, net, 1, s);
        expect((y(s + 0.25) - y(s)).abs() / 0.25, lessThan(0.2));
        expect(
          (net.bankAt(1, s + 0.25) - net.bankAt(1, s)).abs(),
          lessThan(0.4),
        );
      }
      // Traffic: the lanes run side by side; where it may change over.
      final off1 = g.roads.firstWhere((r) => r['id'] == 'off');
      final h = g.roads.firstWhere((r) => r['id'] == 'h');
      final links = [
        for (final l in (h['lanes'] as List).cast<Map>())
          ...((l[slip.kind == SlipKind.off ? 'exits' : 'entries'] ??
                      const <Object?>[])
                  as List)
              .cast<Map>(),
      ];
      expect(links.single['s'], closeTo(slip.at, 1e-3));
      expect(links.single['to'], closeTo(lead.runs.last.$4, 1e-3));
      expect((off1['slip'] as Map)['beside'], slip.beside);
      expect([
        for (final m in off1['marks'] as List) (m as Map)['kind'],
      ], isNot(contains('slipOffCurve')));
      expect([
        for (final m in off1['marks'] as List) (m as Map)['kind'],
      ], isNot(contains('heightGap')));
      // No rail of either across the other.
      for (final (r, j) in [(off1, 0), (h, 1)]) {
        for (final rail in (r['rails'] as List).cast<Map>()) {
          for (final p in (rail['points'] as List).cast<List>()) {
            final [x, _, z] = p.cast<num>();
            final sp = net.spot(j, x.toDouble(), z.toDouble());
            if (sp.s < 0.1 || sp.s > net.length(j) - 0.1) continue;
            final (lo, hi) = roadEdges(net, j, sp.s);
            expect(
              sp.o > lo - 0.1 && sp.o < hi + 0.1,
              isFalse,
              reason: 'rail on the road at $x $z',
            );
          }
        }
      }
    });
  }

  test('off a curve with no run beside it: marked', () {
    final d = _area([
      _host(const [
        RoadPiece(length: 14),
        RoadPiece(kind: _bend, radius: 40, angle: 90),
      ], 166),
      _slip(const RoadSlip(street: 'h', at: 26), const [RoadPiece(length: 30)]),
    ]);
    final roads =
        ((glbJson(exportRoomGlb(d))['extras']! as Map)['roads'] as List)
            .cast<Map>();
    expect([
      for (final m in roads[1]['marks'] as List) (m as Map)['kind'],
    ], contains('slipOffCurve'));
  });
}
