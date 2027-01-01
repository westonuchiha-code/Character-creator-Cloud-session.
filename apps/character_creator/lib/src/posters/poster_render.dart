// Makes a poster: shoots what its layout asks for (characters in their
// poses, cars, a rider), paints the photo and puts the look over it, then
// paints the poster round it. Models are built in the background; the
// drawing itself is a few pictures, like the portraits'.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:ride_kit/ride_kit.dart';

import '../backdrops/backdrop.dart';
import 'poster_cars.dart';
import 'poster_design.dart';
import 'poster_layouts.dart';
import 'poster_paint.dart';
import 'poster_shoot.dart';
import 'poster_spell.dart';

/// Portrait posters: two units tall for every three... (2:3).
const posterAspect = posterH / posterW;

/// Saved posters are this many pixels wide.
const posterSaveWidth = 1200;

/// What a poster's refs stand for: the characters, the cars, the board
/// and a Locker picture (already read).
class PosterSources {
  PosterSources({
    required this.character,
    required this.car,
    this.otherCars = const [],
    ItemDesign? board,
    this.picture,
  }) : board = board ?? skateboardType.presets.first;

  /// The character a cast ref names.
  final CharacterDesign Function(String ref) character;

  /// The car a design's car ref names.
  final CarDesign Function(String ref) car;

  /// Cars for layouts that show several (after the chosen one).
  final List<CarDesign> otherCars;
  final ItemDesign board;
  final ui.Image? picture;
}

/// The cars a layout shows: the chosen one (painted in the theme's colour
/// if asked), then others, each a different body.
List<CarDesign> posterCars(PosterDesign d, PosterSources s, int n) {
  final first = posterShowCar(d.car) ?? s.car(d.car);
  final main = d.themeCar
      ? first.copyWith(
          colors: {
            ...first.colors,
            'paint': posterTheme(d.theme).paint.toARGB32(),
          },
        )
      : first;
  final others = [
    for (final o in s.otherCars)
      if (o.body != first.body) o,
  ];
  return [
    main,
    for (var i = 1; i < n && others.isNotEmpty; i++)
      others[(i - 1) % others.length],
  ];
}

/// Renders [d] [width] pixels wide. The caller disposes the picture.
Future<ui.Image> renderPoster(
  PosterDesign d,
  PosterSources s,
  PosterModels models, {
  FacetLook look = FacetLook.ps1,
  int width = posterSaveWidth,
  bool inline = false,
}) async {
  final painter = painterFor(d.layout);
  final plan = painter.plan;
  final k = width / posterW;
  final owned = <ui.Image>[];
  try {
    final products = d.shownProducts;
    final cast = <Cutout>[];
    for (var i = 0; i < plan.cast.length && d.cast.isNotEmpty; i++) {
      // (Shots past the layout's own cast are the first one again, in
      // the plan's pose: the inhale / exhale panels.)
      final c = i < d.layout.cast
          ? (i < d.cast.length ? d.cast[i] : null)
          : PosterCast(d.cast.first.ref, plan.cast[i].pose);
      if (c == null || c.isNobody) continue;
      var who = posterShowDriver(c.ref) ?? s.character(c.ref);
      // (In an ad, whoever is on it holds the first product.)
      if (products.isNotEmpty) {
        who = who.withWeapon(WeaponCarry.rightHand, products.first);
      }
      cast.add(
        await shootCharacter(models, who, look, c.pose, plan.cast[i].view),
      );
    }
    final shots = <Cutout>[];
    for (var i = 0; i < plan.products.length && i < products.length; i++) {
      shots.add(await shootProduct(products[i], look, plan.products[i]));
    }
    final dishes = <Cutout>[];
    final served = d.shownDishes;
    for (var i = 0; i < plan.dishes.length && i < served.length; i++) {
      dishes.add(await shootDish(served[i], look, plan.dishes[i]));
    }
    final cars = <Cutout>[];
    final designs = posterCars(d, s, plan.cars.length);
    for (var i = 0; i < plan.cars.length && i < designs.length; i++) {
      cars.add(
        await shootCar(
          models,
          designs[i],
          look,
          plan.cars[i],
          lit: plan.carLit,
          pose: plan.carPose,
        ),
      );
    }
    Cutout? rider;
    if (plan.rider != null && d.cast.isNotEmpty) {
      rider = await shootRider(
        models,
        s.character(d.cast.first.ref),
        s.board,
        look,
        d.cast.first.pose,
        plan.rider!.view,
      );
    }
    final duo = await _shootDuo(d, s, models, look, plan);
    for (final c in [...cast, ...cars, ?rider, ...shots, ...dishes]) {
      owned.add(c.image);
    }
    if (duo != null) owned.addAll([duo.cut.image, ?duo.scene]);
    final spell = products.isEmpty ? null : await shootSpell(d.spell);
    if (spell != null) owned.addAll([spell.cast.image, spell.impact.image]);
    var picture = s.picture;
    final photo = painter.photo;
    if (picture == null && d.backdrop.isNotEmpty) {
      picture = await backdropImage(
        Backdrop.named(d.backdrop),
        (photo.width * k).round(),
        (photo.height * k).round(),
      );
      owned.add(picture);
    }
    final art = PosterArt(
      design: d,
      cast: cast,
      cars: cars,
      rider: rider,
      picture: picture,
      products: shots,
      spell: spell,
      dishes: dishes,
      duo: duo,
    );
    // The photo, then its look.
    final pw = (photo.width * k).round(), ph = (photo.height * k).round();
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)
      ..scale(k)
      ..translate(-photo.left, -photo.top)
      ..clipRect(photo);
    painter.paintPhoto(c, art);
    final pic = rec.endRecording();
    var shot = await pic.toImage(pw, ph);
    pic.dispose();
    shot = await applyLook(shot, d.look, inline: inline);
    owned.add(shot);
    // The poster.
    final rec2 = ui.PictureRecorder();
    final c2 = ui.Canvas(rec2)..scale(k);
    c2.clipRect(posterRect);
    painter.paintPoster(c2, art, shot);
    final pic2 = rec2.endRecording();
    final out = await pic2.toImage(width, (width * posterAspect).round());
    pic2.dispose();
    return out;
  } finally {
    for (final i in owned) {
      i.dispose();
    }
  }
}

