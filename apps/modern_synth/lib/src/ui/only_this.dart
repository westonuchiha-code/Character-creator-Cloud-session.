import 'package:material_ui/material_ui.dart';

import '../controller.dart';
import 'look.dart';
import 'watch.dart';

/// The levels of everything that can make a sound.
const sourceLevels = [
  'osc1.level',
  'osc2.level',
  'osc3.level',
  'mix.sub',
  'mix.noise',
  'fm.level',
  'morph.level',
  'string.level',
  'blow.level',
  'grain.level',
  'rec.level',
];

/// Says that other sources are playing along with the one of [level], and
/// offers to turn them off.
class OnlyThis extends StatelessWidget {
  const OnlyThis({
    super.key,
    required this.c,
    required this.level,
    required this.what,
  });

  final SynthController c;
  final String level, what;

  @override
  Widget build(BuildContext context) {
    // A recording and its grains are one source.
    const both = ['rec.level', 'grain.level'];
    final mine = both.contains(level) ? both : [level];
    final others = sourceLevels.where((id) => !mine.contains(id)).toList();
    return Watch<bool>(
      on: c,
      pick: () =>
          mine.any((id) => c[id] > 0) &&
          others.any(
            (id) => c[id] > 0 && (!both.contains(id) || c.recording != null),
          ),
      builder: (context, on) => !on
          ? const SizedBox()
          : Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: BoxDecoration(
                color: Look.gold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Look.gold.withValues(alpha: 0.4)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  const Text(
                    'Other sources are playing with it.',
                    style: TextStyle(color: Look.text, fontSize: 13),
                  ),
                  OutlinedButton.icon(
                    key: ValueKey('only:$level'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Look.text,
                      backgroundColor: Look.gold.withValues(alpha: 0.18),
                      side: const BorderSide(color: Look.gold),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                    ),
                    onPressed: () => c.setAll({for (final id in others) id: 0}),
                    icon: const Icon(
                      Icons.hearing_rounded,
                      size: 18,
                      color: Look.gold,
                    ),
                    label: Text('Hear only $what'),
                  ),
                ],
              ),
            ),
    );
  }
}
