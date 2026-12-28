/// The Character Creator (non-anime)'s Skin marks page: marks put on the
/// skin one after another, each of the 16 kinds, in an area of the body,
/// placed, sized, turned, mirrored and made fainter; taken off and
/// undone. (What a mark is and how it is painted: character_kit's
/// `skin_marks.dart` and `skin_mark_places.dart`.)
library;

import 'dart:typed_data';

import 'package:character_kit/facet.dart' show PartSlot;
import 'package:character_kit/realistic.dart';
import 'package:material_ui/material_ui.dart';

import '../rows.dart';

/// [d] as the page shows it with a mark in [area] being placed: without
/// what covers it (that stays on the character).
RealisticDesign uncoveredMark(RealisticDesign d, SkinMarkArea area) {
  final off = markCover(d, area);
  if (off.isEmpty) return d;
  return d.copyWith(
    clothes: {
      ...d.clothes,
      for (final s in off)
        s.name: s == PartSlot.hair ? 'low_hair_bald' : LowWear.bare,
    },
  );
}

/// What [d] wears over [area].
List<PartSlot> markCover(RealisticDesign d, SkinMarkArea area) {
  final w = d.wear;
  if (w == null) return const [];
  bool on(PartSlot s) => w.at(s) != null;
  return switch (area.under) {
    'top' when area.id.startsWith('forearm') => [
      if (w.top.cut case final LowTopCut c when c.coversWrists) PartSlot.top,
    ],
    'top' => [if (on(PartSlot.top)) PartSlot.top],
    'bottom' => [
      if (on(PartSlot.bottom)) PartSlot.bottom,
      if (on(PartSlot.socks)) PartSlot.socks,
    ],
    'hat' => [if (on(PartSlot.head)) PartSlot.head],
    'head' => [
      if (on(PartSlot.head)) PartSlot.head,
      if (!const {'low_hair_shaved', 'low_hair_bald'}.contains(w.hair.id))
        PartSlot.hair,
    ],
    _ => const [],
  };
}

/// The page's rows, the mark chosen, and what was there before each
/// change.
class RealisticMarks {
  RealisticMarks({
    required this.design,
    required this.onSet,
    required this.onPreview,
    required this.look,
  });
  final RealisticDesign Function() design;
  final ValueChanged<RealisticDesign> onSet;
  final ValueChanged<RealisticDesign?> onPreview;

  /// Turns the view to the chosen mark's area.
  final VoidCallback look;

  int _at = 0;
  final _was = <(List<SkinMark>, int)>[];

  // The row the last change was made on, and when: a slider's drag is one
  // thing to undo.
  String? _row;
  DateTime _when = DateTime(0);

  List<SkinMark> get _all => design().skinMarks;

  /// Which mark is chosen (0 with none).
  int get at => _at.clamp(0, _all.isEmpty ? 0 : _all.length - 1);
  SkinMark? get chosen => _all.isEmpty ? null : _all[at];
  SkinMarkArea? get area => chosen?.area;

  /// The chosen mark's area in [d] (a preview has it elsewhere).
  SkinMarkArea? areaOf(RealisticDesign d) => d.skinMarks.isEmpty
      ? null
      : d.skinMarks[at.clamp(0, d.skinMarks.length - 1)].area;

  bool get canUndo => _was.isNotEmpty;

  /// Another character is on show: nothing of this one to undo.
  void forget() {
    _was.clear();
    _row = null;
    _at = 0;
  }

  void _change(List<SkinMark> to, {int? at, String? row}) {
    final now = DateTime.now();
    final same =
        row != null &&
        row == _row &&
        now.difference(_when).inMilliseconds < 900;
    if (!same) _was.add((_all, this.at));
    if (_was.length > 60) _was.removeAt(0);
    _row = row;
    _when = now;
    if (at != null) _at = at;
    onSet(design().copyWith(skinMarks: to));
  }

  void undo() {
    if (_was.isEmpty) return;
    final (marks, at) = _was.removeLast();
    _row = null;
    _at = at;
    onSet(design().copyWith(skinMarks: marks));
    look();
  }

  void add() {
    if (_all.length >= SkinMark.most) return;
    final last = chosen;
    _change([
      ..._all,
      SkinMark(
        last?.kind ?? SkinMarkKind.lightFreckles,
        last == null
            ? SkinMarkArea.of('cheekL')!
            // (On the same place on the other side, or the next: never
            // just on top of the last.)
            : SkinMarkArea.all[(SkinMarkArea.all.indexOf(last.area) + 1) %
                  SkinMarkArea.all.length],
      ),
    ], at: _all.length);
    look();
  }

  void remove() {
    final i = at;
    if (_all.isEmpty) return;
    _change([..._all]..removeAt(i), at: i == 0 ? 0 : i - 1);
    look();
  }

  RealisticDesign _with(SkinMark m) =>
      design().copyWith(skinMarks: [..._all]..[at] = m);

  void _put(SkinMark m, {String? row}) =>
      _change([..._all]..[at] = m, row: row);

  static String _signed(double v) {
    final n = (v * 100).round();
    return n > 0 ? '+$n' : '$n';
  }

  static double _step(double v, double by) => (v / by).round() * by;

