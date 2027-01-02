/// How a fight ends and the small rewards, as their file tells them: the
/// last hit, a level gained, a move learned, a monster falling, all of
/// yours healed, an important thing received, a badge. What is on a
/// monster is drawn in the scene; what is over the screen is painted over
/// the picture ([MomentsView.paint]).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;
import '../game/ui_piece.dart' show Pictures;
import '../world/world.dart' show World;
import 'monster_view.dart';
import 'world_view.dart' show ReadFile;

const momentsPath = 'effects/moments.json';

/// Which moment the demo shows for each kind. Every other one of the file
/// can be had by its name ([MomentsView.play]'s `name`).
const momentDefaults = <String, String>{
  'lastHit': 'stopped clock',
  'levelUp': 'rising stars',
  'moveLearned': 'struck by a thought',
  'falling': 'crumbles to ash',
  'allHealed': 'lights back on',
  'thingReceived': 'held up',
  'badge': 'struck like a coin',
};

class _Book {
  _Book(Json j, this.picture)
    : columns = j['columns']! as int,
      rows = j['rows']! as int,
      frames = j['frameCount']! as int,
      fps = (j['fps']! as num).toDouble(),
      wide = (j['billboardMetres']! as num).toDouble(),
      px = ((j['pivot']! as List)[0] as num).toDouble(),
      py = ((j['pivot']! as List)[1] as num).toDouble();

  final ui.Image picture;
  final int columns, rows, frames;
  final double fps, wide, px, py;
  final _of = <int, Surface>{};

  Surface of(int tint) => _of[tint] ??= Surface(
    color: tint,
    texture: picture,
    lit: false,
    doubleSided: true,
    clear: const Clear(tint: 0, cover: 1, edge: 0, shine: 0),
  );

  /// Where frame [k] is in the picture.
  ui.Rect source(int k) {
    final w = picture.width / columns, h = picture.height / rows;
    return ui.Rect.fromLTWH((k % columns) * w, (k ~/ columns) * h, w, h);
  }

  final _cards = <int, Mesh>{};

  /// Frame [k] as a card, its pivot at the middle of things.
  Mesh card(int k) => _cards[k] ??= () {
    final l = -px * wide, r = l + wide;
    final t = py * wide, b = t - wide;
    final c = k % columns, w = k ~/ columns;
    final side = 0.5 / picture.width, half = 0.5 / picture.height;
    final u0 = c / columns + side, u1 = (c + 1) / columns - side;
    final v0 = w / rows + half, v1 = (w + 1) / rows - half;
    return Mesh(
      positions: Float32List.fromList([l, t, 0, r, t, 0, l, b, 0, r, b, 0]),
      normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1]),
      uvs: Float32List.fromList([u0, v0, u1, v0, u0, v1, u1, v1]),
      indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
    );
  }();
}

class _Playing {
  _Playing(this.player, this.wait, this.thing);
  final MomentPlayer player;

  /// Seconds until it starts, and since it did.
  double wait;
  double t = 0;

  /// The picture of the thing, in [MomentsView._things] (null: a plain
  /// badge).
  final ui.Rect? thing;
  bool get over => player.stays ? false : player.over(t);
}

/// A part of the screen, ready to paint.
class _Part {
  _Part(this.now, this.book, this.at, this.thing);
  final MomentScreenNow now;
  final _Book? book;

  /// Where its middle is, in shares of the picture.
  final (double, double) at;
  final ui.Rect? thing;
}

class MomentsView {
  MomentsView._(this._file, this._books, this._things) {
    _live = this;
  }

  static Future<MomentsView> load(ReadFile file) async {
    final moments = jsonDecode(utf8.decode(await file(momentsPath))) as Json;
    Pictures? things;
    try {
      things = await Pictures.load(file, 'ui/items');
    } on Object {
      things = null;
    }
    return MomentsView._(moments, {
      for (final n in (moments['effects']! as List).cast<String>())
        n: _Book(
          jsonDecode(utf8.decode(await file('effects/$n.vfx.json'))) as Json,
          await imageFromBytes(
            Uint8List.fromList(await file('effects/$n.png')),
          ),
        ),
    }, things);
  }

