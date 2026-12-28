import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:material_ui/material_ui.dart';

import '../graphics_safety.dart';

/// Builds a car's model (meshes and its painted pages) from its design's
/// JSON: the slow part, run in the background.
CarModel buildCarJob(Map<String, Object?> design) =>
    buildCarModel(CarDesign.fromJson(design));

/// A car's .glb file, built and written off the UI thread: the design
/// (as JSON, so it can be sent) and the look's index (the pages' filter),
/// every damage stage in it.
Uint8List carGlbJob((Map<String, Object?>, int) job) =>
    carGlbDamageJob((job.$1, job.$2, true));

/// [carGlbJob] with or without every damage stage in the file (the third
/// value; [carDamageSetting]).
Uint8List carGlbDamageJob((Map<String, Object?>, int, bool) job) =>
    exportCarGlb(
      buildCarModel(CarDesign.fromJson(job.$1)),
      look: FacetLook.values[job.$2],
      damage: job.$3,
    );

/// [carGlbDamageJob], and with the car's feelings and moves in it as clips
/// (the fourth value; [carActsSetting]).
Uint8List carGlbActsJob((Map<String, Object?>, int, bool, bool) job) {
  final m = buildCarModel(CarDesign.fromJson(job.$1));
  final glb = exportCarGlb(m, look: FacetLook.values[job.$2], damage: job.$3);
  return job.$4 ? withCarActs(glb, m) : glb;
}

/// Whether a car saved as a .glb has its feelings and moves in it
/// (EXPORTS.md, Cars: Feelings and moves): the Save menu's "Feelings in
/// .glb".
const carActsSetting = BoolSetting(
  key: 'carGlbActs',
  title: 'Feelings and moves in car exports',
  subtitle:
      'Every feeling and status effect a car can act out, as clips in its '
      '.glb; off: a car that only drives (a smaller file)',
  section: 'Exports',
  defaultValue: true,
);

/// Whether a car's .glb carries every damage stage of every part, to be
/// switched in a game (EXPORTS.md, Cars: Damage), or only the stages the
/// car is set to: the Save menu's "Damage in .glb".
const carDamageSetting = BoolSetting(
  key: 'carGlbDamage',
  title: 'Damage stages in car exports',
  subtitle:
      'Every part\'s four damage stages in the car\'s .glb, for a game '
      'that damages it part by part; off: only the stages the car is set '
      'to (a smaller file)',
  section: 'Exports',
  defaultValue: true,
);

/// A view of the car: a camera shot (car_kit's `CarModel.shots`: 'full',
/// 'front', 'side', 'back', 'wheel', 'cabin', 'engine', 'under', 'load')
/// and, after an '@', how the car stands for it: 'doors' (both doors
/// open), 'bay' (the bonnet or the engine cover open), 'back' (the back
/// door or the tailgate open, and the doors) or 'lit' (its lights on).
/// 'cabin@doors', 'engine@bay', 'front@lit'.
String carShotOf(String view) => view.split('@').first;

/// The lights a car shows on the Lights page and at night: low beam, the
/// fogs, the dials and the glow.
const carShowLights = CarLights(
  beam: Beam.low,
  fogs: true,
  roof: true,
  dials: true,
  glow: true,
);

/// How a patrol car's beacons show in the preview: the game data's
/// beacon modes ('off', 'steady', 'flash').
enum BeaconShow {
  off('Off'),
  steady('Steady'),
  flash('Flashing');

  const BeaconShow(this.label);
  final String label;
}

/// How the preview shows a car's taxi and patrol lamps: the sign lit,
/// the meter on, the beacons off, steady or flashing in a [pattern]. In
/// a game these are the game's to set (EXPORTS.md, Cars: Taxi and
/// patrol parts); the car's file carries every lamp's lit look and
/// every pattern, whatever is shown here.
class CarServiceShow {
  const CarServiceShow({
    this.sign = false,
    this.meter = false,
    this.beacons = BeaconShow.off,
    this.pattern,
  });
  final bool sign, meter;
  final BeaconShow beacons;

  /// The flash pattern's id (null: the one the car's beacons start
  /// with, `RoofSign.pattern`).
  final String? pattern;

  bool get flashing => beacons == BeaconShow.flash;

