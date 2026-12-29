// The panel's pages. Each is a set of modules, and each module lists its
// controls by id from the engine's list, so a control added there shows
// up here by itself.
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'controls.dart';
import 'effect_strip.dart';
import 'curves.dart';
import 'drawn_panel.dart';
import 'look.dart';
import 'only_this.dart';
import 'watch.dart';

class SynthPage {
  const SynthPage(this.id, this.title, this.color);

  final String id, title;
  final Color color;
}

const synthPages = [
  SynthPage('main', 'Main', Look.pearl),
  SynthPage('osc', 'Oscillators', Look.gold),
  SynthPage('fm', 'FM', Look.gold),
  SynthPage('morph', 'Morphing wave', Look.gold),
  SynthPage('string', 'String', Look.gold),
  SynthPage('blow', 'Bow & breath', Look.gold),
  SynthPage('filter', 'Filter', Look.coral),
  SynthPage('env', 'Envelopes', Look.mint),
  SynthPage('motion', 'Motion', Look.violet),
  SynthPage('steps', 'Patterns', Look.mint),
  SynthPage('scale', 'Scale & chords', Look.mint),
  SynthPage('draw', 'Drawn curves', Look.violet),
  SynthPage('links', 'Connections', Look.violet),
  SynthPage('layers', 'Layers', Look.sky),
  SynthPage('blend', 'Two sounds', Look.coral),
  SynthPage('rec', 'Recording', Look.sky),
  SynthPage('fx', 'Effects', Look.rose),
  SynthPage('voice', 'Voice', Look.pearl),
];

enum Picture { none, filter, envelope, wiring, morph, string }

class Module {
  const Module(
    this.title,
    this.color,
    this.ids, {
    this.picture = Picture.none,
    this.where = 'ctl',
    this.names = const {},
  });

  final String title;
  final Color color;
  final List<String> ids;
  final Picture picture;

  /// The front of its controls' keys (see [controlKey]).
  final String where;

  /// Names for controls that would read alike here, by id.
  final Map<String, String> names;
}

final _pageOfSection = {
  'zone': 'layers',
  'blend': 'blend',
  'osc1': 'osc',
  'osc2': 'osc',
  'osc3': 'osc',
  'mix': 'osc',
  'fm': 'fm',
  for (var i = 1; i < 7; i++) 'op$i': 'fm',
  'morph': 'morph',
  'string': 'string',
  'blow': 'blow',
  'filter': 'filter',
  'filter2': 'filter',
  'pad': 'motion',
  'amp': 'env',
  'fenv': 'env',
  'menv': 'env',
  'lfo1': 'motion',
  'lfo2': 'motion',
  'draw1': 'draw',
  'draw2': 'draw',
  'rec': 'rec',
  'dirt': 'fx',
  'crush': 'fx',
  'vowel': 'fx',
  'shift': 'fx',
  'flanger': 'fx',
  'rotor': 'fx',
  'chop': 'fx',
  'squeeze': 'fx',
  'eq': 'fx',
  'ensemble': 'fx',
  'phaser': 'fx',
  'echo': 'fx',
  'room': 'fx',
  'voice': 'voice',
  'scale': 'scale',
  'chord': 'scale',
  'tempo': 'steps',
  'arp': 'steps',
  'seq': 'steps',
};

final _titles = {
  'voice': 'The whole instrument',
  'osc1': 'Oscillator 1',
  'osc2': 'Oscillator 2',
  'osc3': 'Oscillator 3',
  'mix': 'Mix: sub, noise, ring, cross',
  'fm': 'All six operators',
  for (var i = 1; i < 7; i++) 'op$i': 'Operator $i',
  'morph': 'The wave',
  'string': 'The string',
  'blow': 'The player',
  'filter': 'Filter',
  'filter2': 'Second filter',
  'pad': 'Touch pad',
  'scale': 'Scale and tuning',
  'chord': 'A chord on every key',
  'amp': 'Loudness envelope',
  'fenv': 'Filter envelope',
  'menv': 'Third envelope',
  'lfo1': 'Wobble 1 (LFO 1)',
  'lfo2': 'Wobble 2 (LFO 2)',
  'draw1': 'Drawn curve 1',
  'draw2': 'Drawn curve 2',
  'dirt': 'Overdrive',
  'eq': 'Tone',
  'ensemble': 'Ensemble',
  'phaser': 'Phaser',
  'crush': 'Crush: old console',
  'vowel': 'Vowel: it talks',
  'shift': 'Shift: robots and metal',
  'flanger': 'Flanger',
  'rotor': 'Rotary speaker',
  'chop': 'Chop: tremolo, side to side, gate',
  'squeeze': 'Squeeze (compressor)',
  'echo': 'Echo',
  'room': 'Reverb',
};

