part of 'tabs.dart';

// The Face category: every part of the face picked (its type), placed
// (up-down, spacing, rotate, size, with a reset) and coloured, each page
// one list of rows: the cursor goes down it, left and right change a row
// there and then, A opens a grid of pictures.

/// The Face category's pages.
final faceSubTabs = <SubTab>[
  SubTab('Faces', Framing.face, _facesPage),
  SubTab('Eyes', Framing.eyes, _eyesPage),
  SubTab('Brows', Framing.eyes, _browsPage),
  SubTab('Nose', Framing.face, _nosePage),
  SubTab('Mouth', Framing.face, _mouthPage),
  SubTab('Beard', Framing.face, _beardPage),
  SubTab('Marks', Framing.face, _marksPage),
  SubTab('Shape', Framing.face, _shapePage),
];

/// Steps of a placement number from one end to the other.
const placeSteps = 40;

/// One placement number of the face (its JSON [key]): "+3" from where
/// it rests.
NumberRow _place(
  TabCtx ctx,
  String label,
  String key,
  double value,
  double lo,
  double hi, {
  double? rest,
  Map<String, Object?> Function(double v)? also,
}) => NumberRow(
  label,
  id: 'place-$key',
  value: value,
  min: lo,
  max: hi,
  steps: placeSteps,
  rest: rest ?? (const FaceDesign().toJson()[key] as num?)?.toDouble(),
  onChanged: (v) => ctx.set(
    _withFace(ctx.d, {key: v, ...?also?.call(v)}),
    group: 'face.$key',
  ),
);

/// A placement number by its range in [FaceDesign.placementRanges].
NumberRow _placed(TabCtx ctx, String label, String key, double value) {
  final (lo, hi) = FaceDesign.placementRanges[key]!;
  // (At rest these are left out of the JSON: turns and shifts rest at
  // 0, sizes at 1.)
  return _place(ctx, label, key, value, lo, hi, rest: lo < 0 ? 0 : 1);
}

/// "Reset": puts [keys] of the face back as a new face has them.
ActionRow _reset(TabCtx ctx, String what, List<String> keys) {
  final rest = const FaceDesign().toJson();
  return ActionRow(
    'Reset $what',
    id: 'reset-$what',
    key: ValueKey('reset-$what'),
    icon: Icons.restart_alt,
    run: (_) => ctx.set(_withFace(ctx.d, {for (final k in keys) k: rest[k]})),
  );
}

/// A colour of the face (its JSON [key]; null: [noneLabel]).
ColourRow _faceColour(
  TabCtx ctx,
  String label,
  String key,
  int? value,
  List<(String, int)> palette, {
  String? noneLabel,
}) => colourRow(
  ctx,
  label,
  value,
  palette,
  (c) => _withFace(ctx.d, {key: c}),
  allowNone: noneLabel != null,
  noneLabel: noneLabel ?? 'Auto',
  id: 'colour-$key',
);

/// What a piercing is made of, and its colour where the material takes
/// one.
List<PageRow> _jewel(TabCtx ctx, String key, Jewel? jewel) {
  final j = jewel ?? const Jewel();
  return [
    optRow(
      ctx,
      'Jewel',
      [
        for (final m in JewelMaterial.values)
          Opt(
            m.label,
            _withFace(ctx.d, {
              key: Jewel(m, m.tintable ? j.color : null).toJson(),
            }),
            m == j.material,
            swatch: m == j.material ? j.color : m.color,
          ),
      ],
      pictures: false,
      id: 'jewel-$key',
    ),
    if (j.material.tintable)
      colourRow(
        ctx,
        'Jewel colour',
        j.color,
        clothPalette,
        (c) => _withFace(ctx.d, {key: Jewel(j.material, c).toJson()}),
        id: 'jewelColour-$key',
      ),
  ];
}

