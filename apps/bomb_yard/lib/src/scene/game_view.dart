/// A level being played, drawn from the creators' files.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/game.dart';
import '../sim/level.dart';
import 'board.dart';
import 'effects_view.dart';

/// The effects the game shows.
const gameEffects = [
  'blast_row_centre',
  'blast_row_arm',
  'blast_row_end',
  'blast_medium',
  'debris_wood',
  'item_pickup',
  'enemy_fade', //
  'interact_sparkle',
];

const _enemyKinds = ['slow', 'quick', 'hunter'];
const _pickups = {
  PowerUp.bomb: 'bomb',
  PowerUp.blast: 'pickBlast',
  PowerUp.speed: 'pickSpeed',
};

/// Someone with moves of their own.
class _Actor {
  _Actor(GltfModel m)
    : moves = Animator(m.animations),
      root = Node(children: [m.node]) {
    moves.play(doing);
  }
  final Node root;
  final Animator moves;
  String doing = 'idle';
  double facing = 0;

  void follow(Vector3 at, double wanted, String move, double dt) {
    root.position = at;
    // (Turned round the short way, quickly.)
    var by = (wanted - facing) % (2 * math.pi);
    if (by > math.pi) by -= 2 * math.pi;
    facing += by * math.min(1, dt * 16);
    root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), facing);
    if (move != doing) moves.play(doing = move, fade: 0.12);
    moves.update(dt);
  }
}

/// A piece of a crate in the air, then lying, then gone.
class _Shard {
  _Shard(this.node, this.speed, this.axis, this.spin);
  final Node node;
  final Vector3 speed, axis;
  final double spin;
  double time = 0;
}

class GameView {
  GameView._(this._board, this._files, this._effects, this._breaks);

  static Future<GameView> load(
    Future<Uint8List> Function(String path) file,
  ) async {
    final pieces = await file('pieces.glb');
    final files = {
      for (final k in [
        ..._enemyKinds, 'player', ..._pickups.values, //
      ])
        k: await file('$k.glb'),
    };
    final breaks = <String, List<Json>>{
      for (final b
          in (GlbFile.parse(pieces).extras['breakables'] as List).cast<Json>())
        if (b['pieces'] is List)
          (b['node']! as String)
              .replaceFirst('obj_', '')
              .replaceFirst(RegExp(r'\d+$'), ''): (b['pieces']! as List)
              .cast<Json>(),
    };
    return GameView._(
      await Board.load(await file('yard.glb'), pieces),
      files,
      await EffectsView.load(gameEffects, file),
      breaks,
    );
  }

  final Board _board;
  final Map<String, Uint8List> _files;
  final EffectsView _effects;
  final Map<String, List<Json>> _breaks;
  final scene = Scene();
  final camera = Camera(fov: 40);
  final _rng = math.Random(1);

  late Game game;
  late Node _level;
  late _Actor _player;
  final _enemies = <Enemy, _Actor>{};
  final _beaten = <(_Actor, double)>[];
  final _bombs = <Bomb, Node>{};
  final _things = <Spot, Node>{};
  final _shards = <_Shard>[];
  final _models = <String, Node>{};
  Node? _exit;
  double _lid = 0, _time = 0;

  Vector3 _at(double x, double z, [double y = 0]) => Vector3(
    x - (game.level.width - 1) / 2,
    y,
    z - (game.level.depth - 1) / 2,
  );
  Vector3 _on(Spot s, [double y = 0]) => _at(s.x + 0.0, s.z + 0.0, y);

  Future<GltfModel> _model(String kind) =>
      loadGltfModel(_files[kind]!, name: kind);

  /// Shows [g] from its start.
  Future<void> show(Game g) async {
    game = g;
    for (final c in [...scene.root.children]) {
      scene.root.children.remove(c);
    }
    _enemies.clear();
    _beaten.clear();
    _bombs.clear();
    _things.clear();
    _shards.clear();
    _exit = null;
    _lid = 0;
    if (_board.sky case final s?) scene.sky = s;
    for (final k in _pickups.values) {
      _models[k] ??= (await _model(k)).node;
    }
    _level = _board.build(g.level);
    _player = _Actor(await _model('player'));
    scene.root
      ..add(_level)
      ..add(_effects.root)
      ..add(_player.root);
    for (final e in g.enemies) {
      final a = _enemies[e] = _Actor(await _model(e.kind));
      scene.root.add(a.root);
    }
    advance(0);
  }

