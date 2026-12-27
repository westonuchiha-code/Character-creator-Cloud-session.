// Pieces for a party's faces, from the owner's JRPG pictures
// (2026-12-26): a round face badge and a small head frame for a row of
// party heads. Both are blank: a game draws its own faces into the
// windows.
import 'icons.dart' show iconInk;
import 'piece.dart';

const _ink = iconInk;
const _plateLit = 0xFF4A4E64, _deep = 0xFF16141E;
const _gold = 0xFFFFE14A;
const _off = 0xFF34343E;
const _red = 0xFFEE3E3E;

/// A round face badge, 28 x 28: a ring round a window (16 x 16 at 6, 6).
Px _faceBadge(int ring) {
  final p = Px(28, 28);
  const rows = [9, 7, 5, 4, 3, 2, 2, 1, 1, 0, 0, 0, 0, 0];
  for (var y = 0; y < 28; y++) {
    final r = rows[y < 14 ? y : 27 - y];
    p.hline(r, 27 - r, y, _ink);
    if (y > 0 && y < 27) {
      final r1 =
          rows[(y < 14 ? y : 27 - y) - 1 < 0 ? 0 : (y < 14 ? y : 27 - y) - 1];
      final a = (r > r1 ? r : r1) + 1;
      if (a <= 27 - a) p.hline(a, 27 - a, y, ring);
    }
  }
  return p
    ..box(5, 5, 22, 22, _ink)
    ..box(6, 6, 21, 21, _deep);
}

/// A head frame, 14 x 14, for a row of party heads: a window (10 x 10
/// at 2, 2).
Px _headFrame(int rim) => Px(14, 14)
  ..box(0, 0, 13, 13, _ink)
  ..box(1, 1, 12, 12, rim)
  ..box(2, 2, 11, 11, _deep);

/// The party's face pieces (their own colours, the same in every
/// theme).
List<UiPiece> partyPieces() => [
  UiPiece(
    id: 'face_badge',
    group: 'Battle',
    kind: UiKind.variants,
    frames: [_faceBadge(_plateLit), _faceBadge(_gold), _faceBadge(_red)],
    frameNames: const ['idle', 'lead', 'hurt'],
    about:
        'A round badge for a face (16 x 16 at 6, 6): idle, the leader, '
        'and hurt',
  ),
  UiPiece(
    id: 'party_head',
    group: 'Battle',
    kind: UiKind.variants,
    frames: [
      _headFrame(_plateLit),
      _headFrame(_gold),
      _headFrame(_red),
      _headFrame(_off),
    ],
    frameNames: const ['ok', 'turn', 'hurt', 'down'],
    about:
        'A small frame for a row of party heads: the head goes in '
        '10 x 10 at 2, 2',
  ),
];