  /// The one whose screen parts [paint] draws: the last made.
  static MomentsView? _live;

  final Json _file;
  final Map<String, _Book> _books;
  final Pictures? _things;

  /// What is on the monsters now: put it in the scene of the fight.
  final Node root = Node(name: 'moments');
  final _playing = <_Playing>[];
  var _screen = <_Part>[];
  bool _fresh = false;

  /// Whether one is to be seen or waited for.
  bool get busy => _playing.any((p) => p.wait > 0 || !p.player.over(p.t));

  /// The names of the moments of [kind], as the file has them.
  List<String> of(String kind) => [
    for (final m in (_file['moments']! as List).cast<Json>())
      if (m['kind'] == kind) m['name']! as String,
  ];

  /// A game's own choice for a kind, over what [pick] would take: any name
  /// of the file.
  final chosen = <String, String>{};

  /// The moment of [kind] for a monster of [element]: the first that suits
  /// it, or the demo's usual one. (A fall that is the whole fall is not for
  /// monsters that have a falling move of their own: all of these have.)
  String pick(String kind, [String? element]) {
    if (chosen[kind] case final name?) return name;
    if (element != null) {
      for (final m in (_file['moments']! as List).cast<Json>()) {
        if (m['kind'] == kind &&
            m['ownFall'] != true &&
            (m['suits']! as List).contains(element)) {
          return m['name']! as String;
        }
      }
    }
    return momentDefaults[kind]!;
  }

  /// Plays a moment of [kind] ([name]: that very one) on a monster, or
  /// with none over the screen alone, [after] so many seconds. ([thing]:
  /// the item whose picture it shows.)
  void play(
    String kind, {
    String? name,
    MonsterView? on,
    String? element,
    double after = 0,
    String? thing,
  }) {
    // (One at a time on a monster: the new one takes over.)
    if (on != null) {
      for (final p in [..._playing]) {
        if (identical(p.player.node, on.root)) {
          p.player.restore();
          _playing.remove(p);
        }
      }
    }
    _playing.add(
      _Playing(
        MomentPlayer(
          _file,
          name ?? pick(kind, element),
          on?.root,
          groundY: on?.y,
          shadows: on?.shadows ?? const [],
        ),
        after,
        thing == null ? null : _things?.of(thing),
      ),
    );
  }

  /// Everything as it was, and nothing playing: before the monsters are
  /// moved, changed or put away.
  void clear() {
    for (final p in _playing) {
      p.player.restore();
    }
    _playing.clear();
    root.children.clear();
    _screen = [];
  }

  /// [dt] has gone by. Gives back how much of it the picture under the
  /// moments is to go on by: less while one holds it still. ([hurry]: the
  /// ones over the screen alone are done with at once.)
  double tick(double dt, {bool hurry = false}) {
    var pace = 1.0;
    for (final p in [..._playing]) {
      if (hurry && p.player.node == null) p.t = p.player.length;
      if (p.wait > 0) {
        p.wait -= dt;
        continue;
      }
      p.t += dt;
      if (p.over) {
        p.player.restore();
        _playing.remove(p);
        continue;
      }
      pace = math.min(pace, p.player.pace(p.t));
    }
    _fresh = true;
    return dt * pace;
  }

