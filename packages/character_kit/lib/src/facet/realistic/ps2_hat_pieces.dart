part of 'ps2_shape.dart';

// What stands on a hat: horns, eyes, a propeller, a fish. Each is one tube
// along a line of points, with a small picture of its own.

/// How a piece is painted (`ps2_piece_paint.dart`).
enum LowPieceStuff {
  /// Cloth in one of the hat's colours, or in two, half and half.
  cloth,
  halves,

  /// A metal bell.
  bell,

  /// An eye looking forward.
  eye,

  /// Hard and shiny.
  gloss,

  /// Scales over a pale belly; a fin's rays.
  scales,
  fin,

  /// A taco: its shell, and what is in it.
  taco,

  /// A pompom's fur, its tips in the second colour; a thin cord.
  fluff,
  cord,

  /// Bands of two colours along it; a towel's loops, twisted.
  bands,
  towel,
}

class LowHatPiece {
  const LowHatPiece(
    this.path, {
    this.stuff = LowPieceStuff.cloth,
    this.color = 0,
    this.second = 1,
    this.sides = 6,
    this.pair = false,
  });

  /// Five numbers a ring: its middle ([x] to the figure's left, height over
  /// the chin, [z] before the head's middle), half its width, half its
  /// height; all in the head's own height.
  final List<double> path;
  final LowPieceStuff stuff;

  /// Which of the hat's colours it is in.
  final int color, second;
  final int sides;

  /// Whether there is one on either side.
  final bool pair;
}

extension Ps2HatPieces on Ps2Model {
  /// Where on the hat's picture piece [i] is.
  static PRect _pieceRect(int i) => PRect(64.0 * (i % 8), 448, 64, 64);

  void _hatPieces(LowHat s) {
    final k = f.headH;
    int c(V3 p) => _c(p, const {FJ.head: 1}, head: 1);
    for (final (i, piece) in s.pieces.indexed) {
      final v = piece.path, n = v.length ~/ 5;
      for (final way in piece.pair ? const [1.0, -1.0] : const [1.0]) {
        V3 mid(int j) => (
          v[j * 5] * way * k,
          f.chinY + v[j * 5 + 1] * k,
          f.headZ + v[j * 5 + 2] * k,
        );
        _sheet(
          'piece$i',
          _pieceRect(i),
          [
            for (var j = 0; j < n; j++)
              () {
                final along = _unit(
                  _sub(mid(math.min(j + 1, n - 1)), mid(math.max(j - 1, 0))),
                );
                final up = along.$2.abs() > 0.9
                    ? const (0.0, 0.0, 1.0)
                    : const (0.0, 1.0, 0.0);
                final side = _unit(_cross(up, along));
                final over = _cross(along, side);
                final w = v[j * 5 + 3] * k, h = v[j * 5 + 4] * k;
                if (w < 1e-4 && h < 1e-4) {
                  final tip = c(mid(j));
                  return List.filled(piece.sides + 1, tip);
                }
                final row = [
                  for (var q = 0; q < piece.sides; q++)
                    () {
                      final a = 2 * math.pi * q / piece.sides;
                      return c(
                        _add(
                          mid(j),
                          _add(
                            _mul(side, w * math.sin(a) * way),
                            _mul(over, h * math.cos(a)),
                          ),
                        ),
                      );
                    }(),
                ];
                return row..add(row.first);
              }(),
          ],
          colP: [for (var q = 0; q <= piece.sides; q++) q * 360 / piece.sides],
          rowP: [for (var j = 0; j < n; j++) j / (n - 1)],
          into: hatSheets,
        );
      }
    }
  }
}
