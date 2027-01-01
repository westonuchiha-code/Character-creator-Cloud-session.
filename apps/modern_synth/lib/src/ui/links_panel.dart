// Connections: what moves what. The page lists them all; a knob's own
// window shows and makes the ones that move it.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'look.dart';
import 'watch.dart';

const _color = Look.violet;

final sectionNames = {
  'blend': 'Two sounds',
  'voice': 'Whole sound',
  'draw1': 'Drawn curve 1',
  'draw2': 'Drawn curve 2',
  'scale': 'Scale and tuning',
  'chord': 'Chord',
  for (var i = 1; i < 4; i++) 'osc$i': 'Oscillator $i',
  'mix': 'Mix',
  'fm': 'FM',
  for (var i = 1; i < 7; i++) 'op$i': 'FM operator $i',
  'morph': 'Morphing wave',
  'string': 'String',
  'blow': 'Bow and breath',
  'filter': 'Filter',
  'filter2': 'Second filter',
  'amp': 'Loudness envelope',
  'fenv': 'Filter envelope',
  'menv': 'Third envelope',
  'lfo1': 'Wobble 1',
  'lfo2': 'Wobble 2',
  'grain': 'Grains',
  'rec': 'Recording',
  'dirt': 'Overdrive',
  'eq': 'Tone',
  'ensemble': 'Ensemble',
  'phaser': 'Phaser',
  'crush': 'Crush',
  'vowel': 'Vowel',
  'shift': 'Shift',
  'flanger': 'Flanger',
  'rotor': 'Rotary speaker',
  'chop': 'Chop',
  'squeeze': 'Squeeze',
  'echo': 'Echo',
  'room': 'Reverb',
};

String _part(String section) => sectionNames[section] ?? sections[section]!;

/// A control's label, where its section's name is beside it.
String _label(Param p) => p.label == _part(p.section) ? 'Amount' : p.label;

/// "Echo: Amount", "Filter: Cutoff".
String controlName(Param p) => '${_part(p.section)}: ${_label(p)}';

String moverName(String id) => movers.firstWhere((m) => m.id == id).label;

/// The two ends [p] is moved between by every link on it, 0 to 1; null
/// when nothing moves it.
(double, double)? movedRange(SynthController c, Param p) {
  final on = c.links.where((l) => l.to == p.id && l.by != 0);
  if (on.isEmpty) return null;
  final at = toUnit(p, c[p.id]);
  var lo = at, hi = at;
  for (final l in on) {
    final (a, b) = l.reach(p, c[p.id]);
    lo += toUnit(p, a) - at;
    hi += toUnit(p, b) - at;
  }
  return (lo.clamp(0.0, 1.0), hi.clamp(0.0, 1.0));
}

/// Asks for something that moves. The answer is null when nothing was
/// chosen, and '' for [none].
Future<String?> pickMover(
  BuildContext context, {
  required String title,
  String? none,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetTitle(title),
          if (none != null)
            ListTile(
              key: const ValueKey('mover:none'),
              title: Text(none),
              onTap: () => Navigator.pop(context, ''),
            ),
          for (final m in movers)
            ListTile(
              key: ValueKey('mover:${m.id}'),
              dense: true,
              title: Text(m.label, style: const TextStyle(fontSize: 15)),
              subtitle: Text(
                m.about,
                style: const TextStyle(color: Look.dim, fontSize: 12.5),
              ),
              onTap: () => Navigator.pop(context, m.id),
            ),
          const SizedBox(height: 10),
        ],
      ),
    ),
  ),
);

/// Asks for a control to be moved.
Future<String?> pickTarget(BuildContext context, SynthController c) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SheetTitle('What should it move?'),
              for (final s in sections.keys)
                // Only the first of two sounds moves the slider between.
                if (s != 'zone' &&
                    s != 'pad' &&
                    s != 'scale' &&
                    s != 'chord' &&
                    !listRows.containsKey(s) &&
                    (s != 'blend' || c.second != null && c.side == 0))
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: ValueKey('part:$s'),
                      title: Text(
                        _part(s),
                        style: const TextStyle(fontSize: 15),
                      ),
                      dense: true,
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final p in params)
                              if (p.section == s && Link.canMove(p))
                                _Button(
                                  key: ValueKey('to:${p.id}'),
                                  text: _label(p),
                                  onTap: () => Navigator.pop(context, p.id),
                                ),
                          ],
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    ),
  );
}

