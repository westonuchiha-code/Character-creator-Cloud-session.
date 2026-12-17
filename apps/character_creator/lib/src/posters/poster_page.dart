// The Poster maker (Start menu, "Poster maker"): pick a layout, who is on
// it and in which pose, the car, the backdrop or a Locker picture, a
// colour theme, a film or signal look and the words; the poster is
// previewed as it changes and saved to the Asset Locker's Pictures.
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show releaseImage;
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKind;
import 'package:room_kit/room_kit.dart' show foodLookNames, foodObjects;

import '../backdrops/backdrop.dart';
import '../moves_picker.dart' show portraitPoses;
import '../portraits.dart' show pngOf;
import '../text_entry.dart';
import '../theme.dart';
import 'poster_design.dart';
import 'poster_layouts.dart';
import 'poster_presets.dart';
import 'poster_render.dart';
import 'poster_shoot.dart';
import 'poster_spell.dart';

/// A character a poster can show: its ref, its name, its design.
typedef PosterWho = (String ref, String label, CharacterDesign design);

/// The characters on offer: the one being made, the origins, the saved.
List<PosterWho> posterCharacters(
  CharacterDesign current,
  List<CharacterDesign> saved,
) => [
  ('current', 'This character (${current.name})', current),
  for (final d in [...facetBaseDesigns, ...castDesigns]) (d.name, d.name, d),
  for (final (i, d) in saved.indexed) ('saved:$i', d.name, d),
];

/// The products an ad can show: every built-in vape wand in each of its
/// colourways, then the saved vape wands.
List<(String, WeaponDesign)> posterProductChoices(List<WeaponDesign> saved) => [
  for (final t in weaponTypes)
    if (t.kind == WeaponKind.vape)
      for (final c in t.colourways)
        (WeaponDesign(t.id, c.id).label, WeaponDesign(t.id, c.id)),
  for (final d in saved)
    if (d.weaponTypeOf?.kind == WeaponKind.vape) (d.label, d),
];

/// The dishes a food ad can show: every Room Creator food model in each
/// of its looks (its name, the dish).
List<(String, PosterDish)> posterDishChoices() => [
  for (final t in foodObjects)
    if (foodLookNames[t.id]!.isEmpty)
      (t.label, PosterDish(t.id))
    else
      for (final (i, look) in foodLookNames[t.id]!.indexed)
        ('${t.label}: $look', PosterDish(t.id, look: i)),
];

/// The cars on offer: one per body, then the saved ones.
List<(String, String, CarDesign)> posterCarChoices(List<CarDesign> saved) => [
  for (final d in CarKit.presets) (d.body, d.name, d),
  for (final (i, d) in saved.indexed) ('saved:$i', d.name, d),
];

/// The poses a layout starts its cast in.
PosterDesign withLayout(PosterDesign d, PosterLayout l) {
  final plan = painterFor(l).plan;
  // (Shots past the layout's own cast repeat its first: not slots.)
  final shots = [...plan.cast.take(l.cast), ?plan.rider];
  final refs = [for (final c in d.cast) c.ref];
  // (A layout whose cast may be nobody starts with nobody.)
  final fill = l.optionalCast
      ? const [PosterCast.nobody]
      : const ['Juno', 'Kei', 'Bo'];
  final n = shots.length;
  return d.copyWith(
    layout: l,
    cast: [
      for (var i = 0; i < n; i++)
        PosterCast(
          i < refs.length ? refs[i] : fill[i % fill.length],
          shots[i].pose,
        ),
    ],
  );
}

/// Saves [png] (the poster) to [locker]'s Pictures, its design in the
/// details.
Future<AssetInfo> savePoster(
  AssetLocker locker,
  PosterDesign d,
  Uint8List png, {
  Uint8List? thumb,
}) => locker.save(
  type: AssetType.picture,
  name: d.title.trim().isEmpty ? 'Poster' : d.title.trim(),
  bytes: png,
  extension: 'png',
  tags: ['poster', 'character creator', d.layout.name],
  thumbnail: thumb,
  extra: {'kind': PosterDesign.kind, 'poster': d.toJson()},
);

