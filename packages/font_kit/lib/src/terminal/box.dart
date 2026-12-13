import '../forge/bmp.dart';
import '../glyph.dart';

/// Columns of a vertical line of kind [k] (1 single, 2 double) in the 8 x 16
/// cell, and rows of a horizontal one.
List<int> _vc(int k) => k == 2 ? const [2, 4] : const [3];
List<int> _hr(int k) => k == 2 ? const [6, 8] : const [7];

/// Box-drawing characters and blocks on the 8 x 16 grid. Single lines are
/// one dot wide along column 3 (vertical) and row 7 (horizontal); double
/// lines are two such lines, columns 2 and 4 and rows 6 and 8, with a gap
/// between them. Every piece runs to the edge of the cell, so neighbouring
/// cells join without a break.
///
/// [boxArms] gives each character's four arms (up, down, left, right):
/// 0 none, 1 single, 2 double.
const boxArms = <String, List<int>>{
  '─': [0, 0, 1, 1],
  '│': [1, 1, 0, 0],
  '┌': [0, 1, 0, 1],
  '┐': [0, 1, 1, 0],
  '└': [1, 0, 0, 1],
  '┘': [1, 0, 1, 0],
  '├': [1, 1, 0, 1],
  '┤': [1, 1, 1, 0],
  '┬': [0, 1, 1, 1],
  '┴': [1, 0, 1, 1],
  '┼': [1, 1, 1, 1],
  '═': [0, 0, 2, 2],
  '║': [2, 2, 0, 0],
  '╔': [0, 2, 0, 2],
  '╗': [0, 2, 2, 0],
  '╚': [2, 0, 0, 2],
  '╝': [2, 0, 2, 0],
  '╠': [2, 2, 0, 2],
  '╣': [2, 2, 2, 0],
  '╦': [0, 2, 2, 2],
  '╩': [2, 0, 2, 2],
  '╬': [2, 2, 2, 2],
  '╒': [0, 1, 0, 2],
  '╓': [0, 2, 0, 1],
  '╕': [0, 1, 2, 0],
  '╖': [0, 2, 1, 0],
  '╘': [1, 0, 0, 2],
  '╙': [2, 0, 0, 1],
  '╛': [1, 0, 2, 0],
  '╜': [2, 0, 1, 0],
  '╞': [1, 1, 0, 2],
  '╟': [2, 2, 0, 1],
  '╡': [1, 1, 2, 0],
  '╢': [2, 2, 1, 0],
  '╤': [0, 1, 2, 2],
  '╥': [0, 2, 1, 1],
  '╧': [1, 0, 2, 2],
  '╨': [2, 0, 1, 1],
  '╪': [1, 1, 2, 2],
  '╫': [2, 2, 1, 1],
};

Bmp _boxPiece(int up, int down, int left, int right) {
  final b = Bmp();
  final vAny = up != 0 || down != 0, hAny = left != 0 || right != 0;
  final vk = up >= down ? up : down, hk = left >= right ? left : right;

  void vert(int c, int y0, int y1) {
    for (var y = y0; y <= y1; y++) {
      b.add(c, y);
    }
  }

  void horiz(int r, int x0, int x1) {
    for (var x = x0; x <= x1; x++) {
      b.add(x, r);
    }
  }

  if (up != 0) {
    for (final c in _vc(up)) {
      final int side = c < 3 ? left : (c > 3 ? right : 0);
      int stop;
      if (c == 3) {
        if (down != 0) {
          stop = 7;
        } else if (left != 0 && right != 0) {
          stop = _hr(hk).first;
        } else if (hAny) {
          stop = _hr(hk).last;
        } else {
          stop = 7;
        }
      } else if (side != 0) {
        stop = _hr(side).first;
      } else if (down != 0) {
        stop = 7;
      } else if (hAny) {
        stop = _hr(hk).last;
      } else {
        stop = 7;
      }
      vert(c, 0, stop);
    }
  }
  if (down != 0) {
    for (final c in _vc(down)) {
      final int side = c < 3 ? left : (c > 3 ? right : 0);
      int start;
      if (c == 3) {
        if (up != 0) {
          start = 8;
        } else if (left != 0 && right != 0) {
          start = _hr(hk).last;
        } else if (hAny) {
          start = _hr(hk).first;
        } else {
          start = 8;
        }
      } else if (side != 0) {
        start = _hr(side).last;
      } else if (up != 0) {
        start = 8;
      } else if (hAny) {
        start = _hr(hk).first;
      } else {
        start = 8;
      }
      vert(c, start, 15);
    }
  }
  if (left != 0) {
    for (final r in _hr(left)) {
      int stop;
      if (r == 7) {
        if (up != 0 && down != 0) {
          stop = _vc(up).first;
        } else if (vAny) {
          stop = _vc(vk).last;
        } else {
          stop = 3;
        }
      } else {
        final side = r < 7 ? up : down;
        if (side != 0) {
          stop = _vc(side).first;
        } else if (right != 0) {
          stop = 3;
        } else if (vAny) {
          stop = _vc(vk).last;
        } else {
          stop = 3;
        }
      }
      horiz(r, 0, stop);
    }
  }
  if (right != 0) {
    for (final r in _hr(right)) {
      int start;
      if (r == 7) {
        if (up != 0 && down != 0) {
          start = _vc(up).last;
        } else if (vAny) {
          start = _vc(vk).first;
        } else {
          start = 4;
        }
      } else {
        final side = r < 7 ? up : down;
        if (side != 0) {
          start = _vc(side).last;
        } else if (left != 0) {
          start = 4;
        } else if (vAny) {
          start = _vc(vk).first;
        } else {
          start = 4;
        }
      }
      horiz(r, start, 7);
    }
  }
  // A single line crossing a double one runs straight through.
  if (up == 1 && down == 1 && (left == 2 || right == 2)) vert(3, 0, 15);
  if (left == 1 && right == 1 && (up == 2 || down == 2)) horiz(7, 0, 7);
  return b;
}

/// Adds the box-drawing set, the shades (░▒▓), blocks and a black square.
void addBoxDrawing(Map<int, Glyph> glyphs) {
  boxArms.forEach((ch, a) {
    glyphs[ch.runes.first] = _boxPiece(
      a[0],
      a[1],
      a[2],
      a[3],
    ).toGlyph(advance: 8);
  });

  Bmp fill(
    bool Function(int x, int y) on, {
    int y0 = 0,
    int y1 = 15,
    int x0 = 0,
    int x1 = 7,
  }) {
    final b = Bmp();
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (on(x, y)) b.add(x, y);
      }
    }
    return b;
  }

  bool light(int x, int y) => (x + 2 * (y % 2)) % 4 == 0;
  glyphs[0x2591] = fill(light).toGlyph(advance: 8);
  glyphs[0x2592] = fill((x, y) => (x + y) % 2 == 0).toGlyph(advance: 8);
  glyphs[0x2593] = fill((x, y) => !light(x, y)).toGlyph(advance: 8);
  glyphs[0x2588] = fill((x, y) => true).toGlyph(advance: 8);
  glyphs[0x2580] = fill((x, y) => true, y1: 7).toGlyph(advance: 8);
  glyphs[0x2584] = fill((x, y) => true, y0: 8).toGlyph(advance: 8);
  glyphs[0x258C] = fill((x, y) => true, x1: 3).toGlyph(advance: 8);
  glyphs[0x2590] = fill((x, y) => true, x0: 4).toGlyph(advance: 8);
  glyphs[0x25A0] = fill(
    (x, y) => true,
    x0: 1,
    x1: 6,
    y0: 4,
    y1: 11,
  ).toGlyph(advance: 8);
}