  List<PageRow> rows() {
    final m = chosen;
    final all = _all;
    final skin = m == null
        ? (1.0, 1.0, 1.0)
        : RFacePainter.of(design().face, design().sex).skin;
    return [
      ActionRow(
        'Add a mark',
        icon: Icons.add,
        value: '${all.length}/${SkinMark.most}',
        enabled: all.length < SkinMark.most,
        run: (_) => add(),
      ),
      ActionRow('Undo', icon: Icons.undo, enabled: canUndo, run: (_) => undo()),
      if (m != null) ...[
        if (all.length > 1)
          ChoiceRow('Which mark', [
            for (final (i, k) in all.indexed)
              Choice(
                '${i + 1}. ${k.kind.label}, ${_lower(k.area.label)}',
                selected: i == at,
                pick: () {
                  _at = i;
                  _row = null;
                  onSet(design());
                  look();
                },
              ),
          ]),
        ChoiceRow(
          'Mark',
          [
            for (final k in SkinMarkKind.values)
              Choice(
                k.label,
                selected: k == m.kind,
                pick: () => _put(m.copyWith(kind: k)),
                preview: () => onPreview(_with(m.copyWith(kind: k))),
                picture: () => SkinMarkTile(k, skin),
              ),
          ],
          endPreview: () => onPreview(null),
          tile: 0.85,
        ),
        ChoiceRow('Area', [
          for (final a in SkinMarkArea.all)
            Choice(
              a.label,
              selected: a == m.area,
              pick: () {
                _put(m.copyWith(area: a, x: 0, y: 0));
                look();
              },
            ),
        ]),
        for (final (label, value, put) in [
          ('Across', m.x, (double v) => m.copyWith(x: v)),
          ('Up and down', m.y, (double v) => m.copyWith(y: v)),
        ])
          NumberRow(
            label,
            value: value,
            min: -1,
            max: 1,
            steps: 40,
            format: _signed,
            onChanged: (v) => _put(put(_step(v, 0.01)), row: label),
          ),
        NumberRow(
          'Size',
          value: m.size,
          min: SkinMark.minSize,
          max: SkinMark.maxSize,
          steps: 40,
          format: (v) => '${(v * 100).round()}%',
          onChanged: (v) => _put(m.copyWith(size: _step(v, 0.01)), row: 'Size'),
        ),
        NumberRow(
          'Turn',
          value: m.turn,
          min: -180,
          max: 180,
          steps: 72,
          format: (v) => '${v.round()}°',
          onChanged: (v) => _put(m.copyWith(turn: _step(v, 1)), row: 'Turn'),
        ),
        NumberRow(
          'Strength',
          value: m.strength,
          min: 0.1,
          max: 1,
          steps: 18,
          format: (v) => '${(v * 100).round()}%',
          onChanged: (v) =>
              _put(m.copyWith(strength: _step(v, 0.01)), row: 'Strength'),
        ),
        SwitchRow(
          'Mirrored',
          value: m.mirror,
          onChanged: (v) => _put(m.copyWith(mirror: v)),
        ),
        ActionRow(
          'Remove this mark',
          icon: Icons.delete_outline,
          run: (_) => remove(),
        ),
        if (markCover(design(), m.area) case final off when off.isNotEmpty)
          NoteRow(
            'Under the ${[for (final s in off) _names[s]].join(' and ')}: '
            'shown here without, still worn.',
          ),
      ] else
        NoteRow('Freckles, moles, stains and scars, anywhere on the skin.'),
    ];
  }

  static const _names = {
    PartSlot.top: 'top',
    PartSlot.bottom: 'bottoms',
    PartSlot.socks: 'socks',
    PartSlot.head: 'hat',
    PartSlot.hair: 'hair',
  };

  static String _lower(String s) => s[0].toLowerCase() + s.substring(1);
}

/// A mark's own picture on [skin].
class SkinMarkTile extends StatelessWidget {
  const SkinMarkTile(this.kind, this.skin, {super.key});
  final SkinMarkKind kind;
  final MarkRgb skin;

  static final _made = <String, Uint8List>{};

  Uint8List get _png {
    if (_made.length > 100) _made.clear();
    return _made.putIfAbsent('${kind.name} $skin', () {
      const n = SkinMarkArt.cell;
      final px = Uint8List(n * n * 4);
      final c = kind.on(skin);
      for (var i = 0; i < n * n; i++) {
        final (a, by) = SkinMarkArt.sheet.at(
          kind,
          (i % n + 0.5) / n,
          (i ~/ n + 0.5) / n,
        );
        int ch(double s, double to, double b) =>
            ((s + ((to * b).clamp(0.0, 1.0) - s) * a) * 255).round().clamp(
              0,
              255,
            );
        px[i * 4] = ch(skin.$1, c.$1, by.$1);
        px[i * 4 + 1] = ch(skin.$2, c.$2, by.$2);
        px[i * 4 + 2] = ch(skin.$3, c.$3, by.$3);
        px[i * 4 + 3] = 255;
      }
      return rPng(px, n, n);
    });
  }

  @override
  Widget build(BuildContext context) =>
      Image.memory(_png, fit: BoxFit.cover, gaplessPlayback: true);
}