  /// Sets the monsters as the moments have them now (after they have been
  /// put in their places), draws what is on them towards [camera], shakes
  /// and moves the camera, and readies what goes over the screen. With no
  /// camera: only the screen.
  void look(Camera? camera, double aspect) {
    final parts = <_Part>[];
    final cards = <Node>[];
    var quake = 0.0, zoom = 1.0;
    for (final p in _playing) {
      if (p.wait > 0) continue;
      final m = p.player;
      // (Once for each step of time: its place is set anew before each.)
      if (_fresh) m.apply(p.t, placed: true);
      quake = math.max(quake, m.quake(p.t));
      zoom = math.min(zoom, m.zoom(p.t));
      if (camera != null) {
        for (final (i, q) in m.cues(p.t).indexed) {
          final b = _books[q.effect]!;
          cards.add(
            Node(
                name: q.effect,
                material: b.of(q.tint),
                mesh: b.card(q.frame(b.frames, b.fps)),
                depthBias: 0.6 + 0.04 * (cards.length + i),
              )
              ..position = q.position
              ..scale = Vector3.all(q.size)
              ..rotation =
                  Quaternion.axisAngle(Vector3(0, 1, 0), camera.yaw) *
                  Quaternion.axisAngle(Vector3(1, 0, 0), camera.pitch),
          );
        }
      }
      var at = (0.5, 0.5);
      if (m.middle case final mid? when camera != null) {
        final v = camera.view.transformed3(mid.clone());
        final t = math.tan(camera.fov * math.pi / 360);
        if (v.z < -0.01) {
          at = (
            0.5 + v.x / (-v.z * t * aspect) / 2,
            0.5 - v.y / (-v.z * t) / 2,
          );
        }
      }
      for (final s in m.screen(p.t)) {
        parts.add(
          _Part(
            s,
            s.effect == null ? null : _books[s.effect],
            s.onBody ? at : (0.5, 0.5),
            p.thing,
          ),
        );
      }
    }
    _fresh = false;
    _screen = parts;
    if (camera == null) return;
    root.children
      ..clear()
      ..addAll(cards);
    if (quake > 0) {
      final k = (_shakes++ * 7919) % 1000 / 1000 * 2 * math.pi;
      camera.position +=
          Vector3(math.cos(k * 3), math.sin(k * 5), 0) * (quake * 0.05);
      camera.yaw += math.sin(k * 7) * quake * 0.012;
    }
    camera.fov *= zoom;
  }

  int _shakes = 0;

  // What the walk gives: healing and the things of the story.
  int _hurt = 0;
  (bool, bool, bool)? _had;

  /// Watches [world] while walking: all of yours healed, or the parcel, the
  /// journal or the map received, is shown over the screen. ([hurry]: A
  /// was pressed.)
  void watch(World world, double dt, {bool hurry = false}) {
    tick(dt, hurry: hurry);
    final hurt = world.team.mine.fold(0, (n, m) => n + (m.maxHp - m.hp));
    // (By a rest, not by a medicine: those are given one at a time, from
    // the bag's page.)
    if (_hurt > 0 && hurt == 0 && world.team.mine.length > 1 ||
        _hurt > 0 && hurt == 0 && world.story.healedAt == world.place.id) {
      play('allHealed');
    }
    _hurt = hurt;
    final s = world.story;
    final has = (s.parcel, s.journal, s.map);
    if (_had case final had?) {
      for (final (was, now, thing) in [
        (had.$1, has.$1, 'parcel'),
        (had.$2, has.$2, 'journal'),
        (had.$3, has.$3, 'map'),
      ]) {
        if (!was && now) play('thingReceived', thing: thing);
      }
    }
    _had = has;
    look(null, 1);
  }