/// Opens the Poster maker.
Future<void> openPosters(
  BuildContext context, {
  required CharacterDesign current,
  List<CharacterDesign> savedCharacters = const [],
  List<CarDesign> savedCars = const [],
  List<WeaponDesign> savedWeapons = const [],
  FacetLook look = FacetLook.ps1,
  PadKind? pad,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (context) => Theme(
      data: Cc.theme(),
      child: PosterPage(
        current: current,
        savedCharacters: savedCharacters,
        savedCars: savedCars,
        savedWeapons: savedWeapons,
        look: look,
        pad: pad,
      ),
    ),
  ),
);

class PosterPage extends StatefulWidget {
  const PosterPage({
    super.key,
    required this.current,
    this.savedCharacters = const [],
    this.savedCars = const [],
    this.savedWeapons = const [],
    this.look = FacetLook.ps1,
    this.pad,
    this.preview = true,
  });

  final CharacterDesign current;
  final List<CharacterDesign> savedCharacters;
  final List<CarDesign> savedCars;
  final List<WeaponDesign> savedWeapons;
  final FacetLook look;
  final PadKind? pad;

  /// False: no poster is rendered (widget tests).
  final bool preview;

  @override
  State<PosterPage> createState() => PosterPageState();
}

/// The poster last worked on (kept while the app runs).
PosterDesign _last = withLayout(
  const PosterDesign(cast: [PosterCast('current', 'walk')]),
  PosterLayout.bikeTitle,
);

class PosterPageState extends State<PosterPage> {
  PosterDesign design = _last;
  ui.Image? _shown;
  ui.Image? _picture;
  bool _busy = false, _dirty = false, _saving = false;

  /// The ready-made ad last picked (-1: none).
  int _preset = -1;
  final _models = PosterModels();

  late final List<PosterWho> _who = posterCharacters(
    widget.current,
    widget.savedCharacters,
  );
  late final _cars = posterCarChoices(widget.savedCars);
  late final _products = posterProductChoices(widget.savedWeapons);
  final _dishes = posterDishChoices();

  /// [d]'s menu name ('None': no dish).
  String _dishLabel(PosterDish? d) {
    if (d == null) return 'None';
    for (final p in _dishes) {
      if (p.$2.object == d.object && p.$2.look == d.look) return p.$1;
    }
    return d.object;
  }

  /// Dish [i] stepped by [step] through the choices (the second may be
  /// 'None': no drink or side).
  void _stepDish(int i, int step) {
    final d = design;
    final list = [...d.shownDishes];
    final now = i < list.length ? list[i] : null;
    final options = <PosterDish?>[
      if (i > 0) null,
      for (final p in _dishes) p.$2,
    ];
    var at = now == null
        ? 0
        : options.indexWhere(
            (o) => o != null && o.object == now.object && o.look == now.look,
          );
    if (at < 0) at = i > 0 ? 1 : 0;
    final next = options[(at + step + options.length) % options.length];
    if (next == null) {
      set(d.copyWith(dishes: list.take(i).toList()));
    } else if (i < list.length) {
      list[i] = next;
      set(d.copyWith(dishes: list));
    } else {
      set(d.copyWith(dishes: [...list, next]));
    }
  }

  /// [d]'s menu name ('None': no product).
  String _productLabel(WeaponDesign? d) {
    if (d == null) return 'None';
    final key = jsonEncode(d.toJson());
    for (final p in _products) {
      if (jsonEncode(p.$2.toJson()) == key) return p.$1;
    }
    return d.label;
  }