/// The plain style a face feature [id] is drawn as: itself, a pierced
/// style's base (null: the usual one), or the style of a
/// `style+piercing`.
String? _plainOf(List<FaceFeature> all, String? id) {
  if (id == null) return null;
  final f = all.where((s) => s.id == id).firstOrNull;
  if (f != null) return f.piercing == null ? id : f.base;
  final at = id.indexOf('+');
  return at < 0 ? id : id.substring(0, at);
}

/// [plain] with the "None" (the part off) of [all].
List<FaceFeature> _withOff(List<FaceFeature> plain, List<FaceFeature> all) => [
  ...plain,
  ...all.where((f) => f.id == 'none' && !plain.contains(f)),
];

/// Where `kept` holds the plain style a piercing's own style replaced.
String _keptStyle(String key) => 'face.$key';

/// The styles in [list] that have a piercing ("None" goes back to the
/// plain style under the one worn), and the jewel if one is worn.
List<PageRow> _piercings(
  TabCtx ctx,
  List<FaceFeature> list,
  String key,
  String? current,
  String jewelKey,
  Jewel? jewel,
  Framing framing,
) {
  // (A listed pierced style, or any plain style with a piercing,
  // `style+piercing`: shown as that piercing.)
  final listed = list.any((f) => f.id == current);
  final pierced = current != null && current.contains('+') && !listed
      ? current.substring(current.indexOf('+') + 1)
      : list.where((f) => f.id == current).firstOrNull?.piercing;
  final worn = pierced != null;
  // (The plain style worn before a piercing that comes on a style of its
  // own: put aside in `kept`, and back when that piercing comes off.)
  final stashed = ctx.d.kept[_keptStyle(key)];
  final plain = stashed != null
      ? (stashed.isEmpty ? null : stashed)
      : _plainOf(list, current);
  CharacterDesign wear(String? id, {String? keep}) {
    final d = _withFace(ctx.d, {key: id});
    return d.copyWith(
      kept: {
        for (final e in d.kept.entries)
          if (e.key != _keptStyle(key)) e.key: e.value,
        _keptStyle(key): ?keep,
      },
    );
  }

  // A piercing of its own goes on the plain style worn; one that comes
  // on a style keeps the one it replaces.
  final opts = <(String, CharacterDesign, String?)>[
    ('None', wear(worn ? plain : current), worn ? plain : current),
    for (final f in list)
      if (f.piercing != null)
        if (f.base == null)
          (
            f.label,
            wear(plain == null ? f.id : '$plain+${f.piercing}'),
            plain == null ? f.id : '$plain+${f.piercing}',
          )
        // (One on the style worn already is the plain piercing: not twice.)
        else if (f.base != plain)
          (f.label, wear(f.id, keep: plain ?? ''), f.id),
  ];
  var marked = false;
  return [
    optRow(
      ctx,
      'Piercing',
      [
        for (final (i, (label, d, id)) in opts.indexed)
          Opt(label, d, () {
            // (Only the first of two that wear the same.)
            if (marked) return false;
            final on = i == 0 ? !worn : worn && id == current;
            return marked = on;
          }()),
      ],
      framing: framing,
      id: 'piercing-$key',
    ),
    if (worn) ..._jewel(ctx, jewelKey, jewel),
  ];
}

// ------------------------------------------------------------ faces

