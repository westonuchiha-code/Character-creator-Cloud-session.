// Layers: other whole sounds that play along on the same keys, or on
// keys of their own, and which of them the knobs turn.
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'blend_panel.dart';
import 'pages.dart';
import 'look.dart';
import 'sound_menu.dart';
import 'watch.dart';

const _color = Look.sky;

/// At the top of every page: which sound the knobs turn. Only there when
/// there is more than one.
class SoundSwitch extends StatelessWidget {
  const SoundSwitch({super.key, required this.c});

  final SynthController c;

  @override
  Widget build(BuildContext context) => Watch<(int, int, int)>(
    on: c,
    pick: () => (c.layers, c.layer, c.side),
    builder: (context, v) {
      final (many, layer, side) = v;
      if (many == 0) return SideSwitch(c: c);
      final two = c.second != null;
      return PopupMenuButton<(int, int)>(
        key: const ValueKey('which'),
        tooltip: 'Which sound the knobs turn',
        onSelected: (w) => c.choose(w.$1, w.$2),
        itemBuilder: (context) => [
          for (var i = 0; i <= c.layers; i++)
            for (final (s, p) in [c.soundOf(i), ?c.soundOf(i).second].indexed)
              PopupMenuItem(
                key: ValueKey('which:$i:$s'),
                value: (i, s),
                child: Text(
                  s == 0
                      ? '${i + 1}   ${p.name}'
                      : '      turns into ${p.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: i == c.layer && s == c.side ? _color : Look.text,
                  ),
                ),
              ),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.fromLTRB(10, 5, 4, 5),
          decoration: BoxDecoration(
            color: _color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _color),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.layers_rounded, size: 16, color: _color),
              const SizedBox(width: 5),
              Text(
                two ? '${layer + 1}.${side + 1}' : '${layer + 1}',
                style: const TextStyle(
                  color: _color,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 18, color: _color),
            ],
          ),
        ),
      );
    },
  );
}

class LayersPanel extends StatelessWidget {
  const LayersPanel({super.key, required this.c});

  final SynthController c;

  @override
  Widget build(BuildContext context) => Watch<int>(
    on: c,
    pick: () => c.layers,
    builder: (context, many) => Panel(
      title: 'Sounds that play together',
      color: _color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (many == 0) ...[
            const Text(
              'Add another sound and both play on every key, each with its own '
              'volume and effects. Or give each its own part of the keyboard, '
              'or let how hard you press choose.',
              style: TextStyle(color: Look.dim, height: 1.35),
            ),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i <= many; i++) ...[
            LayerCard(key: ValueKey('layer:$i'), c: c, at: i),
            const SizedBox(height: 10),
          ],
          if (many < Patch.mostLayers)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const ValueKey('layer-add'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Look.text,
                  backgroundColor: _color.withValues(alpha: 0.14),
                  side: const BorderSide(color: _color),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
                onPressed: SoundActions(context, c).chooseLayer,
                icon: const Icon(Icons.add_rounded, size: 18, color: _color),
                label: const Text('Add a layer'),
              ),
            ),
        ],
      ),
    ),
  );
}

/// One layer: its name (press it to turn its knobs), volume, keys and
/// touch.
class LayerCard extends StatefulWidget {
  const LayerCard({super.key, required this.c, required this.at});

  final SynthController c;
  final int at;

  @override
  State<LayerCard> createState() => _LayerCardState();
}

class _LayerCardState extends State<LayerCard> {
  /// The end of its keys that the next key pressed sets.
  String? _waits;

  // A piano's keys; the ends of the slider mean all keys beyond, too.
  static const _first = 21, _last = 108;

  SynthController get c => widget.c;

  void _end(String id, int key) {
    final low = id == 'zone.low';
    final p = c.soundOf(widget.at);
    final other = p[low ? 'zone.high' : 'zone.low'].round();
    c
      ..turnIn(widget.at, {
        id: key.toDouble(),
        // An end put past the other one takes it along.
        if (low ? key > other : key < other)
          (low ? 'zone.high' : 'zone.low'): key.toDouble(),
      })
      ..letGo();
  }

