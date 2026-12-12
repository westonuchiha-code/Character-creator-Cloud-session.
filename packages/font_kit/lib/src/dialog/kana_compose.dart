import '../glyph.dart';
import 'hiragana.dart';
import 'katakana.dart';
import 'katakana_small.dart';

const _dakuten = ['.#.#', '.#.#', '#.#.'];
const _handakuten = ['.##.', '#..#', '.##.'];

/// Small kana: drawn dot by dot, bottom row on the baseline row, to the left.
void addSmallKana(Map<int, Glyph> glyphs) {
  for (final m in [hiraganaSmall, katakanaSmall]) {
    m.forEach((k, v) {
      final rows = v.trim().split('\n').map((l) => l.trim()).toList();
      glyphs[k.runes.first] = Glyph.parse(
        rows.join('/'),
        top: 11 - rows.length,
        left: 1,
        advance: 12,
      );
    });
  }
}

/// Voiced (dakuten) and half-voiced (handakuten) kana: the base kana with
/// its top right corner cleared and the mark drawn there.
void addVoicedKana(Map<int, Glyph> glyphs) {
  void make(String voiced, String bases, List<String> mark) {
    final vs = voiced.runes.toList(), bs = bases.runes.toList();
    for (var i = 0; i < vs.length; i++) {
      final shape = hiraganaVoicedShape[String.fromCharCode(bs[i])];
      final base = shape == null
          ? glyphs[bs[i]]!
          : Glyph.parse(
              shape.trim().split('\n').map((l) => l.trim()).join('/'),
              top: 1,
              advance: 12,
            );
      glyphs[vs[i]] = _withMark(base, mark);
    }
  }

  make(hiraganaVoiced, hiraganaVoicedBase, _dakuten);
  make(katakanaVoiced, katakanaVoicedBase, _dakuten);
  make(hiraganaHalfVoiced, hiraganaHalfVoicedBase, _handakuten);
  make(katakanaHalfVoiced, katakanaHalfVoicedBase, _handakuten);
}

Glyph _withMark(Glyph base, List<String> mark) {
  // Work in cell rows: the base starts at row [base.top] (1).
  final h = base.top + base.height;
  final grid = List.generate(h, (_) => List<bool>.filled(11, false));
  for (var y = 0; y < base.height; y++) {
    for (var x = 0; x < base.width; x++) {
      if (base.ink(x, y)) grid[base.top + y][x] = true;
    }
  }
  // Clear room (with a dot of space) around the mark.
  for (var y = 0; y <= 3 && y < h; y++) {
    for (var x = 6; x < 11; x++) {
      grid[y][x] = false;
    }
  }
  for (var y = 0; y < mark.length; y++) {
    for (var x = 0; x < mark[y].length; x++) {
      if (mark[y][x] == '#') grid[y][7 + x] = true;
    }
  }
  final rows = grid.map((r) => r.map((b) => b ? '#' : '.').join()).join('/');
  return Glyph.parse(rows, top: 0, advance: base.advance);
}
