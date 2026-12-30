/// The picked car turning on the picker's page: the very car that will
/// drive, from the file the drive loads anyway (so it is loaded once: the
/// drive takes it over).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:material_ui/material_ui.dart';

import '../exports/asset_catalog.dart';
import '../scene/car_view.dart';
import '../sim/driving_sim.dart';
import '../sim/ground.dart';
import '../ui/ui_kit.dart';

/// Holds the one car on show.
class CarOnShow extends ChangeNotifier {
  CarOnShow(this._load);
  final Future<CarView> Function(AssetEntry car) _load;

  AssetEntry? _entry;
  Future<CarView>? _coming;
  Timer? _soon;
  bool _gone = false;

  /// The car, once it is loaded.
  CarView? view;

  /// Shows [car] (a moment later: running through the list loads only
  /// the one stopped at).
  void show(AssetEntry car) {
    if (_entry?.id == car.id) return;
    _drop();
    _entry = car;
    _soon = Timer(const Duration(milliseconds: 180), () => _fetch(car));
  }

  void _fetch(AssetEntry car) {
    final coming = _coming = _load(car);
    coming.then(
      (v) {
        // (Another one is wanted by now, or the page is gone; one the
        // drive took is the drive's.)
        if (_taken.remove(coming)) return;
        if (_gone || !identical(_coming, coming)) return v.dispose();
        view = v;
        notifyListeners();
      },
      onError: (Object _) {
        _taken.remove(coming);
        if (identical(_coming, coming)) _coming = null;
      },
    );
  }

  final _taken = <Future<CarView>>{};

  /// Gives [car] away to a drive: the one on show when it is that one,
  /// else a new one. Nothing is on show after.
  Future<CarView> take(AssetEntry car) {
    final mine = _entry?.id == car.id;
    final ready = view, coming = _coming;
    if (mine && ready != null) {
      view = null;
      clear();
      return Future.value(ready);
    }
    if (mine && coming != null) {
      _taken.add(coming);
      _coming = null;
      clear();
      return coming;
    }
    clear();
    return _load(car);
  }

  void _drop() {
    _soon?.cancel();
    _coming = null;
    _entry = null;
    view?.dispose();
    view = null;
  }

  /// Nothing on show.
  void clear() {
    _drop();
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    _drop();
    super.dispose();
  }
}

/// Goes round by itself; the menu's keys do not move it.
class _Turntable extends OrbitRig {
  _Turntable() : super(yaw: 0.75, pitch: -0.17, autoSpin: 0.45) {
    camera.fov = 36;
  }

  @override
  void drag(double dx, double dy) {}
  @override
  void zoom(double factor) {}
  @override
  void move(double forward, double strafe, double dt) {}
}

/// [car] on its wheels, the camera going round it.
class CarStage extends StatefulWidget {
  const CarStage({super.key, required this.car, required this.kit});
  final CarView car;
  final UiKit kit;

  @override
  State<CarStage> createState() => _CarStageState();
}

class _CarStageState extends State<CarStage> {
  late final Scene _scene;
  final _rig = _Turntable();
  static final _look = RenderOptions.clean.copyWith(drawDistance: 60);

  @override
  void initState() {
    super.initState();
    // Down on its springs, as it stands.
    final ground = FlatGround();
    final sim = DrivingSim(ground);
    final body = sim.addCar(widget.car.spec)..placeOn(ground, 0, 0, 0);
    for (var i = 0; i < 120; i++) {
      sim.step();
    }
    widget.car.pose(body, 1, ground);
    _rig.target = Vector3(
      body.origin.x,
      widget.car.spec.height * 0.5,
      body.origin.z,
    );
    final kit = widget.kit;
    _scene = Scene(
      sky: kit.panel,
      skyHorizon: Color.lerp(
        Color(kit.panel),
        Color(kit.rim),
        0.38,
      )!.toARGB32(),
      ambient: 0xFF8088A0,
      sunColor: 0xFFFFFFFF,
      fogNear: 50,
      fogFar: 60,
    );
    _scene.root
      ..add(widget.car.shadow)
      ..add(widget.car.root);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Near enough to fill the page, whichever way the car is turned.
      final spec = widget.car.spec;
      final up = math.tan(_rig.camera.fov * math.pi / 360);
      final across = up * box.maxWidth / math.max(1, box.maxHeight);
      final round = math.sqrt(
        spec.length * spec.length + spec.width * spec.width,
      );
      _rig.distance =
          math.max(
            round / 2 / math.min(across, 10) * 0.94,
            spec.height * 0.58 / up,
          ) +
          spec.width / 2;
      return ExcludeFocus(
        child: IgnorePointer(
          child: Viewport3D(
            scene: _scene,
            rig: _rig,
            options: _look,
            joystick: false,
          ),
        ),
      );
    },
  );
}
