// The handset of the moves on the phone (moves_everyday_phone.dart): the one
// of the Room Creator's slim corded phone, at its own size in every hand,
// with its pictures. The stage shows it while it is off the phone; it is
// written as a prop .glb of its own (held_props.dart).
import 'package:character_kit/facet.dart'
    show AttachPoint, FacetCharacter, facetSortGroup, weaponSortSlack;
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart'
    show roomTextureImage, slimHandsetPieces;

import 'hand_place.dart' show handsetInHand;
import 'moves_everyday.dart' show everydayPhone;

/// The moves that hold it in the right hand, and in the left.
final handsetMoves = _held('right'), handsetLeftMoves = _held('left');

Set<String> _held(String hand) => {
  for (final e in everydayPhone)
    if (e.held.any((h) => h.hand == hand)) e.id,
};

/// When it is in the hand in move [id] (seconds; null: never).
(double, double)? handsetShown(String id) {
  for (final e in everydayPhone) {
    if (e.id != id) continue;
    final h = e.held.first;
    return (h.take ?? 0, h.release ?? e.duration);
  }
  return null;
}

/// The handset: its pieces, numbered as [handsetPicture] knows them.
/// Without [pictures] nothing is drawn, so a file can be written in the
/// background (it takes each piece's picture from [handsetPicture]).
Node phoneHandset({bool pictures = true}) => Node(name: 'handset')
  ..children.addAll([
    for (final (i, p) in slimHandsetPieces().indexed)
      Node(
        name: 'handset $i',
        mesh: p.mesh,
        material: Surface(
          color: p.colour,
          texture: pictures && p.tex != null ? roomTextureImage(p.tex!) : null,
          name: 'handset $i',
        ),
        sortGroup: facetSortGroup,
        sortSlack: weaponSortSlack,
      ),
  ]);

/// The picture (a room texture's id) on the piece named [name].
String? handsetPicture(String name) =>
    slimHandsetPieces()[int.parse(name.split(' ').last)].tex;

/// Puts [set] in the hand of [c] that holds it in move [id].
void holdHandset(FacetCharacter c, Node set, String id, List<AttachPoint> at) {
  dropHandset(c, set);
  final side = handsetLeftMoves.contains(id) ? 'L' : 'R';
  final h = handsetInHand(at.firstWhere((p) => p.name == 'grip_$side'));
  set
    ..position = h.position
    ..rotation = h.rotation
    ..scale = Vector3.all(h.scale);
  c.joints['hand$side']!.children.add(set);
}

/// Takes [set] out of [c]'s hands.
void dropHandset(FacetCharacter c, Node set) {
  c.joints['handR']?.children.remove(set);
  c.joints['handL']?.children.remove(set);
}
