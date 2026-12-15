/// Five showcase rooms, built only from objects the Room Creator has
/// from the owner's photos and packs: a late-'90s teen bedroom, a hi-fi
/// and record listening den, a corner shop's stock room, a garage
/// hangout and a small arcade corner. They load with the other samples.
library;

import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart';
import 'rules.dart';

/// One thing to place: its type, cell, turn, and optionally its flags
/// ([state]) and colourway ([cw]).
class _Put {
  const _Put(this.type, this.x, this.z, this.turn, {this.state, this.cw});
  final String type;
  final int x, z, turn;
  final Map<String, Object?>? state;
  final String? cw;
}

/// [d] with each of [items] placed in turn (a showcase room that does
/// not fit, or names a colourway its type lacks, is a mistake: it
/// throws).
RoomDesign _room(RoomDesign d, List<_Put> items) {
  for (final p in items) {
    final (next, problem) = placeObject(
      d,
      p.type,
      p.x,
      p.z,
      p.turn,
      state: p.state,
    );
    if (next == null) {
      throw StateError('${d.name}: ${p.type} at ${p.x}, ${p.z}: $problem');
    }
    d = next;
    if (p.cw case final cw?) {
      final t = roomObjectType(p.type)!;
      if (!colourwaysOf(t).any((w) => w.id == cw)) {
        throw StateError('${d.name}: ${p.type} has no colourway $cw');
      }
      final o = d.objects.last;
      d = d.copyWith(
        objects: [
          for (final x in d.objects)
            if (x.id == o.id) x.copyWith(colourway: () => cw) else x,
        ],
      );
    }
  }
  return d;
}

const _on = <String, Object?>{'on': true};
const _off = <String, Object?>{'on': false};

/// A late-'90s teen bedroom: the bed in the back corner under fairy
/// lights, a crate for a nightstand with the clock radio, the door desk
/// under the window with the see-through computer and the phone, an
/// inflatable chair on the round rug facing the little TV and its
/// console, CDs by the bed, clothes dropped where they came off, posters
/// and stickers over every wall.
final RoomDesign teenBedroomShowcase = _room(
  const RoomDesign(
    name: 'Teen bedroom, 1999',
    width: 10,
    depth: 9,
    height: 2.5,
    floor: 'pkCarpet',
    walls: 'phPaperLilac',
    ceiling: 'phPaperCeiling',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.back,
        at: 7,
        width: 2,
        style: 'entry',
        hingeLeft: false,
      ),
      RoomOpening(
        id: 'window1',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 4,
        width: 3,
        style: 'slider',
      ),
    ],
  ),
  [
    const _Put('skRug', 4, 3, 0, cw: 'tangerine'),
    const _Put('skBed', 0, 0, 0, state: {'alt': true}, cw: 'bubblegum'),
    const _Put('skCratePurple', 2, 0, 0),
    const _Put('vtClockRadio', 2, 0, 0, cw: 'clearGrape'),
    // The desk under the window.
    const _Put('skDoorDesk', 3, 0, 0),
    const _Put('skConeLamp', 3, 0, 0, state: _on, cw: 'limeVinyl'),
    const _Put('ctAllInOne', 4, 0, 0, cw: 'clearBlueberry'),
    const _Put('tpSlimCase', 6, 1, 0, cw: 'aqua'),
    const _Put('skChair', 4, 2, 2),
    // The TV corner.
    const _Put('skCratePink', 9, 3, 0),
    const _Put('skCrt', 9, 3, 3, state: _on, cw: 'putty'),
    const _Put('skConsole', 8, 4, 3),
    const _Put('skGamepad', 7, 5, 3),
    const _Put('skBeanbagRing', 4, 4, 1, cw: 'pinkTeal'),
    // CDs and music by the bed.
    const _Put('sgCdAcrylic', 2, 1, 0, cw: 'pink'),
    const _Put('agBoomBall', 2, 4, 1, cw: 'limePurple'),
    const _Put('tpJewelCase', 3, 5, 0),
    const _Put('tpCassette', 3, 3, 0),
    const _Put('sdCanOpen', 6, 6, 0, cw: 'tangerine'),
    const _Put('sdCanCrushed', 7, 7, 0, cw: 'tangerine'),
    // Storage on the left wall.
    const _Put('skBookcase', 0, 6, 1, cw: 'grapeSoda'),
    const _Put('skBookcase', 0, 7, 1, cw: 'grapeSoda'),
    const _Put('skPlant', 0, 6, 1),
    const _Put('books', 0, 7, 1),
    // Clothes where they came off.
    const _Put('skHoodie', 2, 6, 0),
    const _Put('skSocks', 6, 7, 0),
    const _Put('skTee', 8, 2, 0),
    const _Put('skPendant', 4, 4, 0, state: _off, cw: 'bubblegum'),
    // The walls.
    const _Put('grLights', 0, 0, 1, state: _on),
    const _Put('skPoster_skater', 0, 0, 0),
    const _Put('skSticker_star', 2, 0, 0),
    const _Put('skPoster_cat', 9, 0, 0),
    const _Put('skSticker_sun', 9, 6, 3),
    const _Put('skPoster_star', 9, 1, 3),
    const _Put('skPoster_bolt', 9, 3, 3),
    const _Put('dc_stickers', 9, 4, 3),
    const _Put('skPoster_bridge', 2, 8, 2),
    const _Put('skPoster_flame', 5, 8, 2),
    const _Put('skSticker_alien', 7, 8, 2),
  ],
);

/// The showcase rooms, in order.
List<RoomDesign> get showcaseRooms => [teenBedroomShowcase];
