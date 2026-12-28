/// What fills the engine bay when its cover is open: a drawn picture of
/// an engine bay laid flat across the bay's opening (2D, the start), or
/// the modelled engine and its parts (3D, engine_build.dart).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import '../design.dart';
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/bay_pictures.g.dart';
import 'engine.dart';
import 'extras_build.dart' show ShellProbe;

/// What the open engine bay shows.
enum BayView {
  picture1('2D: Picture 1', 'A drawn engine bay laid in the bay'),
  picture2('2D: Picture 2', 'Another drawn engine bay laid in the bay'),
  model('3D: Modelled engine', 'The modelled engine and its parts');

  const BayView(this.label, this.note);
  final String label, note;
  static const slot = 'engineView';

  /// [d]'s choice (a design saved without one: the first picture).
  static BayView of(CarDesign d) {
    for (final v in values) {
      if (v.name == d.parts[slot]) return v;
    }
    return values.first;
  }

  bool get isPicture => this != model;
}

/// A picture's size in pixels, and its texture's (square, the picture
/// at its top).
const bayPictureWidth = 128, bayPictureHeight = 84, bayPictureTexels = 128;

/// The picture piece's name.
const bayPictureName = 'engine.picture';

/// The bay's paint in the pictures (the inner wings' tops, the slam
/// panel, the bulkhead's lip): its base shade and its lighter and
/// darker ones, recoloured in the car's paint.
const _frameBase = 0xDAD6CC;
const _frameShades = {0xFAF8F2, 0xEDE9E0, _frameBase, 0xB8B4AC};

/// Whether the pixel (x, y) is in the picture's painted frame (the
/// bay's edges), not its engine.
bool _inFrame(int x, int y) =>
    y < 3 || y >= bayPictureHeight - 7 || x < 10 || x >= bayPictureWidth - 10;

/// [view]'s picture as a texture (ARGB, [bayPictureTexels] square, the
/// picture in its top [bayPictureHeight] rows; the rest repeats its
/// last row), its painted frame in the car's [paint] (null: as drawn).
/// Null for the modelled engine.
Uint32List? bayPicturePage(BayView view, {int? paint}) {
  if (!view.isPicture) return null;
  final (colours, data) = bayPictureData[view.index];
  final index = base64.decode(data);
  final px = Uint32List(bayPictureTexels * bayPictureTexels);
  int ch(int c, int s) => (c >> s) & 0xFF;
  for (var y = 0; y < bayPictureTexels; y++) {
    final sy = y < bayPictureHeight ? y : bayPictureHeight - 1;
    for (var x = 0; x < bayPictureWidth; x++) {
      var c = colours[index[sy * bayPictureWidth + x]];
      if (paint != null && _inFrame(x, sy) && _frameShades.contains(c)) {
        // The shade over the base, laid on the paint.
        int one(int s) =>
            (ch(paint, s) * ch(c, s) / ch(_frameBase, s)).round().clamp(0, 255);
        c = one(16) << 16 | one(8) << 8 | one(0);
      }
      px[y * bayPictureTexels + x] = 0xFF000000 | c;
    }
  }
  return px;
}

/// How far under the bay's opening the picture lies at most.
const bayPictureDrop = 0.012;

