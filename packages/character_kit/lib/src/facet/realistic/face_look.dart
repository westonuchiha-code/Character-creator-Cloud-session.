// A realistic face as it is chosen: the head it starts from (one of the
// forty whole heads, or one of the bare faces, one a skin tone), then
// any skin tone, nose, eyes, ears, lips and brows in its place (any with
// any: the parts take the skin's tone), and whether it has the beard,
// the moustache and the glasses.
import 'face_art.dart';

/// The beard: a few plain styles painted on the chin (with or without
/// the moustache, which is its own choice).
enum RBeard {
  none('None'),

  /// A tuft on the chin, with the patch under the lip.
  goatee('Goatee'),

  /// The goatee carried up each side of the mouth to where a moustache
  /// ends.
  circle('Circle beard'),

  /// Only the small patch under the lip.
  soulPatch('Soul patch');

  const RBeard(this.label);
  final String label;

  /// The style a file names (an old file's `true`: the goatee).
  static RBeard of(Object? j) => j == true
      ? goatee
      : values.firstWhere((v) => v.name == j, orElse: () => none);
}

/// A fantasy or sci-fi iris in place of the head's own, kept through
/// every expression (the sheet's order). The cat's and the snake's, the
/// lens implant and the titanium implant are whole painted eyes, lids
/// and all ([painted]).
enum RIris {
  cat('Cat'),
  goat('Goat'),
  frog('Frog'),
  snake('Snake'),
  dragon('Dragon'),
  owl('Owl'),
  octopus('Octopus'),
  lizard('Lizard'),
  undead('Undead'),
  demon('Demon'),
  glowing('Glowing'),
  robot('Robot'),
  targeting('Targeting'),
  hypnotic('Hypnotic'),
  star('Star'),
  twin('Double'),

  /// A lens in each eye: a steel ring, a red light in the dark of it.
  camera('Lens implant'),

  // Robot eyes: metal sockets of their own, shutters for lids.
  android('Robot: android'),
  screen('Robot: screen'),

  /// One eye the face's own, the other grey under a titanium plate
  /// riveted round its outer corner.
  titanium('Titanium implant');

  const RIris(this.label);
  final String label;

  /// Which robot eyes it is (null: eyes in the face's own lids).
  int? get machine => switch (this) {
    android => 1,
    screen => 2,
    _ => null,
  };

  /// Which whole painted eyes it is (the painted sheet's row), or null:
  /// an iris laid in the eye's own lids, or robot eyes.
  int? get painted => switch (this) {
    cat => 0,
    snake => 1,
    camera => 2,
    titanium => 3,
    _ => null,
  };

  static RIris? of(Object? j) => values.where((v) => v.name == j).firstOrNull;
}

/// Fantasy teeth (and tongue) in every mouth: whole painted mouths,
/// their lips brought to the head's own colour (the painted sheet's
/// order).
enum RTeeth {
  vampire('Vampire fangs'),
  shark('Shark teeth'),
  serpent('Serpent fangs and tongue'),
  orc('Orc tusks'),
  robot('Steel teeth');

  const RTeeth(this.label);
  final String label;

  static RTeeth? of(Object? j) => values.where((v) => v.name == j).firstOrNull;
}

class RFaceLook {
  const RFaceLook({
    this.head,
    this.face = 40,
    this.shape,
    this.age = 0.2,
    this.tone,
    this.nose,
    this.eyes,
    this.ears,
    this.lips,
    this.brows,
    this.iris,
    this.teeth,
    this.beard = RBeard.none,
    this.moustache = false,
    this.glasses = false,
    this.roots,
  });

  /// The bodies' own faces: young whole heads, as the bodies are young.
  static const man = RFaceLook(head: 20);
  static const woman = RFaceLook(head: 0);

  /// The whole head it starts from (0..[RFaceArt.heads] - 1: the
  /// twenty women, then the twenty men), with its own skin, nose, eyes,
  /// ears, lips and brows; or null: the bare face [face].
  final int? head;

  /// Without a [head]: the bare face (0..[RFaceArt.tones] - 1), whose
  /// parts are the sheets' of the same number unless others are chosen.
  final int face;

  /// A bare face's outline: the whole head (0..[RFaceArt.heads] - 1)
  /// whose measured shape its head takes (width by height, jaw, chin,
  /// skull, nose), or null: the body's own head.
  final int? shape;

  /// How old the skin is, 0 (young: smooth) to 1 (the lines and folds
  /// of age at their fullest).
  final double age;

  /// The whole head the head's shape is measured from, if any.
  int? get outline => head ?? shape;

  /// The skin tone in place of the start's own (0..[RFaceArt.tones] -
  /// 1), or null.
  final int? tone;

  /// The parts in place of the start's own (each 0..[RFaceArt.parts] -
  /// 1), or null. [ears]: on a whole head, the ears of
  /// another head (0..[RFaceArt.heads] - 1).
  final int? nose, eyes, ears, lips, brows;