/// Whole faces to start from: an eye shape (by its place in the list,
/// so it holds whatever eyes the kit has) and the numbers and styles
/// that differ from a new face. Colours, piercings, marks and the beard
/// are left as they are.
const _facePresets = <(String, int, Map<String, Object?>)>[
  ('Plain', 0, {}),
  (
    'Bright',
    1,
    {
      'eyeW': 0.22,
      'eyeH': 0.24,
      'eyeY': 0.38,
      'browStyle': 'thinArch',
      'mouthStyle': 'small',
    },
  ),
  (
    'Doll',
    2,
    {
      'eyeW': 0.26,
      'eyeH': 0.28,
      'eyeY': 0.37,
      'nose': 0.5,
      'mouthSize': 0.7,
      'lashes': true,
      'browStyle': 'thinArch',
    },
  ),
  (
    'Sharp',
    3,
    {
      'eyeTilt': 0.6,
      'eyeH': 0.16,
      'browTilt': 0.5,
      'browStyle': 'tapered',
      'jaw': 0.9,
      'chin': 1.6,
    },
  ),
  (
    'Soft',
    4,
    {
      'eyeTilt': -0.5,
      'browTilt': -0.4,
      'width': 1.08,
      'jaw': 1.15,
      'chin': 0.8,
    },
  ),
  (
    'Stern',
    5,
    {
      'eyeH': 0.15,
      'browStyle': 'thick',
      'browY': -0.03,
      'browTilt': 0.7,
      'browSize': 1.25,
      'mouthStyle': 'flat',
    },
  ),
  (
    'Sleepy',
    6,
    {
      'eyeH': 0.13,
      'eyeW': 0.2,
      'browY': 0.03,
      'browStyle': 'straight',
      'mouthSize': 0.8,
    },
  ),
  ('Wide-set', 7, {'eyeGap': 0.25, 'eyeW': 0.16, 'eyeH': 0.18, 'noseW': 1.5}),
  (
    'Small',
    8,
    {
      'eyeGap': 0.165,
      'eyeW': 0.14,
      'eyeH': 0.15,
      'mouthSize': 0.7,
      'nose': 0.6,
      'browSize': 0.8,
    },
  ),
  ('Big grin', 9, {'mouthStyle': 'cat', 'mouthSize': 1.45, 'eyeH': 0.2}),
  (
    'Long',
    10,
    {'width': 0.9, 'jaw': 0.85, 'chin': 2.0, 'eyeY': 0.43, 'mouthY': 0.2},
  ),
  (
    'Round',
    11,
    {
      'width': 1.14,
      'jaw': 1.25,
      'chin': 0.7,
      'eyeY': 0.37,
      'eyeGap': 0.23,
      'mouthStyle': 'small',
    },
  ),
  (
    'Fang kid',
    12,
    {
      'eyeW': 0.21,
      'eyeH': 0.22,
      'nose': 0.6,
      'mouthStyle': 'fang',
      'browStyle': 'dashes',
      'freckles': true,
    },
  ),
  (
    'Bushy',
    13,
    {
      'browStyle': 'bushy',
      'browSize': 1.3,
      'browThick': 1.6,
      'nose': 1.4,
      'noseW': 1.4,
      'jaw': 1.1,
    },
  ),
];

/// The face keys a preset sets (back to a new face's, then its own).
const _presetKeys = [
  'eyeY', 'eyeGap', 'eyeW', 'eyeH', 'eyeTilt', //
  'browY', 'browGap', 'browTilt', 'browSize', 'browThick', 'browStyle',
  'nose', 'noseW', 'noseY', 'mouthY', 'mouthSize', 'mouthStyle',
  'width', 'jaw', 'chin', 'lashes', 'lashStyle', 'freckles',
];