final _pictures = {
  'filter': Picture.filter,
  'filter2': Picture.filter,
  'amp': Picture.envelope,
  'fenv': Picture.envelope,
  'menv': Picture.envelope,
  for (var i = 1; i < 7; i++) 'op$i': Picture.envelope,
  'fm': Picture.wiring,
  'morph': Picture.morph,
  'string': Picture.string,
};

// The recording's controls, by what they are for.
const _recGroups = {
  'Playing it': [
    'rec.level',
    'rec.root',
    'rec.semis',
    'rec.keys',
    'rec.stretch',
    'rec.reverse',
  ],
  'Trim and loop': [
    'rec.start',
    'rec.end',
    'rec.loop',
    'rec.loopStart',
    'rec.loopEnd',
    'rec.loopFade',
  ],
  'Layers': ['rec.copies', 'rec.apart'],
  'Grains: held still, smeared or scattered': [
    'grain.level',
    'grain.place',
    'grain.travel',
    'grain.size',
    'grain.many',
    'grain.spray',
    'grain.loose',
    'grain.scatter',
    'grain.notes',
    'grain.back',
    'grain.soft',
    'grain.wide',
    'grain.semis',
    'grain.keys',
  ],
};

List<String> _idsOf(String section) => [
  for (final p in params)
    if (p.section == section && rowOf(p) == null) p.id,
];

/// The modules of a page, in order.
List<Module> modulesOf(String page) {
  final color = synthPages.firstWhere((p) => p.id == page).color;
  if (page == 'main') {
    return const [
      Module(
        'Tone',
        Look.coral,
        [
          'filter.cutoff',
          'filter.resonance',
          'filter.envelope',
          'filter.drive',
        ],
        picture: Picture.filter,
        where: 'main',
      ),
      Module(
        'Loudness over time',
        Look.mint,
        ['amp.attack', 'amp.decay', 'amp.sustain', 'amp.release'],
        picture: Picture.envelope,
        where: 'main',
      ),
      Module(
        'Sources',
        Look.gold,
        [
          'osc1.wave',
          'osc1.level',
          'osc2.level',
          'osc3.level',
          'mix.noise',
          'fm.level',
          'morph.level',
          'string.level',
          'blow.level',
        ],
        where: 'main',
        names: {
          'osc1.wave': 'Oscillator 1 wave',
          'osc1.level': 'Oscillator 1',
          'osc2.level': 'Oscillator 2',
          'osc3.level': 'Oscillator 3',
        },
      ),
      Module(
        'Space',
        Look.rose,
        ['dirt.drive', 'ensemble.mix', 'echo.mix', 'room.mix'],
        where: 'main',
        names: {'dirt.drive': 'Overdrive'},
      ),
      Module('The whole sound', Look.pearl, [
        'voice.volume',
        'voice.glide',
        'voice.unison',
        'voice.detune',
      ], where: 'main'),
    ];
  }
  // Their controls are in panels of their own.
  if (page == 'blend' || page == 'layers') return const [];
  if (page == 'steps') {
    return [
      Module('What it plays', color, [..._idsOf('tempo'), ..._idsOf('arp')]),
    ];
  }
  if (page == 'rec') {
    final grouped = {for (final g in _recGroups.values) ...g};
    return [
      for (final g in _recGroups.entries)
        Module(g.key, color, [
          ...g.value.where(paramById.containsKey),
          if (g.key == _recGroups.keys.first)
            for (final s in const ['rec', 'grain'])
              ..._idsOf(s).where((id) => !grouped.contains(id)),
        ]),
    ];
  }
  if (page == 'scale') {
    // The knobs for one's own tuning are many and seldom wanted: last.
    bool own(String id) => id.startsWith('scale.own');
    return [
      for (final s in const ['scale', 'chord'])
        Module(_titles[s]!, color, [..._idsOf(s).where((id) => !own(id))]),
      Module('Your own tuning', color, [..._idsOf('scale').where(own)]),
    ];
  }
  return [
    for (final s in sections.keys)
      // A section this panel hasn't a page for yet goes with the voice.
      if ((_pageOfSection[s] ?? 'voice') == page)
        Module(
          _titles[s] ?? sections[s]!,
          color,
          _idsOf(s),
          picture: _pictures[s] ?? Picture.none,
          names: const {
            'fm.level': 'Level',
            'morph.level': 'Level',
            'string.level': 'Level',
            'blow.level': 'Level',
          },
        ),
  ];
}