  /// Paints what the moments have over the screen now.
  static void paint(ui.Canvas c, ui.Size size) {
    final v = _live;
    if (v == null || v._screen.isEmpty) return;
    final all = ui.Offset.zero & size;
    for (final p in v._screen) {
      final s = p.now;
      final colour = ui.Color(s.colour);
      final a = s.alpha * colour.a;
      if (a <= 0 && s.kind != 'bars') continue;
      final middle = ui.Offset(p.at.$1 * size.width, p.at.$2 * size.height);
      switch (s.kind) {
        case 'wash':
          final paint = ui.Paint();
          switch (s.blend) {
            case 'multiply':
              paint
                ..blendMode = ui.BlendMode.multiply
                ..color = ui.Color.lerp(
                  const ui.Color(0xFFFFFFFF),
                  colour.withValues(alpha: 1),
                  a,
                )!;
            case 'add':
              paint
                ..blendMode = ui.BlendMode.plus
                ..color = colour.withValues(alpha: a);
            default:
              paint.color = colour.withValues(alpha: a);
          }
          c.drawRect(all, paint);
        case 'bars':
          final h = size.height * s.share;
          if (h <= 0) continue;
          final paint = ui.Paint()..color = colour;
          c
            ..drawRect(ui.Rect.fromLTWH(0, 0, size.width, h), paint)
            ..drawRect(
              ui.Rect.fromLTWH(0, size.height - h, size.width, h),
              paint,
            );
        case 'edges':
          c.drawRect(
            all,
            ui.Paint()
              ..shader = ui.Gradient.radial(
                all.center,
                size.longestSide * 0.62,
                [colour.withValues(alpha: 0), colour.withValues(alpha: a)],
                [0.42, 1],
              ),
          );
        case 'book':
          final b = p.book!;
          final side = size.longestSide * s.size;
          c.drawImageRect(
            b.picture,
            b.source(s.frame(b.frames, b.fps)),
            ui.Rect.fromCenter(center: middle, width: side, height: side),
            ui.Paint()
              ..filterQuality = ui.FilterQuality.none
              ..colorFilter = ui.ColorFilter.mode(
                colour.withValues(alpha: 1),
                ui.BlendMode.modulate,
              )
              ..color = ui.Color.fromRGBO(0, 0, 0, a),
          );
        case 'thing':
          final side = size.shortestSide * s.size;
          if (side <= 0) continue;
          c
            ..save()
            ..translate(
              size.width / 2,
              size.height * 0.45 - s.lift * size.shortestSide,
            )
            ..rotate(s.turn * 2 * math.pi)
            ..scale(s.flip == 0 ? 0.02 : s.flip, 1);
          final to = ui.Rect.fromCenter(
            center: ui.Offset.zero,
            width: side,
            height: side,
          );
          void draw(ui.Paint paint) {
            if (p.thing case final from?) {
              c.drawImageRect(v._things!.image, from, to, paint);
            } else {
              _badge(c, to, paint, s.flip < 0);
            }
          }

          // (Its back is only its shape.)
          final dark = s.flip < 0 && p.thing != null
              ? math.max(s.dark, 0.6)
              : s.dark;
          if (dark < 1) {
            draw(
              ui.Paint()
                ..filterQuality = ui.FilterQuality.none
                ..color = ui.Color.fromRGBO(0, 0, 0, s.alpha),
            );
          }
          if (dark > 0) {
            c.saveLayer(
              to.inflate(2),
              ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, s.alpha * dark),
            );
            draw(
              ui.Paint()
                ..filterQuality = ui.FilterQuality.none
                ..colorFilter = ui.ColorFilter.mode(
                  colour.withValues(alpha: 1),
                  ui.BlendMode.srcIn,
                ),
            );
            c.restore();
          }
          c.restore();
      }
    }
  }

  /// A plain badge, where the game has no picture of its own yet: an
  /// eight-sided plate with a stone in it.
  static void _badge(ui.Canvas c, ui.Rect to, ui.Paint paint, bool back) {
    ui.Path plate(double r, int n, double turn) {
      final path = ui.Path();
      for (var i = 0; i < n; i++) {
        final a = turn + i * 2 * math.pi / n;
        final x = to.center.dx + math.cos(a) * r;
        final y = to.center.dy + math.sin(a) * r;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      return path..close();
    }

    final r = to.width / 2;
    final filter = paint.colorFilter;
    ui.Paint of(int colour) => ui.Paint()
      ..color = ui.Color(colour).withValues(alpha: paint.color.a)
      ..colorFilter = filter;
    c
      ..drawPath(plate(r, 8, math.pi / 8), of(0xFF1C1420))
      ..drawPath(plate(r * 0.9, 8, math.pi / 8), of(0xFFC8A040))
      ..drawPath(plate(r * 0.72, 8, math.pi / 8), of(0xFFF0D870));
    if (back) return;
    c
      ..drawPath(plate(r * 0.46, 4, 0), of(0xFF1C1420))
      ..drawPath(plate(r * 0.38, 4, 0), of(0xFF3C9C8C))
      ..drawPath(plate(r * 0.18, 4, 0), of(0xFFB8F0E0));
  }
}