List<PageRow> _facesPage(TabCtx ctx) {
  final f = ctx.d.face;
  // (The presets go by places in the eye list: "None" is not one.)
  final eyes = [
    for (final e in partsFor(ctx.d, PartSlot.eyes))
      if (e.id != noEyes.id) e,
  ];
  final rest = const FaceDesign().toJson();
  final now = jsonEncode(ctx.d.toJson());
  final presets = <Opt<CharacterDesign>>[
    for (final (label, eye, own) in _facePresets)
      () {
        // (A style that is pierced keeps its piercing only if the
        // preset leaves that style alone.)
        final r = _withFace(ctx.d, {
          for (final k in _presetKeys) k: rest[k],
          if (eyes.isNotEmpty) 'eyes': eyes[eye % eyes.length].id,
          ...own,
        });
        return Opt(label, r, jsonEncode(r.toJson()) == now);
      }(),
  ];
  Opt<CharacterDesign> eyeOpt(FacetPart e) =>
      Opt(e.label, _withFace(ctx.d, {'eyes': e.id}), f.eyes == e.id);
  return [
    optRow(
      ctx,
      'Whole face',
      presets,
      framing: Framing.face,
      none: 'Your own',
      help: 'A whole face in one go; the colours, marks and beard stay.',
    ),
    HeadingRow('Part by part'),
    optRow(ctx, 'Eyes', [
      eyeOpt(noEyes),
      for (final e in eyes) eyeOpt(e),
    ], framing: Framing.eyes),
    optRow(
      ctx,
      'Brows',
      // (Plain styles: a piercing worn stays on, as on its own page.)
      _featureOpts(
        ctx,
        _withOff(plainBrowStyles, browStyles),
        'browStyle',
        _plainOf(browStyles, f.browStyle),
        defaultLabel: 'Eyes\' own',
        piercing: browPiercing(f.browStyle),
        offFirst: true,
      ),
      framing: Framing.eyes,
    ),
    optRow(
      ctx,
      'Nose',
      _featureOpts(
        ctx,
        plainNoseStyles,
        'noseStyle',
        _plainOf(noseStyles, f.noseStyle),
        defaultLabel: 'Eyes\' own',
        piercing: nosePiercing(f.noseStyle),
        offFirst: true,
      ),
      framing: Framing.face,
    ),
    optRow(
      ctx,
      'Mouth',
      _featureOpts(
        ctx,
        _withOff(plainMouthStyles, mouthStyles),
        'mouthStyle',
        _plainOf(mouthStyles, f.mouthStyle),
        defaultLabel: 'Plain',
        piercing: mouthPiercing(f.mouthStyle),
        offFirst: true,
      ),
      framing: Framing.face,
    ),
    optRow(
      ctx,
      'Lips',
      _featureOpts(ctx, lipStyles, 'lips', f.lips, defaultLabel: 'None'),
      framing: Framing.face,
    ),
    optRow(
      ctx,
      'Beard',
      _featureOpts(ctx, beardStyles, 'beard', f.beard, defaultLabel: 'None'),
      framing: Framing.face,
    ),
  ];
}

// ------------------------------------------------------------ eyes

List<PageRow> _eyesPage(TabCtx ctx) {
  final f = ctx.d.face;
  return [
    optRow(ctx, 'Eye shape', [
      // (None first.)
      for (final e in [
        noEyes,
        for (final e in partsFor(ctx.d, PartSlot.eyes))
          if (e.id != noEyes.id) e,
      ])
        Opt(e.label, _withFace(ctx.d, {'eyes': e.id}), f.eyes == e.id),
    ], framing: Framing.eyes),
    // (How many: two, one in the middle, or a third in the forehead.)
    if (f.eyes != noEyes.id)
      optRow(
        ctx,
        'Eye layout',
        [
          for (final (l, label) in const [
            (EyeLayout.two, 'Two'),
            (EyeLayout.one, 'One centred'),
            (EyeLayout.three, 'Three'),
          ])
            Opt(
              label,
              _withFace(ctx.d, {'eyeLayout': l.name}),
              f.eyeLayout == l,
            ),
        ],
        framing: Framing.eyes,
        id: 'eyeLayout',
      ),
    // (No eyes: nothing to light, colour or lash; they keep their places,
    // which the brows go by.)
    if (f.eyes == noEyes.id)
      NoteRow('No eyes: pick a shape to bring them back.')
    else ...[
      optRow(
        ctx,
        'Highlights',
        _featureOpts(
          ctx,
          highlightStyles,
          'highlight',
          f.highlight,
          defaultLabel: 'Shape\'s own',
        ),
        framing: Framing.eyes,
        tile: 0.85,
      ),
      // (Eyes drawn as solid dots have no pupil to change.)
      if (eyesHavePupil(f.eyes))
        optRow(
          ctx,
          'Pupils',
          _featureOpts(
            ctx,
            pupilStyles,
            'pupil',
            f.pupil,
            defaultLabel: 'Shape\'s own',
          ),
          framing: Framing.eyes,
          tile: 0.85,
        )
      else
        NoteRow('These eyes are solid dots: they have no pupil to change.'),
      optRow(
        ctx,
        'Under the eyes',
        [
          for (final s in underEyeStyles)
            Opt(s.label, _withFace(ctx.d, {'under': s.id}), f.under == s.id),
        ],
        framing: Framing.eyes,
        tile: 0.85,
      ),
      ..._lashRows(ctx),
      colourRow(
        ctx,
        'Iris colour',
        ctx.d.colors[ColorChannel.eye],
        irisColors,
        (c) => withColors(ctx.d, {ColorChannel.eye: c ?? irisColors.first.$2}),
        id: 'iris',
      ),
      if (f.eyeLayout == EyeLayout.three) ..._thirdEyeRows(ctx),
    ],
    HeadingRow('Position'),
    _place(ctx, 'Up/down', 'eyeY', f.eyeY, 0.3, 0.5),
    // (One eye in the middle: no spacing, nothing to turn.)
    if (f.eyeLayout != EyeLayout.one) ...[
      _place(ctx, 'Spacing', 'eyeGap', f.eyeGap, 0.15, 0.26),
      _placed(ctx, 'Rotate', 'eyeTilt', f.eyeTilt),
    ],
    // (Size keeps the eye's shape: the height goes with the width.)
    _place(
      ctx,
      'Size',
      'eyeW',
      f.eyeW,
      0.12,
      0.26,
      also: (v) => {'eyeH': (f.eyeH * v / f.eyeW).clamp(0.12, 0.28)},
    ),
    _place(ctx, 'Height', 'eyeH', f.eyeH, 0.12, 0.28),
    _reset(ctx, 'eyes', const ['eyeY', 'eyeGap', 'eyeTilt', 'eyeW', 'eyeH']),
  ];
}

