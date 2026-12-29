// The Realistic Character Creator's live preview: the design exported to
// a .glb off the UI thread (realistic_jobs.dart) and that file read back,
// playing its own idle, so what is shown is what a game gets.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, WeaponDesign, glbJson;
import 'package:app_shell/app_shell.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../backdrops/backdrop.dart';
import '../frame_cap.dart';
import '../graphics_safety.dart';
import '../render.dart' show gearGlbJob;
import '../stage.dart' show StageBackdrop;
import '../theme.dart';
import 'realistic_jobs.dart' show realisticPreviewMove;
import 'realistic_worker.dart';

/// Where the preview looks from.
enum RealisticShot {
  body('Full body'),
  face('Face');

  const RealisticShot(this.label);
  final String label;
}

/// The preview's camera: it orbits the body ([yaw], [pitch]) at the
/// [shot] asked for, gliding there.
class RealisticCam {
  double yaw = 0.35, pitch = -0.05;
  double _gYaw = 0.35, _gPitch = -0.05;
  RealisticShot shot = RealisticShot.body;

  /// Where a page looks instead of the whole body (null: all of it).
  ({double y, double span})? close;

  /// How far to its left (the viewer's right) of the body's middle it
  /// looks when [close].
  double aside = 0;
  double _x = 0;

  /// The body's height (set when one is shown).
  double height = 1.75;
  double _y = 0.9, _span = 2.2;

  static const fov = 24.0;

  void turn(double by) => _gYaw += by;

  /// To [to], the short way round.
  void turnTo(double to) {
    const all = 2 * math.pi;
    _gYaw += (to - _gYaw + math.pi) % all - math.pi;
  }

  double get _goalX => shot == RealisticShot.body && close != null ? aside : 0;

  void drag(double dx, double dy) {
    _gYaw -= dx * 0.01;
    _gPitch = (_gPitch - dy * 0.006).clamp(-1.2, 1.2);
    yaw = _gYaw;
    pitch = _gPitch;
  }

  double get _bodySpan => math.max(2.135, height * 1.1);

  ({double y, double span}) get _goal => switch (shot) {
    // (The same frame for every body that fits it, the feet in one place:
    // so a taller one looks taller. Only a very tall one moves it back.)
    RealisticShot.body => close ?? (y: _bodySpan * 0.426, span: _bodySpan),
    RealisticShot.face => (y: height * 0.935, span: height * 0.2),
  };

  /// Straight to the shot (no glide: the first body, tests).
  void snap() {
    yaw = _gYaw;
    pitch = _gPitch;
    _y = _goal.y;
    _span = _goal.span;
    _x = _goalX;
  }

  void update(double dt) {
    final a = 1 - math.exp(-dt * 6);
    yaw += (_gYaw - yaw) * a;
    pitch += (_gPitch - pitch) * a;
    _y += (_goal.y - _y) * a;
    _span += (_goal.span - _span) * a;
    _x += (_goalX - _x) * a;
  }

  /// Width over height of the view (a narrow one moves back to fit).
  double aspect = 1;

  Camera get camera {
    final c = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
    final d =
        _span /
        2 /
        math.tan(fov / 2 * math.pi / 180) *
        math.max(1.0, 0.8 / aspect);
    c.position = Vector3(_x, _y, 0) - c.forward * d;
    return c;
  }
}

/// The preview of [design], in [look] over [backdrop].
class RealisticStage extends StatefulWidget {
  const RealisticStage({
    super.key,
    required this.design,
    required this.cam,
    this.look = FacetLook.ps1,
    this.backdrop = Backdrop.dark,
  });
  final RealisticDesign design;
  final RealisticCam cam;
  final FacetLook look;
  final Backdrop backdrop;

  @override
  State<RealisticStage> createState() => RealisticStageState();
}

/// Hangs what [d] carries on [body], read from [glb], as a game does: each
/// thing's own file ([file]) on the attach node, at the size the node says.
/// Given up when [still] says no more.
Future<void> hangGear(
  Node body,
  Uint8List glb,
  RealisticDesign d,
  Future<Uint8List?> Function(WeaponDesign w) file, {
  bool Function()? still,
}) async {
  final all = [
    ('grip_R', d.rightHand),
    ('shield_L', d.leftArm),
    ('grip_L', d.leftHand),
  ];
  if (all.every((e) => e.$2 == null)) return;
  final nodes = (glbJson(glb)!['nodes']! as List).cast<Map>();
  for (final (name, w) in all) {
    if (w == null) continue;
    final bytes = await file(w);
    if (bytes == null || !(still?.call() ?? true)) continue;
    final model = await GraphicsSafety.gpuWork(
      () => loadGltfModel(bytes, name: 'gear $name'),
    );
    final extras = nodes.firstWhere((n) => n['name'] == name)['extras'];
    final size = ((extras as Map)['gearScale'] as num?)?.toDouble() ?? 1;
    body.find(name)?.add(model.node..scale = Vector3.all(size));
  }
}