  /// The pattern [d]'s beacons flash in.
  BeaconPattern patternFor(CarDesign d) =>
      BeaconPattern.byId(pattern) ?? RoofSign.of(d).pattern;

  /// [lights] with these lamps as they are [ms] after the flashing
  /// began, on [d].
  CarLights apply(CarLights lights, CarDesign d, int ms) {
    final l = lights.copyWith(sign: sign, meter: meter);
    return switch (beacons) {
      BeaconShow.off => l.copyWith(beacon: false),
      BeaconShow.steady => l.copyWith(
        beacon: true,
        beaconLeft: true,
        beaconRight: true,
      ),
      BeaconShow.flash => patternFor(d).lights(l, ms),
    };
  }

  CarServiceShow copyWith({
    bool? sign,
    bool? meter,
    BeaconShow? beacons,
    String? pattern,
  }) => CarServiceShow(
    sign: sign ?? this.sign,
    meter: meter ?? this.meter,
    beacons: beacons ?? this.beacons,
    pattern: pattern ?? this.pattern,
  );

  @override
  bool operator ==(Object other) =>
      other is CarServiceShow &&
      other.sign == sign &&
      other.meter == meter &&
      other.beacons == beacons &&
      other.pattern == pattern;

  @override
  int get hashCode => Object.hash(sign, meter, beacons, pattern);
}

/// What is open for [view] on [m], each part 0 (shut) to 1 (open).
Map<String, double> carOpenFor(String view, CarModel m) {
  final mode = view.contains('@') ? view.split('@').last : '';
  return switch (mode) {
    'doors' => const {
      'door.right': 1,
      'door.left': 1,
      'door.front.right': 1,
      'door.front.left': 1,
      'door.rear.right': 1,
      'door.rear.left': 1,
    },
    'bay' => {m.bayAccess: 1},
    // (The lights on: pop-up lids up over their lamps.)
    'lit' => const {lampLidsId: 1},
    'back' => const {
      'hatch': 1,
      'door.right': 1,
      'door.left': 1,
      'door.front.right': 1,
      'door.front.left': 1,
      'door.rear.right': 1,
      'door.rear.left': 1,
    },
    _ => const {},
  };
}

/// Whether [view] shows the lights on.
bool carLitFor(String view) => view.endsWith('@lit');

/// Builds car models in the background ([inline] in tests: on this
/// thread), keeping the last few: an option's thumbnail and its preview
/// on the big model share one build. (A car's model is the same in every
/// look: only the render differs.)
class CarFactory {
  CarFactory({this.inline = false, this.keep = 24});
  final bool inline;
  final int keep;
  final _recent = <String, Future<CarModel>>{};

  static String keyOf(CarDesign d) => jsonEncode(d.toJson()..remove('name'));

  Future<CarModel> build(CarDesign d) {
    final key = keyOf(d);
    final have = _recent.remove(key);
    if (have != null) return _recent[key] = have;
    final job = d.toJson();
    final f = inline
        ? Future.sync(() => buildCarJob(job))
        : runInBackground(buildCarJob, job);
    _recent[key] = f;
    f.catchError((Object _) {
      _recent.remove(key);
      return Future<CarModel>.error('');
    }).ignore();
    while (_recent.length > keep) {
      _recent.remove(_recent.keys.first);
    }
    return f;
  }
}

/// Pictures of options on the car being made, rendered from models built
/// in the background and kept (the newest [keep]) by what they show.
class CarThumbs {
  CarThumbs(this.factory, {this._enabled = true, this.keep = 300});
  final CarFactory factory;

  /// False: nothing is rendered (widget tests, or CREATOR_THUMBS=0).
  bool get enabled => _enabled && GraphicsSafety.thumbsEnabled;
  final bool _enabled;
  final int keep;

  /// Side of a picture in pixels.
  static const size = 176;

  final _done = <String, ui.Image>{};
  final _waiting = <String, _Job>{};
  final _order = <String>[];
  int _running = 0;
  // (One at a time, like the character's: fewer uploads in flight.)
  static const _parallel = 1;
  final _renderer = GpuRenderer();

  static String keyOf(CarDesign d, String view, FacetLook look) =>
      '$view|${look.name}|${CarFactory.keyOf(d)}';