  /// The whole level in a picture [wide] times as wide as high, seen from
  /// high up, so that the blocks hide little; [top] and [bottom] of the
  /// picture's height are kept for what lies over it.
  void frame(double wide, {double top = 0, double bottom = 0}) {
    const pitch = 1.22; // 70 degrees down.
    final t = math.tan(camera.fov * math.pi / 360);
    final w = game.level.width + 2.4, d = game.level.depth + 2.2;
    final near = d / 2 * math.cos(pitch);
    final far = math.max(
      w / 2 / (t * wide) + near,
      d / 2 * math.sin(pitch) / (t * (1 - top - bottom)) + near,
    );
    // Aside along the picture's upright, to the middle of what is free.
    final aside = (bottom - top) * far * t;
    camera
      ..position = Vector3(
        0,
        far * math.sin(pitch) - aside * math.cos(pitch),
        far * math.cos(pitch) + aside * math.sin(pitch) + 0.2,
      )
      ..yaw = 0
      ..pitch = -pitch;
    _board.follow(camera);
  }

  /// Draws what the last step of the game did.
  void advance(double dt) {
    _time += dt;
    for (final e in game.events) {
      _happened(e);
    }
    final p = game.player;
    _player.follow(
      _at(p.x, p.z),
      p.facing,
      !p.up
          ? 'fallThrownBack'
          : game.state == State.won
          ? 'cheerFists'
          : p.moving
          ? 'run'
          : 'idle',
      dt,
    );
    // (Blinks while nothing can hurt.)
    _player.root.visible = p.safe <= 0 || (p.safe * 8).floor().isEven;
    for (final MapEntry(key: e, value: a) in _enemies.entries) {
      a.follow(_at(e.x, e.z), e.facing, e.moving ? 'walk' : 'idle', dt);
    }
    for (var i = _beaten.length - 1; i >= 0; i--) {
      final (a, t) = _beaten[i];
      a.follow(a.root.position, a.facing, 'ko', dt);
      if (t + dt > 1.3) {
        _effects.play('enemy_fade', a.root.position + Vector3(0, 0.4, 0));
        scene.root.children.remove(a.root);
        _beaten.removeAt(i);
      } else {
        _beaten[i] = (a, t + dt);
      }
    }
    _drawBombs();
    _drawThings();
    _drawExit(dt);
    _drawShards(dt);
    _effects.advance(dt, camera);
  }

  void _happened(Event e) {
    switch (e) {
      case Blast(:final at, :final reach):
        // One fire over all its squares, flat on the ground.
        _effects.play('blast_row_centre', _on(at, 0.06), flat: (1, 0));
        for (final (i, (dx, dz)) in const [
          (1, 0),
          (-1, 0),
          (0, 1),
          (0, -1),
        ].indexed) {
          for (var n = 1; n <= reach[i]; n++) {
            _effects.play(
              n < reach[i] ? 'blast_row_arm' : 'blast_row_end',
              _on((x: at.x + dx * n, z: at.z + dz * n), 0.06),
              flat: (dx, dz),
            );
          }
        }
      case CrateBroken(:final at, :final fromX, :final fromZ):
        final gone = _pieceAt(at);
        if (gone == null) break;
        _level.children.remove(gone);
        _throwPieces(Board.softTypeAt(game.level, at), at, fromX, fromZ);
        _effects.play('debris_wood', _on(at, 0.45));
      case CoreBroken(:final at, :final fromX, :final fromZ):
        // It stays, wrecked and dark.
        if (_pieceAt(at) case final core?) _board.setState(core, 'broken');
        _throwPieces('lbPowerCore', at, fromX, fromZ);
        _effects.play('blast_medium', _on(at, 0.8));
      case EnemyBeaten(:final enemy):
        if (_enemies.remove(enemy) case final a?) _beaten.add((a, 0));
      case Taken(:final at):
        _effects.play('item_pickup', _on(at, 0.8));
      case ExitOpened(:final at):
        _effects.play('interact_sparkle', _on(at, 0.5));
      case Lit() || PlayerDown():
        break;
    }
  }