/// The picture laid in the engine bay of a body with the mounts [m]: one
/// flat piece facing up across the whole of the bay, as high as the
/// modelled engine's top (never closer than [bayPictureDrop] under the
/// opening: closer, it would sort over a shut bonnet's edges). Its
/// Under a bonnet ([under], from [bayCover]) it lies just below that,
/// sloping with it: as high as it can, so that it is seen from beside the
/// open car, not only from over it. Its
/// top is the bulkhead's side, its bottom the side the bay opens from
/// (the slam panel: the front of a bay in front or under the seats, the
/// back of one behind the cabin). Empty: the body has no engine bay.
List<CarPiece> buildBayPicture(CarMounts m, {BayCover? under}) {
  final box = m.find(MountKind.engineBay);
  if (box is! BoxMount) return const [];
  const inset = 0.002;
  final y = math.min(
    box.max.y - bayPictureDrop,
    box.min.y + bayHeight * bayScale(box),
  );
  final x0 = box.min.x + inset, x1 = box.max.x - inset;
  final z0 = box.min.z + inset, z1 = box.max.z - inset;
  // (Each row across as low as the cover is anywhere over it.)
  double at(double x) => under == null
      ? y
      : [for (var i = 0; i <= 8; i++) under(x, z0 + (z1 - z0) * i / 8)]
                .reduce(math.min) -
            _underCover;
  final behind = box.place == EnginePlace.mid || box.place == EnginePlace.rear;
  // The picture's top and bottom (along the car), its left and right
  // (across it, as seen standing at its bottom).
  final (top, bottom) = behind ? (x1, x0) : (x0, x1);
  final (left, right) = behind ? (z0, z1) : (z1, z0);
  const tex = Tex(0, 0, bayPictureWidth * 1.0, bayPictureHeight * 1.0);
  final f = Facets(page: bayPictureTexels.toDouble());
  final cover = Mapped(
    (p) => tex.at((p.z - left) / (right - left), (p.x - top) / (bottom - top)),
  );
  // Small faces, so the texture's warp stays small.
  const nx = 6, nz = 8;
  final up = Vector3(0, 1, 0);
  for (var j = 0; j < nx; j++) {
    for (var i = 0; i < nz; i++) {
      final xa = x0 + (x1 - x0) * j / nx, xb = x0 + (x1 - x0) * (j + 1) / nx;
      final za = z0 + (z1 - z0) * i / nz, zb = z0 + (z1 - z0) * (i + 1) / nz;
      f.face(
        [
          Vector3(xa, at(xa), za),
          Vector3(xb, at(xb), za),
          Vector3(xb, at(xb), zb),
          Vector3(xa, at(xa), zb),
        ],
        cover,
        toward: up,
      );
    }
  }
  return [CarPiece(bayPictureName, f.build(), bay: true, picture: true)];
}

/// How high the underside of a shut bonnet is over a point of the bay
/// (along the car, across it).
typedef BayCover = double Function(double x, double z);

/// How far under the shut bonnet what is in the bay stays (metres).
const _underCover = 0.022;

/// The bonnet over the engine bay of [m] among [pieces] (the body as
/// built, all shut); past its edges, its lowest edge. Null: the engine is
/// not in front, or nothing opens over it.
BayCover? bayCover(Iterable<CarPiece> pieces, CarMounts m) {
  final box = m.find(MountKind.engineBay);
  if (box is! BoxMount || box.place != EnginePlace.front) return null;
  final lid = [
    for (final p in pieces)
      if (p.mover == 'bonnet' && p.stage == 0) p,
  ];
  final panel = lid.where((p) => p.name == 'bonnet').firstOrNull;
  if (panel == null) return null;
  final under = ShellProbe(lid, 1, -1, fitted: true);
  final edge = panel.mesh.bounds[1] + panel.position.y;
  return (x, z) => under.at(x, z) ?? edge;
}

/// The modelled engine's pieces that are in the bay ([CarPiece.bay]),
/// set up as high as the shut bonnet lets them ([cover]): a deep bay's
/// engine is seen from beside the car too. What reaches ahead of the bay
/// (a front-mount intercooler and its pipes) stays behind its grille.
List<CarPiece> seatInBay(List<CarPiece> engine, CarMounts m, BayCover? cover) {
  final box = m.find(MountKind.engineBay);
  if (cover == null || box is! BoxMount) return engine;
  Iterable<Vector3> points(CarPiece p) sync* {
    final v = p.mesh.positions;
    for (var i = 0; i < v.length; i += 3) {
      yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
    }
  }

  final bay = engine.where((p) => p.bay);
  bool ahead(CarPiece p) => points(p).any((v) => v.x > box.max.x + 1e-6);
  var up = double.infinity;
  for (final p in bay) {
    for (final v in points(p)) {
      if (v.x > box.max.x) continue;
      up = math.min(
        up,
        math.min(cover(v.x, v.z) - _underCover, box.max.y) - v.y,
      );
    }
  }
  if (!up.isFinite || up <= 0) return engine;
  const bend = 0.12;
  return [
    for (final p in engine)
      if (!p.bay)
        p
      else ...[
        if (!ahead(p))
          p.moved(Vector3(0, up, 0))
        else
          () {
            // (Its pipes rise from the grille to the engine.)
            final v = p.mesh.positions;
            for (var i = 0; i < v.length; i += 3) {
              final back = (box.max.x - v[i] - p.position.x) / bend;
              v[i + 1] += up * back.clamp(0.0, 1.0);
            }
            return p;
          }(),
      ],
  ];
}
