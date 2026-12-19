// A jacket's cloth finish (painted, photo, redrawn) wherever it is worn:
// over a top (the 'outer' finish, the Jacket page's Finish row), as the
// top itself (the 'top' finish, the Top page's), and in the equip set's
// zipped jacket piece (the jacket's own finish, never the top's). The
// finish is painted on the pages the .glbs carry. Every base.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bare_body_test.dart' show bareBases;

/// The jackets whose finish shows worn over a top.
List<TopPart> _finishedJackets() {
  final out = <TopPart>[];
  for (final o in FacetParts.inSlot(PartSlot.top).whereType<TopPart>()) {
    if (!o.isOuter || o.isClear || o.overTop) continue;
    final base = facetBaseDesigns.where((b) => o.fitsBody(b.body)).first;
    final d = base.copyWith(top: 'tee_long_pocket', outer: o.id);
    final looks = {
      for (final f in FabricFinish.values)
        _page(d.copyWith(finishes: {'outer': f})),
    };
    if (looks.length > 1) out.add(o);
  }
  return out;
}

String _page(CharacterDesign d) =>
    Object.hashAll(FacetModel.build(d.toSpec()).bodyPage).toString();

String _piece(CharacterDesign d) {
  final p = equipPiece(d, pieceOuter)!;
  return Object.hashAll(Uint8List.view(p.texture.buffer)).toString();
}

/// A finish other than [f].
FabricFinish _other(FabricFinish f) =>
    f == FabricFinish.painted ? FabricFinish.photo : FabricFinish.painted;

void main() {
  final jackets = _finishedJackets();

  test('the jackets with a finish', () {
    expect(jackets.length, greaterThanOrEqualTo(5));
  });

  for (final (name, base) in bareBases()) {
    test('$name: a jacket is finished where it is worn', () {
      for (final j in jackets.where((j) => j.fitsBody(base.body))) {
        final why = '${j.id} on $name';
        final other = _other(j.defaultFinish);
        // As the top itself: the Top page's finish.
        final asTop = base.copyWith(top: j.id);
        final own = _page(asTop);
        expect(
          own,
          _page(asTop.copyWith(finishes: {'top': j.defaultFinish})),
          reason: '$why: as the top, its own finish',
        );
        expect(
          _page(asTop.copyWith(finishes: {'top': other})),
          isNot(own),
          reason: '$why: as the top, the Top finish shows',
        );
        // Zipped over a top: the Jacket page's finish, in the creator and
        // in the equip set's piece; the top's finish does not touch it.
        final over = base.copyWith(top: 'tee_long_pocket', outer: j.id);
        final piece = _piece(over);
        expect(
          _piece(over.copyWith(finishes: {'outer': other})),
          isNot(piece),
          reason: '$why: the equip piece takes the jacket\'s finish',
        );
        expect(
          _piece(over.copyWith(finishes: {'outer': j.defaultFinish})),
          piece,
          reason: '$why: the equip piece in its own finish',
        );
        expect(
          _piece(over.copyWith(finishes: {'top': other})),
          piece,
          reason: '$why: the top\'s finish is not the jacket\'s',
        );
      }
    });
  }
}