  void _drawBombs() {
    for (final b in game.bombs) {
      final n = _bombs[b] ??= () {
        final n = copyOf(_models['bomb']!)..position = _on(b.at);
        scene.root.add(n);
        return n;
      }();
      // It swells and shrinks, faster at the end.
      final k = 1 + 0.07 * math.sin((3 - b.left) * (b.left < 1 ? 18 : 9));
      n.scale = Vector3(k, 2 - k, k);
    }
    _bombs.removeWhere((b, n) {
      if (game.bombs.contains(b)) return false;
      scene.root.children.remove(n);
      return true;
    });
  }

  void _drawThings() {
    for (final MapEntry(key: s, value: what) in game.lying.entries) {
      final n = _things[s] ??= () {
        final n = Node(children: [copyOf(_models[_pickups[what]]!)]);
        scene.root.add(n);
        return n;
      }();
      n
        ..position = _on(s, 0.25 + 0.08 * math.sin(_time * 3))
        ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), _time * 1.8);
    }
    _things.removeWhere((s, n) {
      if (game.lying.containsKey(s)) return false;
      scene.root.children.remove(n);
      return true;
    });
  }

  void _drawExit(double dt) {
    if (!game.exitFound) return;
    final n = _exit ??= () {
      final n = _board.piece('dwHatch', _on(game.level.exit));
      scene.root.add(n);
      return n;
    }();
    _lid = (_lid + (game.exitOpen ? dt * 2.5 : 0)).clamp(0.0, 1.0);
    nodeNamed(n, 'dwHatch1_lid')?.rotation = Quaternion.axisAngle(
      Vector3(1, 0, 0),
      _board.lidAngle * _lid,
    );
  }

  Node? _pieceAt(Spot at) =>
      _level.children.where((n) => n.name == _board.nameAt(at)).firstOrNull;

  /// The pieces a [type] breaks into, thrown the way the blast went.
  void _throwPieces(String type, Spot at, int fromX, int fromZ) {
    for (final p in _breaks[type] ?? const <Json>[]) {
      final made = _board.breakPiece(p['node']! as String);
      if (made == null) continue;
      final o = (p['at']! as List).cast<num>();
      final light = 4 / math.sqrt((p['mass']! as num).toDouble() + 2);
      double some(double most) => (_rng.nextDouble() * 2 - 1) * most;
      made
        ..visible = true
        ..position =
            _on(at) +
            Vector3(o[0].toDouble(), o[1].toDouble(), o[2].toDouble());
      scene.root.add(made);
      _shards.add(
        _Shard(
          made,
          Vector3(
            (fromX * 1.1 + o[0] * 1.6 + some(0.5)) * light,
            (1.5 + _rng.nextDouble() * 1.2) * light,
            (fromZ * 1.1 + o[2] * 1.6 + some(0.5)) * light,
          ),
          Vector3(some(1), some(1), some(1) + 0.01).normalized(),
          some(7),
        ),
      );
    }
  }

  void _drawShards(double dt) {
    for (final s in _shards) {
      s.time += dt;
      final n = s.node;
      if (n.position.y > 0.05 || s.speed.y > 0) {
        s.speed.y -= 9.8 * dt;
        n
          ..position = n.position + s.speed * dt
          ..rotation = Quaternion.axisAngle(s.axis, s.spin * dt) * n.rotation;
        if (n.position.y < 0.05) n.position.y = 0.05;
      }
      if (s.time > 0.9) {
        n.scale = Vector3.all(math.max(0.01, 1 - (s.time - 0.9) / 0.35));
      }
    }
    _shards.removeWhere((s) {
      if (s.time < 1.25) return false;
      scene.root.children.remove(s.node);
      return true;
    });
  }
}