class ModuleCard extends StatelessWidget {
  const ModuleCard({
    super.key,
    required this.c,
    required this.module,
    this.short = false,
    this.dial = 46,
  });

  final SynthController c;
  final Module module;
  final bool short;
  final double dial;

  Widget _picture() {
    final color = module.color;
    final own = paramById[module.ids.first]!.section;
    Widget env(String s) => Watch<EnvelopeShape>(
      on: c,
      pick: () {
        // The operators have only the usual four.
        final more = paramById.containsKey('$s.delay');
        return (
          attack: c['$s.attack'],
          decay: c['$s.decay'],
          sustain: c['$s.sustain'],
          release: c['$s.release'],
          delay: more ? c['$s.delay'] : 0.0,
          hold: more ? c['$s.hold'] : 0.0,
          rise: more ? c['$s.rise'] : 0.0,
          loop: more && c['$s.loop'] > 0.5,
        );
      },
      builder: (_, v) => CustomPaint(
        painter: EnvelopePainter(v, color),
        child: const SizedBox.expand(),
      ),
    );
    return RepaintBoundary(
      child: switch (module.picture) {
        Picture.filter => Watch<(double, double, double)>(
          on: c,
          pick: () => (c['$own.type'], c['$own.cutoff'], c['$own.resonance']),
          builder: (_, v) => CustomPaint(
            painter: FilterPainter(
              paramById['$own.type']!.choices![v.$1.round()],
              v.$2,
              v.$3,
              color,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        Picture.envelope => env(paramById[module.ids.first]!.section),
        Picture.wiring => Watch<(double, bool)>(
          on: c,
          pick: () => (c['fm.wiring'], c['fm.feedback'] > 0),
          builder: (_, v) => CustomPaint(
            painter: WiringPainter(v.$1.round(), v.$2, color),
            child: const SizedBox.expand(),
          ),
        ),
        Picture.morph => Watch<(double, double)>(
          on: c,
          pick: () => (c['morph.wave'], c['morph.place']),
          builder: (_, v) => CustomPaint(
            painter: MorphPainter(v.$1.round(), v.$2, color),
            child: const SizedBox.expand(),
          ),
        ),
        Picture.string => Watch<(double, double, double)>(
          on: c,
          pick: () => (c['string.place'], c['string.hard'], c['string.body']),
          builder: (_, v) => CustomPaint(
            painter: StringPainter(v.$1, v.$2, v.$3, color),
            child: const SizedBox.expand(),
          ),
        ),
        Picture.none => const SizedBox(),
      },
    );
  }

  /// What an operator does in the wiring as it is.
  Widget? _role() {
    final section = paramById[module.ids.first]!.section;
    if (module.where != 'ctl' || !section.startsWith('op')) return null;
    final me = int.parse(section.substring(2)) - 1;
    return Watch<double>(
      on: c,
      pick: () => c['fm.wiring'],
      builder: (_, v) {
        final w = fmWiring[v.round()];
        final under = [
          for (var t = 0; t < me; t++)
            if (w.into[t].contains(me)) t + 1,
        ];
        return Text(
          w.heard.contains(me) ? 'You hear it' : 'Shakes ${under.join(', ')}',
          style: Look.label,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final section = paramById[module.ids.first]!.section;
    final knobs = ModuleControls(c: c, module: module, dial: dial);
    final only = module.where != 'ctl'
        ? null
        : switch (section) {
            'fm' => OnlyThis(c: c, level: 'fm.level', what: 'the FM'),
            'morph' => OnlyThis(c: c, level: 'morph.level', what: 'this wave'),
            'string' => OnlyThis(
              c: c,
              level: 'string.level',
              what: 'the string',
            ),
            'blow' => OnlyThis(c: c, level: 'blow.level', what: 'this player'),
            'draw1' ||
            'draw2' => DrawnCurve(c: c, id: section, color: module.color),
            _ => null,
          };
    final controls = only == null
        ? knobs
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: only is DrawnCurve
                ? [only, const SizedBox(height: 14), knobs]
                : [knobs, only],
          );
    return Panel(
      title: module.title,
      color: module.color,
      trailing: _role(),
      child: module.picture == Picture.none
          ? controls
          : LayoutBuilder(
              builder: (context, box) {
                // Beside the knobs when a row of them still fits next to it.
                final knobs = module.ids
                    .where((id) => kindOf(paramById[id]!) == ControlKind.knob)
                    .length
                    .clamp(1, 4);
                final left = box.maxWidth - 12 - knobs * knobCellOf(context);
                return left >= 96
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: left.clamp(96.0, 190.0),
                            height: 82,
                            child: _picture(),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: controls),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: short ? 58 : 84, child: _picture()),
                          const SizedBox(height: 10),
                          controls,
                        ],
                      );
              },
            ),
    );
  }
}

/// A raised part of the panel with its name.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.title,
    required this.color,
    required this.child,
    this.trailing,
  });

  final String title;
  final Color color;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Look.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Look.line),
    ),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: Look.heading.copyWith(color: color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

/// A module's pickers in a row, then its knobs and switches in even
/// columns.
class ModuleControls extends StatelessWidget {
  const ModuleControls({
    super.key,
    required this.c,
    required this.module,
    this.dial = 46,
  });

  final SynthController c;
  final Module module;
  final double dial;

  @override
  Widget build(BuildContext context) {
    final all = [for (final id in module.ids) paramById[id]!];
    bool wide(Param p) =>
        kindOf(p) == ControlKind.waves || kindOf(p) == ControlKind.picker;
    final pickers = all.where(wide).toList();
    final round = all.where((p) => !wide(p)).toList();
    final color = module.color;
    return LayoutBuilder(
      builder: (context, box) {
        // Rows as even as they can be: five knobs are three and two,
        // never four and one left over.
        final fit = (box.maxWidth / knobCellOf(context)).floor().clamp(1, 12);
        final rows = (round.length / fit).ceil().clamp(1, 99);
        final perRow = (round.length / rows).ceil().clamp(1, fit);
        final width = (box.maxWidth / perRow).clamp(0.0, 132.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pickers.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: round.isEmpty ? 0 : 12),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 10,
                  children: [
                    for (final p in pickers)
                      kindOf(p) == ControlKind.waves
                          ? WavePicker(
                              key: controlKey(p.id, module.where),
                              name: module.names[p.id],
                              c: c,
                              param: p,
                              color: color,
                            )
                          : ChoicePicker(
                              key: controlKey(p.id, module.where),
                              name: module.names[p.id],
                              c: c,
                              param: p,
                              color: color,
                            ),
                  ],
                ),
              ),
            Wrap(
              runSpacing: 12,
              children: [
                for (final p in round)
                  SizedBox(
                    width: width,
                    child: kindOf(p) == ControlKind.toggle
                        ? ParamToggle(
                            key: controlKey(p.id, module.where),
                            name: module.names[p.id],
                            c: c,
                            param: p,
                            color: color,
                            dial: dial,
                          )
                        : ParamKnob(
                            key: controlKey(p.id, module.where),
                            name: module.names[p.id],
                            c: c,
                            param: p,
                            color: color,
                            dial: dial,
                          ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// A page of modules, in as many columns as fit, scrolling if it must.
class ModulePage extends StatefulWidget {
  const ModulePage({
    super.key,
    required this.c,
    required this.page,
    this.short = false,
    this.lead,
  });

  final SynthController c;
  final String page;
  final bool short;

  /// Goes across the top, above the modules.
  final Widget? lead;

  @override
  State<ModulePage> createState() => _ModulePageState();
}

class _ModulePageState extends State<ModulePage> {
  /// Where each effect is, for the strip that goes to it.
  final _effects = <String, GlobalKey>{};

  @override
  Widget build(BuildContext context) {
    final ModulePage(:c, :page, :short, :lead) = widget;
    final modules = modulesOf(page);
    String section(Module m) => paramById[m.ids.first]!.section;
    if (page == 'fx') {
      for (final m in modules) {
        _effects.putIfAbsent(section(m), GlobalKey.new);
      }
    }
    return LayoutBuilder(
      builder: (context, box) {
        final cols = (box.maxWidth / 360).floor().clamp(1, 3);
        final dial = box.maxWidth >= 1000 ? 50.0 : 46.0;
        final gap = short ? 8.0 : 10.0;
        final scroll = SingleChildScrollView(
          key: const ValueKey('page-scroll'),
          padding: EdgeInsets.fromLTRB(gap, gap, gap, gap + 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lead != null) ...[lead, SizedBox(height: gap)],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < cols; col++) ...[
                    if (col > 0) SizedBox(width: gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = col; i < modules.length; i += cols)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i + cols < modules.length ? gap : 0,
                              ),
                              child: ModuleCard(
                                key: page == 'fx'
                                    ? _effects[section(modules[i])]
                                    : null,
                                c: c,
                                module: modules[i],
                                short: short,
                                dial: dial,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
        if (page != 'fx') return scroll;
        return Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(gap, 6, gap, 0),
              child: EffectStrip(c: c, to: _effects),
            ),
            Expanded(child: scroll),
          ],
        );
      },
    );
  }
}
