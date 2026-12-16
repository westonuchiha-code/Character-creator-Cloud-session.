import 'package:engine3d/engine3d.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// How many triangles each kind of thing may use: the "Dreamcast 2"
/// target (past the PS2, short of the PS3), kept on the lower end of
/// that era, so a scene with all of them on screen together stays light
/// on the graphics card (the PS1-era budgets these replace are in
/// packages/engine3d/GPU_PLAN.md).
abstract final class TriangleBudget {
  /// The main character (with what it carries).
  static const character = 6000;

  /// One weapon or shield.
  static const weapon = 1500;

  /// One item (a potion, a key, a book...).
  static const item = 1000;

  /// A whole room or yard with what stands in it.
  static const room = 40000;

  /// A ride (a skateboard).
  static const ride = 1000;

  /// A vehicle (kart, car, monster truck, boat).
  static const vehicle = 4000;

  /// A Car Creator car, the player's car of a racing game: the scene's
  /// main object, as the character is.
  static const car = 6000;
}

/// The triangles drawn of [root] and everything under it: what the
/// renderer draws (hidden nodes and their children are left out; a node's
/// material ranges count, else its whole mesh).
int drawnTriangles(Node root) {
  if (!root.visible) return 0;
  var n = 0;
  final mesh = root.mesh;
  if (mesh != null) {
    final parts = root.parts;
    if (parts == null) {
      n += mesh.triangleCount;
    } else {
      for (final (_, count, _) in parts) {
        n += count;
      }
    }
  }
  for (final c in root.children) {
    n += drawnTriangles(c);
  }
  return n;
}

/// "1,240": [n] with thousands set apart.
String groupedCount(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// What the model on a stage draws, against its budget (null until the
/// first is built).
class TriangleTally extends ValueNotifier<({int count, int budget})?> {
  TriangleTally() : super(null);

  /// Counts [root] (the model as drawn) against [budget].
  void count(Node root, int budget) =>
      value = (count: drawnTriangles(root), budget: budget);
}

/// "1,240 / 1,500 triangles": what the model on a stage uses against its
/// budget, small in the preview's top left corner (the
/// view buttons are top right, the name plate bottom left); over the budget it
/// turns pink. Goes straight in the stage's [Stack].
class TriangleReadout extends StatelessWidget {
  const TriangleReadout(this.tally, {super.key});
  final TriangleTally tally;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).shortestSide < 500;
    // (Clear of the view buttons at the top right: a long count on a
    // small preview is drawn smaller.)
    return Positioned(
      left: 6,
      right: 60,
      top: 6,
      child: IgnorePointer(
        child: ValueListenableBuilder(
          valueListenable: tally,
          builder: (context, t, _) {
            if (t == null) return const SizedBox.shrink();
            final over = t.count > t.budget;
            final ink = over ? Cc.pink : Cc.dim;
            return Align(
              alignment: Alignment.topLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: Container(
                  key: const Key('triangleReadout'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Cc.ink.withValues(alpha: 0.72),
                    border: over ? Border.all(color: Cc.pink) : null,
                  ),
                  child: Text(
                    '${groupedCount(t.count)} / ${groupedCount(t.budget)} '
                    'triangles',
                    maxLines: 1,
                    style: Cc.small(narrow ? 11 : 13, color: ink),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
