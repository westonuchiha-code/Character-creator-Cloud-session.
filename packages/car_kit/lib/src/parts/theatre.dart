/// The show truck's add-ons (the owner's Japan photos 3 and 4, a
/// travelling theatre's three-wheeler): big painted art panels on the
/// sides, a sign board with a scrolled top over the cab, and
/// decorations (ivy, gear sculptures). Each goes on every body: on a
/// box where one is fitted, standing over an open bed's sides, on the
/// side behind the front doors of a closed body; on any roof.
library;

import '../design.dart';
import '../mounts.dart';
import 'aero.dart';
import 'back_fit.dart';

/// The painted panels on the sides (our own pictures, painted in code).
enum ArtPanel {
  none('None', ''),
  waves('Great waves', 'Rolling waves under a striped setting sun'),
  skyline('City at dusk', 'A skyline lit up under a big moon'),
  desert('Mesa desert', 'Red mesas, cactus and a long-necked dinosaur'),
  flames('Flames', 'Hot-rod flames licking back along the panel'),
  gears('Clockwork', 'Brass gears on a verdigris ground');

  const ArtPanel(this.label, this.note);
  final String label, note;
  static const slot = 'artPanel';
  static ArtPanel of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);

  /// The picture's texture (the .glb's image `room:<id>`).
  String get texture => 'car_art_$name';
}

/// The sign over the cab.
enum SignTopper {
  none('None', ''),
  board(
    'Sign board',
    'A lettered board with a scrolled gilt top, standing over the '
        'windscreen (type its words under Text)',
  ),
  crest('Sign board with a gear crest', 'The board, a gilt gear over it');

  const SignTopper(this.label, this.note);
  final String label, note;
  static const slot = 'topper';

  /// The words typed on it ([CarDesign.texts]).
  static const text = 'sign';
  static SignTopper of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);
}

/// Decorations.
enum Decor {
  none('None', ''),
  ivy('Ivy', 'A garland of ivy round the roof\'s edge'),
  gears('Gear sculpture', 'Three brass gears standing on the roof'),
  both('Ivy and gears', 'The garland and the gears');

  const Decor(this.label, this.note);
  final String label, note;
  static const slot = 'decor';
  static Decor of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);
  bool get hasIvy => this == ivy || this == both;
  bool get hasGears => this == gears || this == both;
}

/// A design's add-ons.
class TheatreSpec {
  const TheatreSpec({
    this.art = ArtPanel.none,
    this.topper = SignTopper.none,
    this.decor = Decor.none,
    this.sign = '',
  });
  factory TheatreSpec.of(CarDesign d, {String sign = ''}) => TheatreSpec(
    art: ArtPanel.of(d),
    topper: SignTopper.of(d),
    decor: Decor.of(d),
    sign: sign,
  );
  final ArtPanel art;
  final SignTopper topper;
  final Decor decor;
  final String sign;
  bool get isEmpty =>
      art == ArtPanel.none && topper == SignTopper.none && decor == Decor.none;
}

/// What does not work well with [d]'s add-ons on a body with [m] (each
/// a code, how much it shows and what it is in words). Nothing is
/// refused: a game reads these from the export.
List<Map<String, String>> theatreMarkers(CarDesign d, CarMounts m) {
  final s = TheatreSpec.of(d);
  if (s.isEmpty) return const [];
  final out = <Map<String, String>>[];
  void add(String code, String level, String text) =>
      out.add({'code': code, 'level': level, 'text': text});
  final onRoof = s.topper != SignTopper.none || s.decor != Decor.none;
  final box = BackFit.of(d).overRoof;
  if (onRoof && !box) {
    if (RoofRack.of(d) != RoofRack.none) {
      add(
        'roofShared',
        'yellow',
        'the ${RoofRack.of(d).label.toLowerCase()} is on the roof too: '
            'it and the sign or decorations stand through each other',
      );
    }
    if ((d.parts['roofSign'] ?? 'none') != 'none') {
      add(
        'roofShared',
        'yellow',
        'the roof\'s sign or lights stand where the sign board or the '
            'decorations are',
      );
    }
  }
  if (s.art != ArtPanel.none && bedBack(m) == null) {
    for (final door in m.of(MountKind.door).whereType<DoorMount>()) {
      if (door.door == DoorKind.sliding) {
        add(
          'panelBehindSlidingDoor',
          'yellow',
          'a sliding door slides back over the painted panel behind it',
        );
        break;
      }
    }
    add(
      'panelOverSideGlass',
      'green',
      'the painted panels cover the side windows behind the front doors',
    );
  }
  return out;
}