class _Button extends StatelessWidget {
  const _Button({
    super.key,
    required this.text,
    required this.onTap,
    this.color = Look.text,
  });

  final String text;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: Look.well,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Look.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A slider's track lit from its middle, as it goes both ways.
class _FromMiddle extends SliderTrackShape with BaseSliderTrackShape {
  const _FromMiddle();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final track = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
    );
    final round = Radius.circular(track.height / 2);
    final canvas = context.canvas
      ..drawRRect(
        RRect.fromRectAndRadius(track, round),
        Paint()..color = sliderTheme.inactiveTrackColor!,
      );
    final lit = Paint()..color = sliderTheme.activeTrackColor!;
    final middle = track.center;
    canvas
      ..drawRect(
        Rect.fromPoints(
          Offset(middle.dx, track.top),
          Offset(thumbCenter.dx, track.bottom),
        ),
        lit,
      )
      ..drawRect(Rect.fromCenter(center: middle, width: 2, height: 9), lit);
  }
}

/// One connection: what moves, what it moves, how far. [inKnob] when it
/// is shown in the moved control's own window.
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.c,
    required this.index,
    this.inKnob = false,
  });

  final SynthController c;
  final int index;
  final bool inKnob;

  Future<void> _from(BuildContext context) async {
    final m = await pickMover(context, title: 'What should move it?');
    if (m != null) c.setLink(index, c.links[index].copyWith(from: m));
  }

  Future<void> _to(BuildContext context) async {
    final p = await pickTarget(context, c);
    if (p != null) c.setLink(index, c.links[index].copyWith(to: p));
  }

  Future<void> _through(BuildContext context) async {
    final m = await pickMover(
      context,
      title: 'What decides how much?',
      none: 'Nothing: always all of it',
    );
    if (m == null) return;
    final l = c.links[index];
    c.setLink(index, m == '' ? l.withoutThrough() : l.copyWith(through: m));
  }

  @override
  Widget build(BuildContext context) => Watch<(Link?, double, bool)>(
    on: c,
    pick: () {
      final l = index < c.links.length ? c.links[index] : null;
      return (l, l == null ? 0 : c[l.to], c['voice.wheel'] > 0);
    },
    builder: (context, v) {
      final l = v.$1;
      if (l == null) return const SizedBox();
      final p = paramById[l.to]!;
      final (lo, hi) = l.reach(p, v.$2);
      final wheel = l.from == 'wheel' || l.through == 'wheel';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Button(
                      key: ValueKey('link:$index:from'),
                      text: moverName(l.from),
                      color: _color,
                      onTap: () => _from(context),
                    ),
                    if (!inKnob) ...[
                      const Text('moves', style: Look.label),
                      _Button(
                        key: ValueKey('link:$index:to'),
                        text: controlName(p),
                        onTap: () => _to(context),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('link:$index:remove'),
                tooltip: 'Remove',
                onPressed: () => c.removeLink(index),
                icon: const Icon(Icons.close, size: 20, color: Look.dim),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _color,
              inactiveTrackColor: Look.line,
              thumbColor: _color,
              trackHeight: 3,
              trackShape: const _FromMiddle(),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
            ),
            child: Slider(
              key: ValueKey('link:$index:by'),
              min: -1,
              max: 1,
              value: l.by,
              semanticFormatterCallback: (v) => '${(v * 100).round()}%',
              onChanged: (v) => c.turnLink(index, v.abs() < 0.02 ? 0 : v),
              onChangeEnd: (_) => c.letGo(),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(
                l.by == 0
                    ? 'Slide to choose how far'
                    : '${showValue(p, lo)} to ${showValue(p, hi)}',
                key: ValueKey('link:$index:reach'),
                style: Look.value.copyWith(
                  color: l.by == 0 ? Look.dim : Look.text,
                  fontSize: 12.5,
                ),
              ),
              InkWell(
                key: ValueKey('link:$index:through'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => _through(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          l.through == null
                              ? 'Always'
                              : 'As much as: ${moverName(l.through!)}',
                          style: Look.value.copyWith(
                            color: _color,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const Icon(Icons.expand_more, size: 17, color: _color),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (wheel && v.$3)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: ValueKey('link:$index:novibrato'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: _color,
                ),
                onPressed: () => c.setAll({'voice.wheel': 0}),
                child: const Text('The wheel also adds vibrato. Turn that off'),
              ),
            ),
        ],
      );
    },
  );
}

/// The connections that move one control, in its own window.
class KnobLinks extends StatelessWidget {
  const KnobLinks({super.key, required this.c, required this.param});

  final SynthController c;
  final Param param;

  @override
  Widget build(BuildContext context) => Watch<String>(
    on: c,
    pick: () => [
      for (final (i, l) in c.links.indexed)
        if (l.to == param.id) i,
      if (c.links.length < Link.most) '+',
    ].join(' '),
    builder: (context, at) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final i in at.split(' '))
          if (int.tryParse(i) case final int index)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinkRow(c: c, index: index, inKnob: true),
            ),
        if (at.contains('+'))
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('move-this'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: _color,
              ),
              onPressed: () async {
                final m = await pickMover(
                  context,
                  title: 'What should move it?',
                );
                if (m == null) return;
                c.addLink(Link(m, param.id, firstReach(c, param)));
              },
              icon: const Icon(Icons.cable, size: 18),
              label: const Text('Let something move it'),
            ),
          ),
      ],
    ),
  );
}

