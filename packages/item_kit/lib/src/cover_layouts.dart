/// The Cover Studio's layouts as data: where a cover's title, author,
/// picture slot, frame, rules, bands and fields go. Each is one of the
/// layout codes of the reference study (real covers sorted by how they
/// are laid out); the painter (`cover_studio.dart`) reads only this.
///
/// Boxes are fractions of the cover (0..1 across from its left as seen,
/// 0..1 down from its head). Boxes marked "spine side" are mirrored on a
/// book read right to left.
library;

/// A box on a cover, in fractions of its width and height.
class CoverBox {
  const CoverBox(this.x, this.y, this.w, this.h);
  final double x, y, w, h;

  double get cx => x + w / 2;
  double get cy => y + h / 2;
}

/// What fills a layout's picture slot when no picture is chosen (a
/// chosen picture or emblem goes in any of them).
enum CoverPicture {
  /// An emblem from the ornament library.
  ornament,

  /// A fleuron (a small printer's flower), unless an emblem is chosen.
  fleuron,

  /// A big picture (a pulp's painting, a picture book's scene).
  scene,
}

/// One layout.
class CoverLayout {
  const CoverLayout(
    this.id,
    this.label,
    this.note, {
    required this.title,
    this.titleLines = 3,
    this.author,
    this.picture,
    this.pictureKind = CoverPicture.ornament,
    this.frame = 0,
    this.doubleFrame = false,
    this.rules = const [],
    this.panel,
    this.pasted = false,
    this.band,
    this.field,
    this.stripes = 0,
    this.pattern = false,
    this.badge,
    this.cartouche = false,
    this.placeholder = true,
    this.caps = false,
    this.ruleStyle = 'plain',
    this.corner,
  });

  /// The layout code (as in the reference study), its name and a note.
  final String id, label, note;

  /// Where the title goes, in at most [titleLines] lines.
  final CoverBox title;
  final int titleLines;

  /// Where the author's name goes (null: none on the front).
  final CoverBox? author;

  /// The picture slot: where an illustration or ornament from the art
  /// library goes (null: none). Until that library is drawn the slot
  /// holds the design's emblem, or a plain placeholder shape.
  final CoverBox? picture;
  final CoverPicture pictureKind;

  /// A frame round the cover this far in (fraction of the width; 0:
  /// none), double with corner marks if [doubleFrame].
  final double frame;
  final bool doubleFrame;

  /// Rules across the cover at these heights, each (y, half its width).
  final List<(double, double)> rules;

  /// A panel behind the title and picture (a framed panel), or a pasted
  /// paper label when [pasted].
  final CoverBox? panel;
  final bool pasted;

  /// A band of the accent colour across the cover (a masthead, a title
  /// band at the foot).
  final CoverBox? band;

  /// A second colour field (a split cover's other half; spine side when
  /// it is a stripe).
  final CoverBox? field;

  /// Vertical bands up the cover on its spine side (how many).
  final int stripes;

  /// The whole cover is a repeating pattern.
  final bool pattern;

  /// A small box in a corner (a comic's issue number).
  final CoverBox? badge;

  /// The title sits in a small framed box of the cover's own colour
  /// (over a pattern).
  final bool cartouche;

  /// Whether an empty picture slot (no emblem chosen) still shows an
  /// ornament of the studio's choosing; if not it is left empty.
  final bool placeholder;

  /// The title is set in capitals, letterspaced where there is room.
  final bool caps;

  /// How [rules] are drawn: 'plain', 'double', 'thick_thin', 'dotted',
  /// 'swell' (a hairline with a lozenge in its middle).
  final String ruleStyle;

  /// The corner piece inside the frame's corners ('deco', 'leaf', 'fan',
  /// 'dot'; null: none).
  final String? corner;
}