/// The third eye of [EyeLayout.three]: its own shape, colour and pupil.
List<PageRow> _thirdEyeRows(TabCtx ctx) {
  final f = ctx.d.face;
  final shape = f.thirdEye ?? f.eyes;
  return [
    HeadingRow('Third eye'),
    optRow(
      ctx,
      'Third eye shape',
      [
        Opt(
          'Same as the pair',
          _withFace(ctx.d, {'thirdEye': null}),
          f.thirdEye == null,
        ),
        for (final e in partsFor(ctx.d, PartSlot.eyes))
          if (e.id != noEyes.id)
            Opt(
              e.label,
              _withFace(ctx.d, {'thirdEye': e.id}),
              f.thirdEye == e.id,
            ),
      ],
      framing: Framing.eyes,
      id: 'thirdEye',
    ),
    _faceColour(
      ctx,
      'Third eye colour',
      'thirdEyeColor',
      f.thirdEyeColor,
      irisColors,
      noneLabel: 'Same as the pair',
    ),
    if (eyesHavePupil(shape))
      optRow(
        ctx,
        'Third eye pupil',
        _featureOpts(
          ctx,
          pupilStyles,
          'thirdPupil',
          f.thirdPupil,
          defaultLabel: 'Shape\'s own',
        ),
        framing: Framing.eyes,
        tile: 0.85,
      ),
  ];
}

// ------------------------------------------------------------ brows