class RealisticStageState extends State<RealisticStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _repaint = ValueNotifier<int>(0);
  final _renderer = GpuRenderer();
  final _scene = Scene(sky: 0x00000000, fogNear: 200, fogFar: 400);
  Node? _body;
  AnimationClip? _idle;
  RealisticDesign? _built;
  bool _building = false;
  final _worker = RealisticWorker();
  double _time = 0;
  Duration _last = Duration.zero;

  /// The design the body on show was built from.
  RealisticDesign? get built => _built;

  /// The body on show (tests).
  @visibleForTesting
  Node? get body => _body;

  /// True while a new body is on its way.
  bool get busy => _building || !identical(_built, widget.design);

  /// The .glb the body on show was read from (tests).
  Uint8List? shownGlb;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    _rebuild();
  }

  @override
  void didUpdateWidget(RealisticStage oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(old);
    if (old.look != widget.look) _renderer.clearCache();
    if (!identical(old.design, widget.design)) _rebuild();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _worker.close();
    _repaint.dispose();
    _renderer.clearCache();
    super.dispose();
  }

  // The gear's files, by its design and look.
  final _gear = <String, Uint8List>{};

  Future<Uint8List?> _gearFile(WeaponDesign w) async {
    final job = (w.copyWith(name: '').toJson(), widget.look.index);
    final key = '$job';
    final have = _gear[key];
    if (have != null) return have;
    final made = await runInBackground(gearGlbJob, job);
    if (_gear.length > 12) _gear.clear();
    return made == null ? null : _gear[key] = made;
  }

  Future<void> _rebuild() async {
    if (_building) return;
    _building = true;
    GraphicsSafety.stageBusy(true);
    try {
      while (mounted && !identical(_built, widget.design)) {
        final d = widget.design;
        // (Shown even if something newer was asked for meanwhile: so the
        // body follows a slider as it is dragged.)
        final glb = await _worker.preview(d.toJson());
        if (!mounted) return;
        final model = await GraphicsSafety.gpuWork(
          () => loadGltfModel(glb, name: d.name),
        );
        if (!mounted) return;
        await hangGear(model.node, glb, d, _gearFile, still: () => mounted);
        if (!mounted) return;
        final old = _body;
        if (old != null) _scene.root.children.remove(old);
        _scene.root.add(model.node);
        _body = model.node;
        _idle = model.animations[realisticPreviewMove];
        _idle?.apply(_time % (_idle?.duration ?? 1));
        _renderer.clearCache();
        final first = _built == null;
        _built = d;
        shownGlb = glb;
        widget.cam.height = d.spec.height;
        if (first) widget.cam.snap();
        if (mounted) setState(() {});
      }
    } catch (e, st) {
      if (!mounted) return;
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
    } finally {
      _building = false;
      GraphicsSafety.stageBusy(false);
      if (mounted) setState(() {});
    }
  }

  void _tick(Duration now) {
    if (skipFrame(now, _last)) return;
    final dt = _last == Duration.zero
        ? 1 / 60
        : math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    _time += dt;
    widget.cam.update(dt);
    final c = _idle;
    if (c != null && c.duration > 0) c.apply(_time % c.duration);
    _repaint.value++;
  }

  double _pixelRatio = 1;

  void _paint(ui.Canvas canvas, ui.Size size, {double pixelRatio = 1}) {
    _renderer.paint(
      canvas,
      size,
      _scene,
      widget.cam.camera,
      GraphicsSafety.stage(widget.look),
      pixelRatio: pixelRatio,
    );
  }

  /// The current frame as a picture ([size] in pixels).
  Future<ui.Image> snapshot(ui.Size size) async {
    final lines = Backdrop.linesFor(widget.look);
    await BackdropCache.instance.ensure(widget.backdrop, size, lines);
    final was = widget.cam.aspect;
    widget.cam.aspect = size.width / size.height;
    final cam = widget.cam.camera;
    widget.cam.aspect = was;
    final img = await snapshotOver(
      _renderer,
      size,
      (canvas) =>
          paintBackdrop(canvas, size, widget.backdrop, t: _time, lines: lines),
      _scene,
      cam,
      GraphicsSafety.stage(widget.look),
    );
    _renderer.clearCache();
    return img;
  }

  /// [snapshot] as a PNG.
  Future<Uint8List?> picture(int size) async {
    final img = await snapshot(ui.Size(size + 0.0, size + 0.0));
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    _pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerMove: (e) => widget.cam.drag(e.delta.dx, e.delta.dy),
      onPointerSignal: (e) {
        if (e is PointerScrollEvent) {
          widget.cam.turn(e.scrollDelta.dy / 300);
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          StageBackdrop(
            backdrop: widget.backdrop,
            lines: Backdrop.linesFor(widget.look),
            phase: () => _time,
            repaint: _repaint,
          ),
          CustomPaint(painter: _Painter(this, _repaint)),
          if (_body == null)
            Center(
              child: Text(
                'LOADING…',
                style: Cc.head(
                  22,
                  color: widget.backdrop.pale ? Cc.night : Cc.dim,
                ),
              ),
            )
          else if (busy)
            Positioned(
              right: 8,
              bottom: 6,
              child: Text(
                'Updating…',
                key: const Key('realisticUpdating'),
                style: Cc.label(
                  14,
                  color: widget.backdrop.pale ? Cc.night : Cc.amber,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.stage, Listenable repaint) : super(repaint: repaint);
  final RealisticStageState stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    stage.widget.cam.aspect = size.width / size.height;
    stage._paint(canvas, size, pixelRatio: stage._pixelRatio);
  }

  @override
  bool shouldRepaint(_Painter old) => true;
}
