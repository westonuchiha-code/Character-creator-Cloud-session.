// Turns a smoke jet into one that streams out of the mouth and reaches a
// set distance, and works out when its front gets there.
import 'dart:math' as math;

import 'effect.dart';

/// Metres a particle launched at [v] covers in [t] seconds with [drag].
double _travel(double v, double drag, double t) =>
    drag > 0 ? v * (1 - math.exp(-drag * t)) / drag : v * t;

bool _flies(Emitter e) =>
    !e.outward &&
    e.speedMax >= 1.5 &&
    math.cos(e.direction * math.pi / 180) > 0.6;

Emitter _retune(
  Emitter e,
  double life,
  double drag,
  double buoy,
  double speed,
  double stream,
) => Emitter(
  shape: e.shape,
  radius: e.radius,
  width: e.width,
  height: e.height,
  burst: e.burst,
  burstAt: e.burstAt,
  rate: e.rate * speed,
  lifeMin: e.lifeMin * life,
  lifeMax: e.lifeMax * life,
  speedMin: e.speedMin * speed,
  speedMax: e.speedMax * speed,
  direction: e.direction,
  spread: e.spread,
  outward: e.outward,
  gravity: e.gravity * buoy,
  drag: e.drag * drag,
  sprite: e.sprite,
  size: e.size,
  sizeJitter: e.sizeJitter,
  colour: e.colour,
  spinMin: e.spinMin,
  spinMax: e.spinMax,
  twinkle: e.twinkle,
  twinkleHz: e.twinkleHz,
  ownColour: e.ownColour,
  homeTint: e.homeTint,
  stretch: e.stretch,
  curl: e.curl,
  curlHz: e.curlHz,
  trail: e.trail,
  trailGap: e.trailGap,
  emitFor: e.emitFor > 0 ? stream : 0,
  orbit: e.orbit,
  orbitHz: e.orbitHz,
  drift: e.drift,
  offsetX: e.offsetX,
  offsetY: e.offsetY,
  flatten: e.flatten,
);

/// [fx] as a jet that streams from the pivot for [stream] seconds and whose
/// front reaches [reach] metres. Particles live [life] times as long, lose
/// drag ([dragScale]) and float up less ([buoyancy]), so the stream stays
/// attached to the mouth instead of drifting away. The frame is widened to
/// hold the whole reach, and `reachMetres` / `travelSeconds` are set.
VfxEffect jet(
  VfxEffect fx, {
  double reach = 2.5,
  double stream = 0.8,
  double life = 0.8,
  double dragScale = 0.4,
  double buoyancy = 0.5,
}) {
  var far = 0.0;
  Emitter? lead;
  for (final e in fx.emitters.where(_flies)) {
    final d = _travel(e.speedMax, e.drag * dragScale, e.lifeMax * life);
    if (d > far) {
      far = d;
      lead = e;
    }
  }
  if (lead == null) return fx;
  final speed = reach / far;

  // When the leading particle has covered 90% of the reach.
  final v = lead.speedMax * speed, k = lead.drag * dragScale;
  var lo = 0.0, hi = lead.lifeMax * life;
  for (var i = 0; i < 40; i++) {
    final mid = (lo + hi) / 2;
    if (_travel(v, k, mid) < reach * 0.9) {
      lo = mid;
    } else {
      hi = mid;
    }
  }

  final emitters = [
    for (final e in fx.emitters)
      _flies(e) ? _retune(e, life, dragScale, buoyancy, speed, stream) : e,
  ];
  var secs = 0.0;
  for (final e in emitters.where(_flies)) {
    secs = math.max(
      secs,
      (e.emitFor > 0 ? e.emitFor : e.burstAt) + e.lifeMax * 0.8,
    );
  }
  const px = 0.06;
  final board = (((reach + 0.6) / (1 - px)) * 10).ceil() / 10;
  return VfxEffect(
    name: fx.name,
    emitters: emitters,
    frames: (secs * fx.fps).floor(),
    fps: fx.fps,
    loop: fx.loop,
    blend: fx.blend,
    billboardMetres: math.max(fx.billboardMetres, board),
    pivotX: px,
    pivotY: fx.pivotY,
    pixelScale: fx.pixelScale,
    dither: fx.dither,
    ditherLevels: fx.ditherLevels,
    edge: fx.edge,
    seed: fx.seed,
    tint: fx.tint,
    aimDegrees: fx.aimDegrees,
    anchor: 'castPoint',
    reachMetres: reach,
    travelSeconds: (hi * 100).round() / 100,
  );
}