const coverLayouts = <CoverLayout>[
  CoverLayout(
    'title_top_frame',
    'Title on top',
    'The title high up in a thin frame, an empty field below',
    title: CoverBox(0.14, 0.11, 0.72, 0.25),
    author: CoverBox(0.14, 0.44, 0.72, 0.09),
    picture: CoverBox(0.28, 0.6, 0.44, 0.27),
    pictureKind: CoverPicture.fleuron,
    frame: 0.07,
    doubleFrame: true,
    rules: [(0.39, 0.2)],
    caps: true,
    ruleStyle: 'swell',
  ),
  CoverLayout(
    'title_center_plain',
    'Plain, title centred',
    'Title and author in the middle of a plain cover',
    title: CoverBox(0.1, 0.31, 0.8, 0.22),
    author: CoverBox(0.14, 0.62, 0.72, 0.09),
    rules: [(0.25, 0.3), (0.57, 0.3)],
    caps: true,
    ruleStyle: 'thick_thin',
    corner: 'fan',
  ),
  CoverLayout(
    'label_pasted',
    'Pasted label',
    'A paper label with the title on a plain cover',
    title: CoverBox(0.2, 0.15, 0.6, 0.18),
    author: CoverBox(0.22, 0.34, 0.56, 0.06),
    panel: CoverBox(0.16, 0.11, 0.68, 0.3),
    pasted: true,
  ),
  CoverLayout(
    'full_illustration',
    'Full picture',
    'A picture over the whole cover, the title in it',
    title: CoverBox(0.07, 0.05, 0.86, 0.22),
    titleLines: 2,
    author: CoverBox(0.1, 0.87, 0.8, 0.1),
    picture: CoverBox(0, 0, 1, 1),
    pictureKind: CoverPicture.scene,
  ),
  CoverLayout(
    'emblem_center',
    'Emblem',
    'An emblem in the middle, the title above it',
    title: CoverBox(0.1, 0.13, 0.8, 0.2),
    author: CoverBox(0.2, 0.79, 0.6, 0.08),
    picture: CoverBox(0.25, 0.39, 0.5, 0.34),
    caps: true,
    corner: 'leaf',
  ),
  CoverLayout(
    'border_panel',
    'Border and panel',
    'A decorated border round a framed panel',
    title: CoverBox(0.25, 0.17, 0.5, 0.22),
    author: CoverBox(0.25, 0.74, 0.5, 0.09),
    picture: CoverBox(0.28, 0.43, 0.44, 0.27),
    frame: 0.04,
    panel: CoverBox(0.2, 0.125, 0.6, 0.75),
    corner: 'deco',
  ),
  CoverLayout(
    'spine_bands',
    'Spine bands',
    'Bands up the spine side, the title beside them',
    title: CoverBox(0.3, 0.12, 0.62, 0.3),
    author: CoverBox(0.3, 0.45, 0.64, 0.1),
    stripes: 3,
  ),
  CoverLayout(
    'masthead_top',
    'Masthead',
    'A big title across the top, a picture below (pulps, comics)',
    title: CoverBox(0.05, 0.025, 0.9, 0.17),
    titleLines: 2,
    author: CoverBox(0.06, 0.875, 0.88, 0.1),
    picture: CoverBox(0.05, 0.23, 0.9, 0.63),
    pictureKind: CoverPicture.scene,
    band: CoverBox(0, 0, 1, 0.215),
    badge: CoverBox(0.74, 0.235, 0.21, 0.12),
  ),
  CoverLayout(
    'title_bottom_band',
    'Title band at the foot',
    'A picture above, the title in a band at the bottom',
    title: CoverBox(0.07, 0.73, 0.86, 0.16),
    titleLines: 2,
    author: CoverBox(0.1, 0.885, 0.8, 0.1),
    picture: CoverBox(0, 0, 1, 0.7),
    pictureKind: CoverPicture.scene,
    band: CoverBox(0, 0.7, 1, 0.3),
  ),
  CoverLayout(
    'split_colour',
    'Split colour',
    'Two colour fields, the title across the join',
    title: CoverBox(0.08, 0.4, 0.84, 0.2),
    author: CoverBox(0.14, 0.81, 0.72, 0.1),
    field: CoverBox(0, 0.5, 1, 0.5),
  ),
  CoverLayout(
    'all_over_pattern',
    'All-over pattern',
    'A repeating pattern, the title small in a box',
    title: CoverBox(0.14, 0.36, 0.72, 0.26),
    titleLines: 2,
    pattern: true,
    cartouche: true,
  ),
];

/// The first covers' layouts, drawn by the studio too (listed in the
/// book's options before [coverLayouts]): the title on a band, or big
/// lettering; the emblem below either.
const classicLayouts = <CoverLayout>[
  CoverLayout(
    'band',
    'Title band',
    'The title on a band',
    title: CoverBox(0.13, 0.17, 0.74, 0.22),
    band: CoverBox(0.1, 0.15, 0.8, 0.26),
    picture: CoverBox(0.27, 0.52, 0.46, 0.32),
    placeholder: false,
  ),
  CoverLayout(
    'plain',
    'Big title',
    'Lettering straight on the cover',
    title: CoverBox(0.08, 0.14, 0.84, 0.32),
    picture: CoverBox(0.27, 0.52, 0.46, 0.32),
    placeholder: false,
  ),
];

/// The layout [id] (null: not one the studio lays out: the comics'
/// panels).
CoverLayout? coverLayoutOf(String id) {
  for (final l in [...classicLayouts, ...coverLayouts]) {
    if (l.id == id) return l;
  }
  return null;
}