  Widget _key(String id, String text) {
    final on = _waits == id && c.waitsForKey;
    return Semantics(
      button: true,
      child: InkWell(
        key: ValueKey('$id:${widget.at}'),
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          if (on) {
            c.nextKey(null);
            return;
          }
          setState(() => _waits = id);
          c.nextKey((k) {
            if (mounted) _end(id, k);
          });
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 52, minHeight: 34),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: on ? _color.withValues(alpha: 0.25) : Look.well,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: on ? _color : Look.line),
          ),
          child: Text(
            on ? 'Press a key' : text,
            style: Look.value.copyWith(color: Look.text),
          ),
        ),
      ),
    );
  }

  Widget _range(
    String key,
    RangeValues at,
    double min,
    double max,
    int? steps,
    void Function(RangeValues) turn,
  ) => SliderTheme(
    data: SliderTheme.of(context).copyWith(
      activeTrackColor: _color,
      inactiveTrackColor: Look.line,
      thumbColor: _color,
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
      trackHeight: 4,
    ),
    child: RangeSlider(
      key: ValueKey('$key:${widget.at}'),
      values: at,
      min: min,
      max: max,
      divisions: steps,
      onChanged: turn,
      onChangeEnd: (_) => c.letGo(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final volume = paramById['voice.volume']!;
    return Watch<(String, bool, double, double, double, double, double, bool)>(
      on: c,
      pick: () {
        if (widget.at > c.layers) return ('', false, 0, 0, 0, 0, 0, false);
        final p = c.soundOf(widget.at);
        return (
          p.name,
          c.layer == widget.at,
          p['voice.volume'],
          p['zone.low'],
          p['zone.high'],
          p['zone.soft'],
          p['zone.hard'],
          c.waitsForKey,
        );
      },
      builder: (context, v) {
        final (name, on, loud, low, high, soft, hard, _) = v;
        final at = widget.at;
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 8, 8),
          decoration: BoxDecoration(
            color: on ? _color.withValues(alpha: 0.08) : null,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? _color : Look.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: on,
                      child: InkWell(
                        key: ValueKey('layer-choose:$at'),
                        onTap: () => c.choose(at),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Text(
                            '${at + 1}   $name',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: on ? _color : Look.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (at > 0)
                    IconButton(
                      key: ValueKey('layer-remove:$at'),
                      tooltip: 'Take this layer away',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 19,
                        color: Look.dim,
                      ),
                      onPressed: () => c.removeLayer(at),
                    ),
                ],
              ),
              Row(
                children: [
                  const SizedBox(
                    width: 52,
                    child: Text('Volume', style: Look.label),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: Look.pearl,
                        inactiveTrackColor: Look.line,
                        thumbColor: Look.pearl,
                        trackHeight: 4,
                      ),
                      child: Slider(
                        key: ValueKey('layer-volume:$at'),
                        value: loud,
                        min: volume.min,
                        max: volume.max,
                        semanticFormatterCallback: (v) => '${v.round()} dB',
                        onChanged: (v) => c.turnIn(at, {'voice.volume': v}),
                        onChangeEnd: (_) => c.letGo(),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 58,
                    child: Text(
                      '${loud.toStringAsFixed(1)} dB',
                      textAlign: TextAlign.right,
                      style: Look.value.copyWith(color: Look.text),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  _key(
                    'zone.low',
                    low <= _first ? 'Lowest' : noteName(low.round()),
                  ),
                  Expanded(
                    child: _range(
                      'zone-keys',
                      RangeValues(
                        low.clamp(_first, _last).toDouble(),
                        high.clamp(_first, _last).toDouble(),
                      ),
                      _first.toDouble(),
                      _last.toDouble(),
                      _last - _first,
                      (r) => c.turnIn(at, {
                        'zone.low': r.start <= _first ? 0 : r.start,
                        'zone.high': r.end >= _last ? 127 : r.end,
                      }),
                    ),
                  ),
                  _key(
                    'zone.high',
                    high >= _last ? 'Highest' : noteName(high.round()),
                  ),
                ],
              ),
              Row(
                children: [
                  const SizedBox(
                    width: 52,
                    child: Text('Touch', style: Look.label),
                  ),
                  Expanded(
                    child: _range(
                      'zone-touch',
                      RangeValues(
                        soft <= hard ? soft : hard,
                        soft <= hard ? hard : soft,
                      ),
                      0,
                      1,
                      20,
                      (r) => c.turnIn(at, {
                        'zone.soft': r.start,
                        'zone.hard': r.end,
                      }),
                    ),
                  ),
                  SizedBox(
                    width: 70,
                    child: Text(
                      soft <= 0 && hard >= 1
                          ? 'Any'
                          : '${(soft * 100).round()}–${(hard * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: Look.value.copyWith(color: Look.text),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