  ui.Image? peek(String key) {
    final i = _done.remove(key);
    if (i != null) _done[key] = i;
    return i;
  }

  /// The picture of [d] from [view], when it is ready.
  Future<ui.Image>? request(CarDesign d, String view, FacetLook look) {
    if (!enabled) return null;
    final key = keyOf(d, view, look);
    final have = peek(key);
    if (have != null) return Future.value(have);
    final w = _waiting[key];
    if (w != null) return w.done.future;
    final job = _Job(d, view, look);
    _waiting[key] = job;
    _order.add(key);
    _pump();
    return job.done.future;
  }

  /// Drops a request nobody waits for any more (not started yet).
  void cancel(String key) {
    final w = _waiting[key];
    if (w == null || w.started) return;
    _waiting.remove(key);
    _order.remove(key);
    w.done.future.ignore();
    w.done.completeError(StateError('cancelled'));
  }

  void _pump() {
    while (_running < _parallel && _order.isNotEmpty) {
      final key = _order.removeAt(0);
      final job = _waiting[key];
      if (job == null || job.started) continue;
      job.started = true;
      _running++;
      _render(job)
          .then(
            (img) {
              _done[key] = img;
              while (_done.length > keep) {
                // (Not disposed: a picture may still be on screen.)
                _done.remove(_done.keys.first);
              }
              job.done.complete(img);
            },
            onError: (Object e) {
              job.done.future.ignore();
              job.done.completeError(e);
            },
          )
          .whenComplete(() {
            _waiting.remove(key);
            _running--;
            _pump();
          });
    }
  }

  Future<ui.Image> _render(_Job j) async {
    final model = await factory.build(j.design);
    await GraphicsSafety.beforeThumb();
    return GraphicsSafety.gpuWork(() => _draw(j, model));
  }

  Future<ui.Image> _draw(_Job j, CarModel model) async {
    final car = await instantiateCar(model);
    try {
      car.pose = CarPose(
        carOpenFor(j.view, model),
        carLitFor(j.view) ? carShowLights : CarLights.off,
      );
      final scene = Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)
        ..root.add(car.root);
      final shot = model.shots[carShotOf(j.view)] ?? model.shots['full']!;
      final img = await _renderer.renderImage(
        scene,
        shot.camera(),
        j.look.render.copyWith(
          fog: false,
          lowRes: GraphicsSafety.thumbLowRes(j.look, 120),
        ),
        width: size,
        height: size,
      );
      _renderer.clearCache();
      return img;
    } finally {
      car.dispose();
    }
  }
}

class _Job {
  _Job(this.design, this.view, this.look);
  final CarDesign design;
  final String view;
  final FacetLook look;
  final done = Completer<ui.Image>();
  bool started = false;
}

/// A picture of [design] from [view]; the last picture stays up while a
/// new one is made.
class CarThumb extends StatefulWidget {
  const CarThumb({
    super.key,
    required this.thumbs,
    required this.design,
    required this.view,
    required this.look,
  });
  final CarThumbs thumbs;
  final CarDesign design;
  final String view;
  final FacetLook look;

  @override
  State<CarThumb> createState() => _CarThumbState();
}

class _CarThumbState extends State<CarThumb> {
  ui.Image? _image;
  String? _key;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(CarThumb old) {
    super.didUpdateWidget(old);
    if (old.thumbs != widget.thumbs && _key != null) {
      old.thumbs.cancel(_key!);
      _key = null;
    }
    _ask();
  }

  void _ask() {
    final cache = widget.thumbs;
    final key = CarThumbs.keyOf(widget.design, widget.view, widget.look);
    if (key == _key) return;
    if (_key != null) cache.cancel(_key!);
    _key = key;
    final have = cache.peek(key);
    if (have != null) {
      _image = have;
      return;
    }
    cache.request(widget.design, widget.view, widget.look)?.then((img) {
      if (mounted && _key == key) setState(() => _image = img);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    if (_key != null) widget.thumbs.cancel(_key!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    if (img == null) {
      return Center(
        child: Icon(
          Icons.directions_car_filled,
          size: 26,
          color: Colors.white.withValues(alpha: 0.12),
        ),
      );
    }
    return RawImage(image: img, fit: BoxFit.contain);
  }
}
