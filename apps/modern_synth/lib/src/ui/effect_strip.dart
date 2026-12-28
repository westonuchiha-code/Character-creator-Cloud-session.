import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'look.dart';
import 'links_panel.dart' show sectionNames;
import 'watch.dart';

/// Every effect in a row: lit when it is on, and a tap goes to it.
class EffectStrip extends StatelessWidget {
  const EffectStrip({super.key, required this.c, required this.to});

  final SynthController c;

  /// Where each effect's module is on the page.
  final Map<String, GlobalKey> to;

  bool _on(String section) => section == 'eq'
      ? ['eq.low', 'eq.mid', 'eq.high'].any((id) => c[id] != 0)
      : c[paramById.keys.firstWhere((id) => id.startsWith('$section.'))] > 0;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final MapEntry(key: section, value: key) in to.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Watch<bool>(
              on: c,
              pick: () => _on(section),
              builder: (_, on) => Semantics(
                selected: on,
                child: OutlinedButton(
                  key: ValueKey('effect:$section'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    foregroundColor: on ? Look.text : Look.dim,
                    backgroundColor: on
                        ? Look.rose.withValues(alpha: 0.22)
                        : null,
                    side: BorderSide(color: on ? Look.rose : Look.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    final there = key.currentContext;
                    if (there == null) return;
                    Scrollable.ensureVisible(
                      there,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  },
                  child: Text(sectionNames[section]!),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