/// The car and its driver shot together, for a layout that asks for it:
/// the design's car and first character (nobody on it: the layout's own
/// pose is not shot, the car alone is), in the design's setting or the
/// layout's.
Future<DuoCut?> _shootDuo(
  PosterDesign d,
  PosterSources s,
  PosterModels models,
  FacetLook look,
  LayoutPlan plan, {
  bool place = true,
}) async {
  final shot = plan.duo;
  if (shot == null) return null;
  final car = posterCars(d, s, 1).first;
  final first = d.cast.isEmpty || d.cast.first.isNobody ? null : d.cast.first;
  final id = d.setting.isNotEmpty ? d.setting : plan.setting;
  return shootDuo(
    models,
    car,
    first == null
        ? null
        : posterShowDriver(first.ref) ?? s.character(first.ref),
    look,
    shot,
    pose: first?.pose,
    setting: place && id.isNotEmpty ? posterSetting(id) : null,
  );
}

/// Whether [d]'s layout makes a sticker ([renderPosterSticker]).
bool posterHasSticker(PosterDesign d) => painterFor(d.layout).plan.duo != null;

/// [d]'s sticker, [width] pixels square: what its layout cuts out (the
/// car and its driver), a white edge cut round it and a thin dark line
/// round that, clear everywhere else. Null for a layout with none. The
/// caller disposes the picture.
Future<ui.Image?> renderPosterSticker(
  PosterDesign d,
  PosterSources s,
  PosterModels models, {
  FacetLook look = FacetLook.ps1,
  int width = 600,
}) async {
  final painter = painterFor(d.layout);
  final duo = await _shootDuo(d, s, models, look, painter.plan, place: false);
  if (duo == null) return null;
  final k = width / stickerRect.width;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)..scale(k);
  painter.paintSticker(c, PosterArt(design: d, duo: duo));
  final pic = rec.endRecording();
  final art = await pic.toImage(width, width);
  pic.dispose();
  duo.cut.image.dispose();
  // The edge: the art's shape spread out, white inside a dark line.
  final rec2 = ui.PictureRecorder();
  final c2 = ui.Canvas(rec2);
  final whole = ui.Rect.fromLTWH(0, 0, width.toDouble(), width.toDouble());
  void spread(double r, ui.Color color) {
    final p = flat(color);
    for (var a = 0; a < 32; a++) {
      final t = a / 32 * math.pi * 2;
      c2.drawImageRect(
        art,
        whole,
        whole.shift(ui.Offset(math.cos(t) * r, math.sin(t) * r)),
        p,
      );
    }
  }

  final edge = width * 0.02;
  spread(edge + width * 0.005, const ui.Color(0xFF1C1A22));
  spread(edge, const ui.Color(0xFFFFFFFF));
  spread(edge * 0.5, const ui.Color(0xFFFFFFFF));
  c2.drawImageRect(art, whole, whole, ui.Paint());
  final pic2 = rec2.endRecording();
  final out = await pic2.toImage(width, width);
  pic2.dispose();
  art.dispose();
  return out;
}