List<PageRow> _browsPage(TabCtx ctx) {
  final f = ctx.d.face;
  return [
    optRow(
      ctx,
      'Brow style',
      _featureOpts(
        ctx,
        _withOff(plainBrowStyles, browStyles),
        'browStyle',
        // (A pierced style is its plain style with the piercing, kept
        // when another plain style is picked.)
        _plainOf(browStyles, f.browStyle),
        defaultLabel: 'Eyes\' own',
        piercing: browPiercing(f.browStyle),
        offFirst: true,
      ),
      framing: Framing.eyes,
    ),
    // (Over a single eye: one short brow, or the two meeting.)
    if (f.eyeLayout == EyeLayout.one &&
        _plainOf(browStyles, f.browStyle) != 'none')
      optRow(
        ctx,
        'Brows over one eye',
        [
          for (final (b, label) in const [
            (MonoBrow.centred, 'One centred'),
            (MonoBrow.meeting, 'Two meeting'),
            (MonoBrow.normal, 'Normal two'),
          ])
            Opt(label, _withFace(ctx.d, {'monoBrow': b.name}), f.monoBrow == b),
        ],
        framing: Framing.eyes,
        id: 'monoBrow',
      ),
    // (Nothing to pierce with the part off.)
    if (_plainOf(browStyles, f.browStyle) != 'none')
      ..._piercings(
        ctx,
        browStyles,
        'browStyle',
        f.browStyle,
        'browJewel',
        f.browJewel,
        Framing.eyes,
      ),
    if (_plainOf(browStyles, f.browStyle) == 'none')
      NoteRow('No brows: nothing to colour or place.')
    else ...[
      _faceColour(
        ctx,
        'Brow colour',
        'browColor',
        f.browColor,
        _hairPalette,
        noneLabel: 'Hair colour',
      ),
      HeadingRow('Position'),
      _placed(ctx, 'Up/down', 'browY', f.browY),
      _placed(ctx, 'Spacing', 'browGap', f.browGap),
      _place(ctx, 'Rotate', 'browTilt', f.browTilt, -1, 1),
      _placed(ctx, 'Size', 'browSize', f.browSize),
      _place(ctx, 'Thickness', 'browThick', f.browThick, 0.5, 2.0),
      _reset(ctx, 'brows', const [
        'browY',
        'browGap',
        'browTilt',
        'browSize',
        'browThick',
      ]),
    ],
  ];
}

/// The lashes: on or off, their style and their colour. Off is the only
/// "no lashes" (the style row has no "None" of its own), and a style or
/// a colour is offered only where it would show.
List<PageRow> _lashRows(TabCtx ctx) {
  final f = ctx.d.face;
  final on = f.lashes && f.lashStyle != 'none';
  final own = eyesHaveOwnLashes(f.eyes);
  final shows = on && (own || f.lashStyle != null);
  return [
    // (Eyes without lashes of their own have nothing to switch until a
    // style is picked.)
    if (own || f.lashStyle != null)
      SwitchRow(
        'Lashes',
        value: on,
        onChanged: (v) => ctx.set(
          _withFace(ctx.d, {
            'lashes': v,
            if (f.lashStyle == 'none') 'lashStyle': null,
          }),
        ),
      ),
    if (on || !own)
      optRow(
        ctx,
        'Lash style',
        [
          Opt(
            own ? 'Eyes\' own' : 'None',
            _withFace(ctx.d, {'lashStyle': null}),
            own ? f.lashStyle == null : f.lashStyle == null || !on,
          ),
          for (final l in lashStyles)
            if (l.id != 'none')
              Opt(
                l.label,
                _withFace(ctx.d, {'lashStyle': l.id, 'lashes': true}),
                on && f.lashStyle == l.id,
              ),
        ],
        framing: Framing.eyes,
        tile: 0.85,
      ),
    if (shows || f.under == 'lowerLashes')
      _faceColour(
        ctx,
        'Lash colour',
        'lashColor',
        f.lashColor,
        lashColors,
        noneLabel: 'Line colour',
      )
    else
      NoteRow(
        own
            ? 'Lash style and colour show once Lashes is on.'
            : 'These eyes have no lashes of their own: pick a lash style.',
      ),
  ];
}

// ------------------------------------------------------------ nose