  /// Product [i] stepped by [step] through the choices (from the second
  /// on, 'None' too: it and those after it are left off).
  void _stepProduct(int i, int step) {
    final d = design;
    final list = [...d.shownProducts];
    final now = i < list.length ? list[i] : null;
    final options = <WeaponDesign?>[
      if (i > 0) null,
      for (final p in _products) p.$2,
    ];
    var at = now == null
        ? 0
        : options.indexWhere(
            (o) =>
                o != null && jsonEncode(o.toJson()) == jsonEncode(now.toJson()),
          );
    if (at < 0) at = i > 0 ? 1 : 0;
    final next = options[(at + step + options.length) % options.length];
    if (next == null) {
      set(d.copyWith(products: list.take(i).toList()));
    } else if (i < list.length) {
      list[i] = next;
      set(d.copyWith(products: list));
    } else {
      set(d.copyWith(products: [...list, next]));
    }
  }

  PosterSources get _sources => PosterSources(
    character: (ref) =>
        _who.firstWhere((w) => w.$1 == ref, orElse: () => _who.first).$3,
    car: (ref) =>
        _cars.firstWhere((c) => c.$1 == ref, orElse: () => _cars.first).$3,
    otherCars: [for (final c in CarKit.presets) c],
    picture: _picture,
  );

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    // (Shown on screen: let go late.)
    if (_shown != null) releaseImage(_shown!);
    _picture?.dispose();
    super.dispose();
  }

  void set(PosterDesign d) {
    setState(() => design = _last = d);
    _refresh();
  }

  Future<void> _refresh() async {
    if (!widget.preview) return;
    if (_busy) {
      _dirty = true;
      return;
    }
    _busy = true;
    try {
      do {
        _dirty = false;
        final img = await renderPoster(
          design,
          _sources,
          _models,
          look: widget.look,
          width: 480,
        );
        if (!mounted) {
          img.dispose();
          return;
        }
        final old = _shown;
        setState(() => _shown = img);
        if (old != null) releaseImage(old);
      } while (_dirty && mounted);
    } catch (e, st) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
    } finally {
      _busy = false;
    }
  }

  void _snack(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> save() async {
    if (_saving) return;
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _snack('Posters are saved to the Asset Locker');
      return;
    }
    setState(() => _saving = true);
    try {
      final img = await renderPoster(
        design,
        _sources,
        _models,
        look: widget.look,
      );
      final png = await pngOf(img);
      img.dispose();
      final small = await renderPoster(
        design,
        _sources,
        _models,
        look: widget.look,
        width: 256,
      );
      final thumb = await pngOf(small);
      small.dispose();
      await savePoster(locker, design, png, thumb: thumb);
      _snack('Saved the poster (Asset Locker: Pictures)');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _type(
    String title,
    String now,
    void Function(String) put, {
    int max = 40,
  }) async {
    final s = await askText(
      context,
      title: title,
      initial: now,
      maxLength: max,
      pad: widget.pad,
    );
    if (s != null) put(s.trim());
  }

  Future<void> _pickPicture() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return;
    if (!mounted) return;
    final info = await pickFromLocker(
      context,
      locker,
      types: const [AssetType.picture],
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) return;
    final img = await decodePicture(bytes);
    _picture?.dispose();
    _picture = img;
    set(design.copyWith(picture: info.id));
  }

  // ------------------------------------------------------------ rows

  Widget _step(String label, String value, void Function(int) step) => _Row(
    label: label,
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => step(-1),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          tooltip: 'Next',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => step(1),
        ),
      ],
    ),
  );

  Widget _text(String label, String value, String hint, VoidCallback edit) =>
      _Row(
        label: label,
        child: TextButton(
          onPressed: edit,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              value.isEmpty ? hint : value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: value.isEmpty
                  ? TextStyle(color: Cc.text.withValues(alpha: 0.45))
                  : null,
            ),
          ),
        ),
      );

  T _cycle<T>(List<T> list, T now, int step) {
    final i = list.indexOf(now);
    final n = list.length;
    return list[((i < 0 ? 0 : i) + step + n) % n];
  }

  /// The poses a layout's cast can take: with a wand in hand (an ad),
  /// the vape poses first.
  List<(String, String)> _poses(PosterLayout l) => [
    if (l.products > 0) ...posterVapePoses,
    for (final p in portraitPoses) (p.id, p.label),
  ];

  List<Widget> _controls() {
    final d = design;
    final l = d.layout;
    final plan = painterFor(l).plan;
    final slots =
        math.min(plan.cast.length, l.cast) + (plan.rider == null ? 0 : 1);
    final looks = ['', for (final e in posterLooks()) e.id];
    final backdrops = ['', for (final b in Backdrop.values) b.name];
    final presets = posterPresets;
    return [
      _step('Ready-made', _preset < 0 ? 'Pick one' : presets[_preset].$1, (s) {
        _preset = (_preset + s + presets.length) % presets.length;
        if (_preset < 0) _preset = 0;
        set(presets[_preset].$2);
      }),
      _step('Layout', l.label, (s) {
        set(withLayout(d, _cycle(PosterLayout.values, l, s)));
      }),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
        child: Text(
          l.about,
          style: TextStyle(fontSize: 12, color: Cc.text.withValues(alpha: 0.7)),
        ),
      ),
      _step('Colours', posterTheme(d.theme).label, (s) {
        set(
          d.copyWith(
            theme: _cycle([for (final t in posterThemes) t.id], d.theme, s),
          ),
        );
      }),
      _text('Title', d.title, 'Type a title', () {
        _type('Title', d.title, (v) => set(d.copyWith(title: v)), max: 24);
      }),
      _text(
        'Kana',
        d.kana,
        d.shownKana.isEmpty
            ? 'Spelt from the title'
            : '${d.shownKana} (from the title)',
        () => _type('Kana', d.kana, (v) => set(d.copyWith(kana: v)), max: 16),
      ),
      _text('Year / issue', d.year, 'None', () {
        _type('Year / issue', d.year, (v) => set(d.copyWith(year: v)), max: 12);
      }),
      _text('Tagline', d.tagline, 'None', () {
        _type('Tagline', d.tagline, (v) => set(d.copyWith(tagline: v)));
      }),
      for (var i = 0; i < posterLineCount; i++)
        if (i == 0 || (i <= d.lines.length && d.lines[i - 1].trim().isNotEmpty))
          _text(
            'Line ${i + 1}',
            i < d.lines.length ? d.lines[i] : '',
            'None',
            () => _type('Line ${i + 1}', i < d.lines.length ? d.lines[i] : '', (
              v,
            ) {
              final lines = [...d.lines];
              while (lines.length <= i) {
                lines.add('');
              }
              lines[i] = v;
              while (lines.isNotEmpty && lines.last.isEmpty) {
                lines.removeLast();
              }
              set(d.copyWith(lines: lines));
            }),
          ),
      if (l.products > 0 || l.dishes > 0)
        _step(
          'Lettering',
          posterLetterings
              .firstWhere(
                (f) => f.$1 == d.lettering,
                orElse: () => posterLetterings.first,
              )
              .$2,
          (s) => set(
            d.copyWith(
              lettering: _cycle(
                [for (final f in posterLetterings) f.$1],
                d.lettering,
                s,
              ),
            ),
          ),
        ),
      for (var i = 0; i < l.dishes; i++)
        if (i <= d.shownDishes.length)
          _step(
            i == 0 ? 'Dish' : 'Drink or side',
            _dishLabel(i < d.shownDishes.length ? d.shownDishes[i] : null),
            (s) => _stepDish(i, s),
          ),
      if (l.products > 0) ...[
        _step(
          'Spell',
          posterSpell(d.spell)?.label ?? 'None',
          (s) => set(
            d.copyWith(
              spell: _cycle(
                ['', for (final p in posterSpells) p.id],
                d.spell,
                s,
              ),
            ),
          ),
        ),
        for (var i = 0; i < l.products; i++)
          if (i <= d.shownProducts.length)
            _step(
              l.products == 1 ? 'Product' : 'Product ${i + 1}',
              _productLabel(
                i < d.shownProducts.length ? d.shownProducts[i] : null,
              ),
              (s) => _stepProduct(i, s),
            ),
      ],
      for (var i = 0; i < slots && i < d.cast.length; i++) ...[
        _step(
          slots == 1 ? 'Who' : 'Who ${i + 1}',
          d.cast[i].isNobody
              ? 'Nobody'
              : _who
                    .firstWhere(
                      (w) => w.$1 == d.cast[i].ref,
                      orElse: () => _who.first,
                    )
                    .$2,
          (s) {
            final refs = [
              if (l.optionalCast) PosterCast.nobody,
              for (final w in _who) w.$1,
            ];
            final cast = [...d.cast];
            cast[i] = PosterCast(_cycle(refs, cast[i].ref, s), cast[i].pose);
            set(d.copyWith(cast: cast));
          },
        ),
        if (!d.cast[i].isNobody)
          _step(
            'Pose',
            _poses(l)
                .firstWhere(
                  (p) => p.$1 == d.cast[i].pose,
                  orElse: () => _poses(l).first,
                )
                .$2,
            (s) {
              final ids = [for (final p in _poses(l)) p.$1];
              final cast = [...d.cast];
              cast[i] = PosterCast(cast[i].ref, _cycle(ids, cast[i].pose, s));
              set(d.copyWith(cast: cast));
            },
          ),
      ],
      if (l.car) ...[
        _step(
          'Car',
          _cars.firstWhere((c) => c.$1 == d.car, orElse: () => _cars.first).$2,
          (s) => set(
            d.copyWith(car: _cycle([for (final c in _cars) c.$1], d.car, s)),
          ),
        ),
        _Row(
          label: 'Car colour',
          child: SwitchListTile(
            dense: true,
            title: const Text('In the poster colours'),
            value: d.themeCar,
            onChanged: (v) => set(d.copyWith(themeCar: v)),
          ),
        ),
      ],
      _step(
        'Backdrop',
        d.backdrop.isEmpty
            ? "The layout's own"
            : Backdrop.named(d.backdrop).label,
        (s) => set(d.copyWith(backdrop: _cycle(backdrops, d.backdrop, s))),
      ),
      _Row(
        label: 'Picture',
        child: Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: _pickPicture,
                child: Text(
                  d.picture.isEmpty
                      ? 'Pick a Locker picture'
                      : 'Another picture',
                ),
              ),
            ),
            if (d.picture.isNotEmpty)
              IconButton(
                tooltip: 'No picture',
                icon: const Icon(Icons.close),
                onPressed: () {
                  _picture?.dispose();
                  _picture = null;
                  set(d.copyWith(picture: ''));
                },
              ),
          ],
        ),
      ),
      _step(
        'Look',
        d.look.isEmpty ? 'None' : (posterLook(d.look)?.name ?? 'None'),
        (s) => set(d.copyWith(look: _cycle(looks, d.look, s))),
      ),
      _step('Wear', 'Pattern ${d.seed}', (s) {
        set(d.copyWith(seed: (d.seed + s - 1) % 99 + 1));
      }),
      Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(
          onPressed: _saving ? null : save,
          icon: const Icon(Icons.save_outlined),
          label: Text(_saving ? 'Saving…' : 'Save poster'),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final preview = AspectRatio(
      aspectRatio: 1 / posterAspect,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Cc.ink,
          border: Border.all(color: Cc.line),
        ),
        child: _shown == null
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                fit: StackFit.expand,
                children: [
                  RawImage(image: _shown, fit: BoxFit.contain),
                  if (_busy)
                    const Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.all(6),
                        child: SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
    final list = ListView(
      padding: const EdgeInsets.symmetric(vertical: 4),
      children: _controls(),
    );
    return Scaffold(
      backgroundColor: Cc.night,
      appBar: AppBar(
        title: const Text('Poster maker'),
        toolbarHeight: MediaQuery.sizeOf(context).height < 520 ? 40 : null,
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > box.maxHeight * 0.9;
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Center(child: preview),
                ),
                Expanded(child: list),
              ],
            );
          }
          return Column(
            children: [
              SizedBox(
                height: box.maxHeight * 0.45,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Center(child: preview),
                ),
              ),
              Expanded(child: list),
            ],
          );
        },
      ),
    );
  }
}

/// A labelled row of the controls.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}