  /// Whether its eyes blink and glance with pictures of their own
  /// (eyes that came with them, [RFaceArt.eyesMove]; a fantasy iris is
  /// laid in the sheet's eyes).
  bool get eyesMove {
    final e = part(eyes);
    return e != null && iris == null && RFaceArt.eyesMove(e);
  }

  /// The fantasy iris its eyes have, or null: their own.
  final RIris? iris;

  /// The fantasy teeth its mouths have, or null: ordinary ones.
  final RTeeth? teeth;
  final RBeard beard;
  final bool moustache, glasses;

  /// The colour (ARGB) of the beard worn over it as a piece of its own
  /// (`low_beards.dart`), or null: its roots are painted round the mouth
  /// and the moustache is in its colour. Not the face's own: it comes from
  /// what is worn, and is not saved with it.
  final int? roots;

  /// This face under a beard of its own in the colour [color].
  RFaceLook grown(int color) => RFaceLook(
    head: head,
    face: face,
    shape: shape,
    age: age,
    tone: tone,
    nose: nose,
    eyes: eyes,
    ears: ears,
    lips: lips,
    brows: brows,
    iris: iris,
    teeth: teeth,
    beard: beard,
    moustache: moustache,
    glasses: glasses,
    roots: color,
  );

  /// The tone of the skin tones' sheet the skin is nearest (a bare
  /// face's own, or the tone chosen), or null: a whole head's own.
  int? get skin => tone ?? (head == null ? face : null);

  /// A part's tile: the one chosen, or on a bare face its own.
  int? part(int? chosen) => chosen ?? (head == null ? face : null);

  RFaceLook copyWith({
    int? Function()? head,
    int? face,
    int? Function()? shape,
    double? age,
    int? Function()? tone,
    int? Function()? nose,
    int? Function()? eyes,
    int? Function()? ears,
    int? Function()? lips,
    int? Function()? brows,
    RIris? Function()? iris,
    RTeeth? Function()? teeth,
    RBeard? beard,
    bool? moustache,
    bool? glasses,
  }) => RFaceLook(
    head: head == null ? this.head : head(),
    face: face ?? this.face,
    shape: shape == null ? this.shape : shape(),
    age: age ?? this.age,
    tone: tone == null ? this.tone : tone(),
    nose: nose == null ? this.nose : nose(),
    eyes: eyes == null ? this.eyes : eyes(),
    ears: ears == null ? this.ears : ears(),
    lips: lips == null ? this.lips : lips(),
    brows: brows == null ? this.brows : brows(),
    iris: iris == null ? this.iris : iris(),
    teeth: teeth == null ? this.teeth : teeth(),
    beard: beard ?? this.beard,
    moustache: moustache ?? this.moustache,
    glasses: glasses ?? this.glasses,
  );

  String get key =>
      '$head,$face,$shape,${age.toStringAsFixed(2)},$tone,$nose,$eyes,$ears,$lips,$brows,'
      '${beard.index}${moustache ? 1 : 0}${glasses ? 1 : 0},${iris?.name},${teeth?.name}'
      '${roots == null ? '' : ',$roots'}';

  Map<String, Object?> toJson() => {
    'head': ?head,
    if (head == null) 'face': face,
    if (head == null) 'shape': ?shape,
    'age': age,
    'tone': ?tone,
    'nose': ?nose,
    'eyes': ?eyes,
    'ears': ?ears,
    'lips': ?lips,
    'brows': ?brows,
    'iris': ?iris?.name,
    'teeth': ?teeth?.name,
    if (beard != RBeard.none) 'beard': beard.name,
    if (moustache) 'moustache': true,
    if (glasses) 'glasses': true,
  };

  factory RFaceLook.fromJson(Object? j, {RFaceLook or = man}) {
    if (j is! Map) return or;
    int? n(String k, [int? most]) {
      final count = most ?? RFaceArt.tones;
      final v = j[k];
      return v is num ? v.round().clamp(0, count - 1) : null;
    }

    final head = n('head', RFaceArt.heads);
    final face = n('face');
    return RFaceLook(
      head: head ?? (face == null ? or.head : null),
      face: face ?? or.face,
      shape: head != null
          ? null
          : face != null
          ? n('shape', RFaceArt.heads)
          : or.shape,
      age: j['age'] is num ? (j['age'] as num).toDouble().clamp(0.0, 1.0) : 0.2,
      tone: n('tone'),
      nose: n('nose', RFaceArt.parts),
      eyes: n('eyes', RFaceArt.parts),
      ears: n(
        'ears',
        head == null && face != null ? RFaceArt.tones : RFaceArt.heads,
      ),
      lips: n('lips', RFaceArt.parts),
      brows: n('brows', RFaceArt.parts),
      iris: RIris.of(j['iris']),
      teeth: RTeeth.of(j['teeth']),
      beard: RBeard.of(j['beard']),
      moustache: j['moustache'] == true,
      glasses: j['glasses'] == true,
    );
  }

  @override
  bool operator ==(Object other) => other is RFaceLook && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
