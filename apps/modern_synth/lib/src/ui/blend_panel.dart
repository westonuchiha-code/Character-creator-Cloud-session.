// Two sounds: another sound that this one turns into, and the slider
// between them.
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'controls.dart';
import 'links_panel.dart';
import 'look.dart';
import 'pages.dart';
import 'sound_menu.dart';
import 'watch.dart';

const blendColor = Look.coral;

/// Which of the two sounds the knobs turn. Only there with two.
class SideSwitch extends StatelessWidget {
  const SideSwitch({
    super.key,
    required this.c,
    this.names = false,
    this.where = 'side',
  });

  final SynthController c;

  /// With the sounds' names, not only 1 and 2.
  final bool names;

  /// The front of its buttons' keys.
  final String where;

  @override
  Widget build(BuildContext context) => Watch<(int, String?, String)>(
    on: c,
    pick: () => (c.side, c.second?.name, c.patch.name),
    builder: (context, v) {
      if (v.$2 == null) return const SizedBox();
      Widget one(int i, String name) {
        final on = v.$1 == i;
        final text = Text(
          names ? name : '${i + 1}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: on ? blendColor : Look.dim,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        );
        return Semantics(
          button: true,
          selected: on,
          label: 'Turn the knobs of $name',
          child: GestureDetector(
            key: ValueKey('$where:$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => c.setSide(i),
            child: Container(
              constraints: BoxConstraints(
                minWidth: 34,
                minHeight: names ? 38 : 30,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: on
                    ? blendColor.withValues(alpha: 0.2)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(widthFactor: 1, heightFactor: 1, child: text),
            ),
          ),
        );
      }

      return Container(
        decoration: BoxDecoration(
          color: Look.well,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Look.line),
        ),
        padding: const EdgeInsets.all(2),
        child: Row(
          mainAxisSize: names ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final (i, n) in [v.$3, v.$2!].indexed)
              names ? Expanded(child: one(i, n)) : one(i, n),
          ],
        ),
      );
    },
  );
}

class BlendPanel extends StatelessWidget {
  const BlendPanel({super.key, required this.c});

  final SynthController c;

  Widget _button(
    String key,
    String text,
    IconData icon,
    VoidCallback onPressed,
  ) => OutlinedButton.icon(
    key: ValueKey(key),
    style: OutlinedButton.styleFrom(
      foregroundColor: Look.text,
      backgroundColor: blendColor.withValues(alpha: 0.14),
      side: const BorderSide(color: blendColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    ),
    onPressed: onPressed,
    icon: Icon(icon, size: 18, color: blendColor),
    label: Text(text),
  );

  @override
  Widget build(BuildContext context) => Watch<(bool, int)>(
    on: c,
    pick: () => (c.second != null, c.side),
    builder: (context, v) {
      final act = SoundActions(context, c);
      if (!v.$1) {
        return Panel(
          title: 'Turn one sound into another',
          color: blendColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose a second sound, then slide from this one to that one '
                'while you play. Everything in between is a sound of its own.',
                style: TextStyle(color: Look.dim, height: 1.35),
              ),
              const SizedBox(height: 12),
              _button(
                'second-choose',
                'Choose a second sound',
                Icons.graphic_eq,
                act.chooseSecond,
              ),
            ],
          ),
        );
      }
      final p = paramById[SynthController.place]!;
      return Panel(
        title: 'Between the two',
        color: blendColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Watch<double>(
              on: c,
              pick: () => c[p.id],
              builder: (context, at) => SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Look.line,
                  inactiveTrackColor: Look.line,
                  thumbColor: blendColor,
                  trackHeight: 6,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 13,
                  ),
                ),
                child: Slider(
                  key: controlKey(p.id),
                  value: at,
                  semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                  onChanged: (v) => c.turn(p.id, v),
                  onChangeEnd: (_) => c.letGo(),
                ),
              ),
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('First sound', style: Look.label),
                Text('Second sound', style: Look.label),
              ],
            ),
            const SizedBox(height: 14),
            const Text('The knobs turn', style: Look.label),
            const SizedBox(height: 5),
            SideSwitch(c: c, names: true, where: 'side-name'),
            const SizedBox(height: 10),
            // What moves the slider belongs to the first sound.
            if (v.$2 == 0)
              KnobLinks(c: c, param: p)
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const ValueKey('move-place'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: Look.violet,
                  ),
                  onPressed: () => c.setSide(0),
                  child: const Text('What moves the slider'),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _button(
                  'second-choose',
                  'Another second sound',
                  Icons.graphic_eq,
                  act.chooseSecond,
                ),
                TextButton(
                  key: const ValueKey('second-remove'),
                  style: TextButton.styleFrom(foregroundColor: Look.dim),
                  onPressed: c.removeSecond,
                  child: const Text('Take it away'),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