List<PageRow> _nosePage(TabCtx ctx) {
  final f = ctx.d.face;
  // (Left alone, the nose sits a set way under the eyes.)
  final rest = f.eyeY - f.eyeH * 0.72;
  return [
    optRow(
      ctx,
      'Nose',
      _featureOpts(
        ctx,
        plainNoseStyles,
        'noseStyle',
        // (A pierced style is its plain style with the piercing, kept
        // when another plain style is picked.)
        _plainOf(noseStyles, f.noseStyle),
        defaultLabel: 'Eyes\' own',
        piercing: nosePiercing(f.noseStyle),
        offFirst: true,
      ),
      framing: Framing.face,
    ),
    // (Nothing to pierce with the part off.)
    if (_plainOf(noseStyles, f.noseStyle) != 'none')
      ..._piercings(
        ctx,
        noseStyles,
        'noseStyle',
        f.noseStyle,
        'noseJewel',
        f.noseJewel,
        Framing.face,
      ),
    if (_plainOf(noseStyles, f.noseStyle) == 'none')
      NoteRow('No nose: nothing to place.')
    else ...[
      HeadingRow('Position'),
      _place(
        ctx,
        'Up/down',
        'noseY',
        f.noseY ?? rest,
        rest - 0.06,
        rest + 0.06,
        rest: rest,
      ),
      // (No nose drawn: nothing to size.)
      if (_plainOf(noseStyles, f.noseStyle) != 'none') ...[
        _place(ctx, 'Size', 'nose', f.nose, 0.4, 1.6),
        _place(ctx, 'Width', 'noseW', f.noseW, 0.5, 2.0),
      ],
      _reset(ctx, 'nose', const ['noseY', 'nose', 'noseW']),
    ],
  ];
}

// ------------------------------------------------------------ mouth

List<PageRow> _mouthPage(TabCtx ctx) {
  final f = ctx.d.face;
  return [
    optRow(
      ctx,
      'Mouth',
      _featureOpts(
        ctx,
        _withOff(plainMouthStyles, mouthStyles),
        'mouthStyle',
        // (A pierced style is its plain style with the piercing, kept
        // when another plain style is picked.)
        _plainOf(mouthStyles, f.mouthStyle),
        defaultLabel: 'Plain',
        piercing: mouthPiercing(f.mouthStyle),
        offFirst: true,
      ),
      framing: Framing.face,
    ),
    if (_plainOf(mouthStyles, f.mouthStyle) == 'none')
      NoteRow('No mouth: lips show once a mouth is picked.')
    else ...[
      optRow(
        ctx,
        'Lips',
        _featureOpts(ctx, lipStyles, 'lips', f.lips, defaultLabel: 'None'),
        framing: Framing.face,
      ),
      // (The lip line is drawn in the skin's shade: it has no colour.)
      if (f.lips != null && f.lips != 'line')
        _faceColour(
          ctx,
          'Lip colour',
          'lipColor',
          f.lipColor,
          lipColors,
          noneLabel: 'Rose (default)',
        )
      else
        NoteRow(
          f.lips == null
              ? 'The lip colour shows once a lip style is on.'
              : 'The lip line has no colour: pick another lip style to colour '
                    'the lips.',
        ),
    ],
    // (Nothing to pierce with the part off.)
    if (_plainOf(mouthStyles, f.mouthStyle) != 'none')
      ..._piercings(
        ctx,
        mouthStyles,
        'mouthStyle',
        f.mouthStyle,
        'mouthJewel',
        f.mouthJewel,
        Framing.face,
      ),
    if (_plainOf(mouthStyles, f.mouthStyle) == 'none')
      NoteRow('No mouth: nothing to place.')
    else ...[
      HeadingRow('Position'),
      _place(ctx, 'Up/down', 'mouthY', f.mouthY, 0.1, 0.24),
      _placed(ctx, 'Size', 'mouthSize', f.mouthSize),
      _reset(ctx, 'mouth', const ['mouthY', 'mouthSize']),
    ],
  ];
}

// ------------------------------------------------------------ beard

List<PageRow> _beardPage(TabCtx ctx) {
  final f = ctx.d.face;
  return [
    optRow(
      ctx,
      'Beard',
      _featureOpts(ctx, beardStyles, 'beard', f.beard, defaultLabel: 'None'),
      framing: Framing.face,
    ),
    if (f.beard != null)
      _faceColour(
        ctx,
        'Beard colour',
        'beardColor',
        f.beardColor,
        beardColors,
        noneLabel: 'Hair colour',
      )
    else
      NoteRow('The beard colour shows once a beard is on.'),
  ];
}

