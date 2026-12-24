/// Small parts from the owner's photos of kei cars' faces: louvres on
/// the sides (over a quarter window, or as gills on the panel behind
/// the door), a tall whip aerial on the windscreen pillar and amber
/// indicators set in the front bumper's corners. With them, the parts
/// that used to need a bonnet or a hatch window go on every body
/// (extras_build.dart): fender mirrors on a cab-over's nose, a scoop on
/// its roof, vents in its nose panel, louvres over any back window.
library;

import '../design.dart';
import '../mounts.dart';

T _named<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

/// Louvres on the sides.
enum SideLouvres {
  none('None', ''),
  slats(
    'Side louvres',
    'Slats over the rear side windows; on a body without them, raked '
        'gills in the panel behind the doors',
  );

  const SideLouvres(this.label, this.note);
  final String label, note;
  static const slot = 'sideLouvres';
  static SideLouvres of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The aerial.
enum Aerial {
  none('None', ''),
  whip(
    'Tall whip',
    'A long whip aerial on a sprung foot, on the windscreen pillar',
  );

  const Aerial(this.label, this.note);
  final String label, note;
  static const slot = 'aerial';
  static Aerial of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Indicators in the front bumper.
enum CornerLamps {
  none('None', ''),
  amber(
    'Bumper corner indicators',
    'An amber lamp set in each corner of the front bumper',
  );

  const CornerLamps(this.label, this.note);
  final String label, note;
  static const slot = 'cornerLamps';
  static CornerLamps of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The three of them on a design.
class ExtrasSpec {
  const ExtrasSpec({
    this.sideLouvres = SideLouvres.none,
    this.aerial = Aerial.none,
    this.cornerLamps = CornerLamps.none,
  });
  factory ExtrasSpec.of(CarDesign d) => ExtrasSpec(
    sideLouvres: SideLouvres.of(d),
    aerial: Aerial.of(d),
    cornerLamps: CornerLamps.of(d),
  );
  final SideLouvres sideLouvres;
  final Aerial aerial;
  final CornerLamps cornerLamps;
}

/// Whether [m] has a bonnet that a scoop, vents or fender mirrors can
/// stand on (else they go on the nose panel and the roof).
bool hasBonnetPanel(CarMounts m) {
  final b = m.find(MountKind.bonnet);
  return b is PanelMount && b.hingeFrom != null;
}

/// Whether [m]'s hatch has a window of its own (else louvres lie over
/// the cab's back window).
bool hasHatchWindow(CarMounts m) {
  final h = m.find(MountKind.hatch);
  return h is DoorMount && h.glass.length == 4;
}
