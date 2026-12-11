import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

import '../graphics_safety.dart';

/// A vehicle model to build off the UI thread: the design (as JSON, so it
/// can be sent) and the look's index.
typedef VehicleJob = (Map<String, Object?>, int);

/// Builds a vehicle's model (meshes and its painted page): the slow part,
/// run in the background.
VehicleModel buildVehicleJob(VehicleJob job) =>
    buildVehicleModel(VehicleDesign.fromJson(job.$1), FacetLook.values[job.$2]);

/// A vehicle's .glb file, built and written off the UI thread.
Uint8List vehicleGlbJob(VehicleJob job) =>
    exportVehicleGlb(buildVehicleJob(job));

/// A vehicle's sidecar (`<name>.vehicle.json`), built off the UI thread.
String vehicleSidecarJob(VehicleJob job) =>
    vehicleSidecar(buildVehicleJob(job));

/// Builds vehicle models in the background ([inline] in tests: on this
/// thread), keeping the last few: an option's thumbnail and its preview
/// on the big model share one build.
class VehicleFactory {
  VehicleFactory({this.inline = false, this.keep = 24});
  final bool inline;
  final int keep;
  final _recent = <String, Future<VehicleModel>>{};

  Future<VehicleModel> build(VehicleDesign d, FacetLook look) {
    final json = d.toJson()..remove('name');
    final key = '${look.name}|${jsonEncode(json)}';
    final have = _recent.remove(key);
    if (have != null) return _recent[key] = have;
    final job = (d.toJson(), look.index);
    final f = inline
        ? Future.sync(() => buildVehicleJob(job))
        : runInBackground(buildVehicleJob, job);
    _recent[key] = f;
    f.catchError((Object _) {
      _recent.remove(key);
      return Future<VehicleModel>.error('');
    }).ignore();
    while (_recent.length > keep) {
      _recent.remove(_recent.keys.first);
    }
    return f;
  }
}

/// Pictures of options on the vehicle being made, rendered from models
/// built in the background and kept (the newest [keep]) by what they
/// show.
class VehicleThumbs {
  VehicleThumbs(this.factory, {this._enabled = true, this.keep = 300});
  final VehicleFactory factory;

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
  final _renderer = Renderer();

  static String keyOf(VehicleDesign d, String shot, FacetLook look) =>
      '$shot|${look.name}|${jsonEncode(d.toJson()..remove('name'))}';

  ui.Image? peek(String key) {
    final i = _done.remove(key);
    if (i != null) _done[key] = i;
    return i;
  }

  /// The picture of [d] from the shot called [shot], when it is ready.
  Future<ui.Image>? request(VehicleDesign d, String shot, FacetLook look) {
    if (!enabled) return null;
    final key = keyOf(d, shot, look);
    final have = peek(key);
    if (have != null) return Future.value(have);
    final w = _waiting[key];
    if (w != null) return w.done.future;
    final job = _Job(d, shot, look);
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
    final model = await factory.build(j.design, j.look);
    await GraphicsSafety.beforeThumb();
    return GraphicsSafety.gpuWork(() => _draw(j, model));
  }

  Future<ui.Image> _draw(_Job j, VehicleModel model) async {
    final v = await instantiateVehicle(model);
    try {
      final scene = Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)
        ..root.add(v.root);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      _renderer.paint(
        canvas,
        const ui.Size(size + 0.0, size + 0.0),
        scene,
        v.shot(j.shot).camera(),
        j.look.render.copyWith(
          fog: false,
          lowRes: GraphicsSafety.thumbLowRes(j.look, 120),
        ),
      );
      _renderer.clearCache();
      return await rec.endRecording().toImage(size, size);
    } finally {
      v.dispose();
    }
  }
}

class _Job {
  _Job(this.design, this.shot, this.look);
  final VehicleDesign design;
  final String shot;
  final FacetLook look;
  final done = Completer<ui.Image>();
  bool started = false;
}

/// A picture of [design] from the shot called [shot]; the last picture
/// stays up while a new one is made.
class VehicleThumb extends StatefulWidget {
  const VehicleThumb({
    super.key,
    required this.thumbs,
    required this.design,
    required this.shot,
    required this.look,
  });
  final VehicleThumbs thumbs;
  final VehicleDesign design;
  final String shot;
  final FacetLook look;

  @override
  State<VehicleThumb> createState() => _VehicleThumbState();
}

class _VehicleThumbState extends State<VehicleThumb> {
  ui.Image? _image;
  String? _key;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(VehicleThumb old) {
    super.didUpdateWidget(old);
    if (old.thumbs != widget.thumbs && _key != null) {
      old.thumbs.cancel(_key!);
      _key = null;
    }
    _ask();
  }

  void _ask() {
    final cache = widget.thumbs;
    final key = VehicleThumbs.keyOf(widget.design, widget.shot, widget.look);
    if (key == _key) return;
    if (_key != null) cache.cancel(_key!);
    _key = key;
    final have = cache.peek(key);
    if (have != null) {
      _image = have;
      return;
    }
    cache.request(widget.design, widget.shot, widget.look)?.then((img) {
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
          Icons.directions_car,
          size: 26,
          color: Colors.white.withValues(alpha: 0.12),
        ),
      );
    }
    return RawImage(image: img, fit: BoxFit.contain);
  }
}