/// How far a new connection goes: enough to be heard, towards the side
/// with room.
double firstReach(SynthController c, Param p) =>
    toUnit(p, c[p.id]) > 0.7 ? -0.3 : 0.3;

/// The page with all of them.
class LinksPanel extends StatelessWidget {
  const LinksPanel({super.key, required this.c});

  final SynthController c;

  Future<void> _add(BuildContext context) async {
    HapticFeedback.selectionClick();
    final from = await pickMover(context, title: 'What should do the moving?');
    if (from == null || !context.mounted) return;
    final to = await pickTarget(context, c);
    if (to == null) return;
    c.addLink(Link(from, to, firstReach(c, paramById[to]!)));
  }

  @override
  Widget build(BuildContext context) => Watch<int>(
    on: c,
    pick: () => c.links.length,
    builder: (context, n) => LayoutBuilder(
      builder: (context, box) {
        final cols = (box.maxWidth / 360).floor().clamp(1, 3);
        const gap = 10.0;
        final width = (box.maxWidth - gap * (cols - 1)) / cols;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
              child: Text(
                n == 0
                    ? 'Let anything move anything: how hard you press a key '
                          'can change the echo, a wobble can sweep the reverb.'
                    : 'What moves what. The slider says how far, and which '
                          'way.',
                style: const TextStyle(color: Look.dim, height: 1.35),
              ),
            ),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < n; i++)
                  Container(
                    key: ValueKey('link:$i'),
                    width: width,
                    decoration: BoxDecoration(
                      color: Look.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Look.line),
                    ),
                    padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
                    child: LinkRow(c: c, index: i),
                  ),
              ],
            ),
            if (n < Link.most)
              Padding(
                padding: EdgeInsets.only(top: n == 0 ? 0 : 12),
                child: OutlinedButton.icon(
                  key: const ValueKey('link-add'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Look.text,
                    backgroundColor: _color.withValues(alpha: 0.16),
                    side: const BorderSide(color: _color),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                  onPressed: () => _add(context),
                  icon: const Icon(Icons.cable, size: 18, color: _color),
                  label: const Text('Add a connection'),
                ),
              ),
          ],
        );
      },
    ),
  );
}