// ------------------------------------------------------------ marks

const _blushPalette = <(String, int)>[
  ('Pink', 0xFFFF8C9C),
  ('Rose', 0xFFFF6E8A),
  ('Coral', 0xFFE8705A),
  ('Berry', 0xFFD8607A),
  ('Peach pink', 0xFFFFA0B4),
  ('Mauve', 0xFFC86A8C),
  ('Mint', 0xFF7CE0B8),
  ('Sky', 0xFF7CC8FF),
  ('Lilac', 0xFFC8A8F0),
];

/// The marks drawn in the paint colour.
const _paintedMarks = {'stripes', 'star', 'heart', 'shadow'};

List<PageRow> _marksPage(TabCtx ctx) {
  final f = ctx.d.face;
  return [
    optRow(ctx, 'Age', [
      for (final (i, a) in faceAges.indexed)
        Opt(a.label, _withFace(ctx.d, {'age': i}), f.age == i),
    ], framing: Framing.face),
    SwitchRow(
      'Freckles',
      value: f.freckles,
      onChanged: (v) => ctx.set(_withFace(ctx.d, {'freckles': v})),
    ),
    optRow(
      ctx,
      'Blush',
      // (No blush first, then the soft ovals a face has unless told: the
      // ids are saved, not the places.)
      switch (_featureOpts(
        ctx,
        blushStyles,
        'blushStyle',
        f.blushStyle,
        defaultLabel: 'Soft ovals',
      )) {
        [final soft, final none, ...final rest] => [none, soft, ...rest],
        final all => all,
      },
      framing: Framing.face,
    ),
    channelRow(
      ctx,
      ColorChannel.blush,
      label: 'Blush colour',
      palette: _blushPalette,
      allowNone: true,
      noneLabel: 'From the skin',
    ),
    optRow(
      ctx,
      'Marks and paint',
      [
        for (final m in faceMarks)
          Opt(
            m.label,
            _withFace(ctx.d, {
              'marks': f.marks.contains(m.id)
                  ? [
                      for (final x in f.marks)
                        if (x != m.id) x,
                    ]
                  : [...f.marks, m.id].take(maxFaceMarks).toList(),
            }),
            f.marks.contains(m.id),
          ),
      ],
      framing: Framing.face,
      kind: ChoiceKind.many,
      none: 'None',
      help: 'Up to $maxFaceMarks at once: A puts one on or takes it off.',
    ),
    // (Only the paints take it: freckles, moles, the plaster, the scar
    // and the wings keep their own colours.)
    if (f.marks.any(_paintedMarks.contains))
      _faceColour(
        ctx,
        'Paint colour',
        'markColor',
        f.markColor,
        clothPalette,
        noneLabel: 'Accent colour',
      )
    else
      NoteRow(
        'The paint colour shows once face paint (stripes, a star, a heart) '
        'or eye shadow is on.',
      ),
  ];
}

// ------------------------------------------------------------ shape

List<PageRow> _shapePage(TabCtx ctx) {
  final f = ctx.d.face;
  return [
    _place(ctx, 'Width', 'width', f.width, 0.85, 1.15),
    _place(ctx, 'Jaw', 'jaw', f.jaw, 0.8, 1.3),
    _place(ctx, 'Chin', 'chin', f.chin, 0.6, 2.2),
    _reset(ctx, 'shape', const ['width', 'jaw', 'chin']),
    HeadingRow('Ears'),
    SwitchRow(
      'Ears showing',
      value: f.ears,
      onChanged: (v) => ctx.set(_withFace(ctx.d, {'ears': v})),
    ),
    // (The size only shows on ears that show.)
    if (f.ears) _place(ctx, 'Ear size', 'earSize', f.earSize, 0.6, 1.5),
  ];
}
