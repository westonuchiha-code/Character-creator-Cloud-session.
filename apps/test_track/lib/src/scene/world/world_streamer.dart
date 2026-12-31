/// A big world kept round the car: the tiles near it in full, those
/// farther off in their light version, the rest not at all, loaded
/// ahead of where it is going and dropped behind it; and the time of
/// day, by mixing two times' colours.
///
/// Every number that decides how much is loaded, how far ahead and how
/// much work a frame may do is in [WorldBudgets]. Nothing done in a
/// frame looks at more than the tiles within the far ring, so a frame
/// costs the same in a 2 km world as in a small one.
///
/// How a tile gets here:
///  1. [WorldStreamer.update] works out which tiles are wanted and
///     starts background jobs for the nearest ([prepareTile]): the file
///     is read, its ground, walls and meshes made ready and its colours
///     mixed for the hour, all off the UI thread.
///  2. Back on the UI thread the ground goes straight into the
///     [TiledWorld] (the car can drive on it before it is drawn), the
///     tile's pictures are taken from the [PictureCache] (read and
///     decoded off the UI thread, once however many tiles use them),
///     and its nodes are made, one tile a frame.
///  3. Its meshes go to the graphics card through the [Warmer], so many
///     vertices a frame. Until the last is there the tile's far version
///     stays in its place, so there is never a hole.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:engine3d/engine3d.dart';

import '../../exports/world_files.dart';
import '../../exports/world_source.dart';
import '../../world/tiled/day_clock.dart';
import '../../world/tiled/tiled_world.dart';
import 'picture_cache.dart';
import 'tile_prepare.dart';
import 'tile_view.dart';
import '../rail_breaks.dart' show RailPieces, sameMesh;
import 'tile_workers.dart';
import 'warmer.dart';

/// The budgets: change them here (or pass another set to
/// [WorldStreamer]). The defaults are sized for tiles of 100 m and the
/// stand-in world's heavy tiles (up to 700,000 vertices each).
class WorldBudgets {
  const WorldBudgets({
    this.nearRadius = 110,
    this.farRadius = 420,
    this.blockRadius = 1400,
    this.noFarRadius = 180,
    this.keepMargin = 30,
    this.leadSeconds = 3,
    this.holdSeconds = 0.4,
    this.tileJobs = 3,
    this.tableJobs = 2,
    this.buildsPerFrame = 1,
    this.meshVertices = 20000,
    this.uploadVertices = 60000,
    this.blendVertices = 40000,
    this.blendChecks = 600,
    this.blendSteps = 96,
    this.clearTriangles = unlimited,
    this.frameDraws = unlimited,
    this.clearStart = unlimited,
    this.clearStep = 150,
    this.drawDistance = 1500,
    this.fogNear = 0.55,
    this.fogFar = 1.0,
    this.cell = 50,
  });

  /// No limit, for the budgets that are switched off as they come.
  static const unlimited = 1 << 40;

  /// A tile is in full when it is within this of the car's way: the
  /// line from the car to where it will be in [leadSeconds], metres.
  final double nearRadius;

  /// A tile has its light version when it is within this of the car,
  /// metres.
  final double farRadius;

  /// A far block (one light file for 4 x 4 tiles) is loaded when it is
  /// within this of the car, metres; it is shown while it is farther
  /// than [farRadius] (nearer, its tiles show in its place).
  final double blockRadius;

  /// A tile that has no light version is kept in full within this of
  /// the car instead, metres (a world exported without far tiles: the
  /// fog closes in to this too).
  final double noFarRadius;

  /// A tile is dropped only once it is this much farther than the
  /// radius that brought it in (so a car weaving along an edge does not
  /// load and drop the same tiles), metres.
  final double keepMargin;

  /// How far ahead of the car tiles are loaded in full, as seconds at
  /// its speed now.
  final double leadSeconds;

  /// The car is held when the ground where it will be in this many
  /// seconds is not here yet.
  final double holdSeconds;

  /// Background jobs at once: tiles, and other times' colours.
  final int tileJobs, tableJobs;

  /// Tiles whose nodes are made in one frame.
  final int buildsPerFrame;

  /// The most vertices in one of a tile's joined meshes: the smallest
  /// piece that can be handed to the card or recoloured.
  final int meshVertices;

  /// Vertices handed to the graphics card in one frame (new tiles and
  /// recoloured meshes together).
  final int uploadVertices;

  /// Vertices recoloured for the time of day in one frame, and how many
  /// meshes are looked at for it.
  final int blendVertices, blendChecks;

  /// The steps between two times of day: colours are mixed again each
  /// time the clock passes one.
  final int blendSteps;

  /// Switched off as it comes ([unlimited]): the most see-through
  /// triangles (glass, wet shine, puddles, halos) drawn in one frame,
  /// the nearest pieces first, the rest left out. A guard for an
  /// engine3d whose see-through pieces cost a frame too much
  /// (EXPORT_ISSUES.md, 24): it costs looks, so it is only for a
  /// machine or a build that needs it.
  final int clearTriangles;

  /// Switched off as it comes too: the most draws a frame should
  /// take. How many runs the see-through triangles in view break into
  /// cannot be known beforehand, so the streamer is told what each
  /// frame took ([WorldStreamer.drew]) and gives the see-through pieces
  /// fewer triangles when it was more than this, and more again,
  /// [clearStep] a frame up to [clearTriangles], while it is well
  /// under. It starts at [clearStart].
  final int frameDraws;
  final int clearStart, clearStep;

  /// How far the camera draws, metres (the backdrop stands inside it).
  final double drawDistance;

  /// Where the fog starts and is full, as shares of [farRadius].
  final double fogNear, fogFar;

  /// The squares a tile's meshes are joined in, metres.
  final double cell;
}

/// A far block as the streamer keeps it.
class _Block {
  _Block(this.entry, this.index);
  final BlockEntry entry;

  /// Its place in the map's `blocks`.
  final int index;
  TileView? view;
  bool loading = false;

  /// Within the block distance (loaded), and within the far-tile
  /// distance (its tiles show in its place).
  bool want = false, near = false;

  /// It is what shows now, in place of all its tiles.
  bool shown = false;
  int seen = -1;
  double toCar = 0;
}

class _Cell {
  _Cell(this.entry);
  final TileEntry entry;
  TileView? far, full;
  bool loadingFar = false, loadingFull = false;
  bool wantFar = false, wantFull = false;

  /// Wanted in full for being near the car's way ([wantFull] is this,
  /// or [pulled]: wanted because a near tile needs it beside it).
  bool wantNear = false, pulled = false;

  /// The tiles round it (their keys) that reach over its square: what
  /// stands on a seam is whole in one tile only, with the ground under
  /// it, so this tile is not whole on screen without them.
  List<int> leans = const [];

  /// The far block that stands in for it, when one is kept.
  _Block? block;

  /// Its ground is in the driving world.
  bool ground = false;
  bool seen = false;
  double toCar = 0, toWay = 0;
}

/// What the streamer holds now and has done (for tests and the report).
class StreamStats {
  int fullTiles = 0, farTiles = 0, farBlocks = 0, grounds = 0;
  int vertices = 0, tables = 0;
  int pictures = 0, pictureHolders = 0;

  /// Since the start: tiles loaded and dropped, jobs run, and the times
  /// a tile's job took, milliseconds.
  int loads = 0, drops = 0, jobs = 0, tableLoads = 0;
  double jobMsTotal = 0, jobMsMost = 0;

  /// The longest each part of a frame's own work took, milliseconds:
  /// working out which tiles are wanted, making a tile's nodes, mixing
  /// colours; and the most vertices recoloured in one frame.
  double evaluateMsMost = 0, buildMsMost = 0, blendMsMost = 0;
  int blendVerticesMost = 0;

  void clearWork() {
    evaluateMsMost = buildMsMost = blendMsMost = 0;
    blendVerticesMost = 0;
  }

  @override
  String toString() =>
      '$fullTiles full, $farTiles far, $farBlocks far blocks, $grounds '
      'grounds, $vertices '
      'vertices, $tables colour tables, $pictures pictures '
      '($pictureHolders holders)';
}

class WorldStreamer {
  /// [gpu]: the scene is drawn by a graphics card (see [Warmer]).
  WorldStreamer(
    this.map,
    this.workers, {
    this.budgets = const WorldBudgets(),
    required bool gpu,
    double? hour,
  }) : world = TiledWorld(map),
       pictures = PictureCache(workers.files),
       clock = DayClock(map.hours, base: map.time, hour: hour),
       warmer = Warmer(gpu: gpu, budget: budgets.uploadVertices) {
    _tiles = root.add(Node(name: 'tiles'));
    root.add(warmer.root);
    _blend = clock.blend;
  }

  /// Opens the world whose map file is [mapFile] in [source]: reads the
  /// map and starts the background workers. Nothing is loaded yet
  /// ([settle]).
  static Future<WorldStreamer> open(
    WorldSource source,
    String mapFile, {
    WorldBudgets budgets = const WorldBudgets(),
    required bool gpu,
    double? hour,
  }) async {
    final (map, workers) = await (
      runInBackground(readWorldMap, (source, mapFile)),
      TileWorkers.start(source, mapFile, count: budgets.tileJobs + 1),
    ).wait;
    return WorldStreamer(map, workers, budgets: budgets, gpu: gpu, hour: hour);
  }

  final WorldMap map;
  final TileWorkers workers;
  final WorldBudgets budgets;

  /// The ground to drive on: the tiles in full that are here.
  final TiledWorld world;
  final PictureCache pictures;
  final DayClock clock;
  final Warmer warmer;

  /// What broken guardrails leave standing (null: the world has none).
  RailPieces? railPieces;

  /// Everything drawn: add it to the scene.
  final Node root = Node(name: 'world');
  late final Node _tiles;

  final _cells = HashMap<int, _Cell>();
  final _blocks = HashMap<BlockEntry, _Block>.identity();
  late final _tileIndex = <int, int>{
    for (final (i, t) in map.tiles.indexed) _key(t.column, t.row): i,
  };
  late final _blockIndex = Map<BlockEntry, int>.identity()
    ..addAll({for (final (i, b) in map.blocks.indexed) b: i});
  int _evaluation = 0;
  final _views = <TileView>[];
  TileView? _sky, _backdrop;
  bool _loadingParts = false;

  /// Prepared tiles with their pictures, waiting for their nodes.
  final _arrived = Queue<void Function()>();
  int _running = 0, _tableRunning = 0;
  final _tableQueue = <(TileView, String, String)>[];
  var _progress = Completer<void>();

  /// The first file that could not be read or was not what the format
  /// says (null: none). The car is held where its tile is missing.
  String? error;

  late DayBlend _blend;
  int _pair = 0;

  /// Some mesh's colours may be behind the clock; the pass over the
  /// meshes that mixes them again is at [_rollAt], and met a tile whose
  /// colours are still being read.
  bool _rollPending = false, _rollMissing = false;
  int _rollAt = 0;
  Vector3 _evaluatedAt = Vector3(double.nan, 0, 0);
  Vector3 _evaluatedLead = Vector3.zero();
  bool _dirty = true;
  bool _disposed = false;

  /// Since the start.
  final stats = StreamStats();

  /// How many frames the car was held for a tile not here yet.
  int holds = 0;

  /// Triangles the last [cull] left in, and the see-through ones among
  /// them.
  int shownTriangles = 0, shownClearTriangles = 0;

  /// See-through triangles in view left out for the budget
  /// ([WorldBudgets.clearTriangles]), added up over every frame.
  int clearLeftOut = 0;
  final _clearSeen = <TileMesh>[];

  /// See-through triangles a frame may show now (see
  /// [WorldBudgets.frameDraws]).
  late int _clearNow = math.min(budgets.clearStart, budgets.clearTriangles);

  /// The most draws a frame was said to take ([drew]), ever.
  int mostDraws = 0;

  /// After a frame was drawn: how many draws it took.
  void drew(int drawCalls) {
    if (drawCalls > mostDraws) mostDraws = drawCalls;
    final b = budgets;
    if (drawCalls > b.frameDraws) {
      // (Down at once, by as much as it was over and a little more.)
      _clearNow = (_clearNow * b.frameDraws / drawCalls * 0.8).floor();
    } else if (drawCalls < b.frameDraws * 0.6) {
      _clearNow = math.min(b.clearTriangles, _clearNow + b.clearStep);
    }
  }

  // ---------------------------------------------------------- the clock

  /// Where the clock stands between two times.
  DayBlend get blend => _blend;

  int get _step => (_blend.t * budgets.blendSteps).round();
  int get _stamp => _pair * 4096 + _step;
  int get _t256 => (_step * 256 / budgets.blendSteps).round();

  String get _baseKey => map.time;

  // ----------------------------------------------------------- loading

  int _key(int c, int r) => r * map.columns + c;

  double _toRect(TileEntry e, double x, double z) {
    final (x0, z0, x1, z1) = map.reachOf(e);
    final dx = math.max(0.0, math.max(x0 - x, x - x1));
    final dz = math.max(0.0, math.max(z0 - z, z - z1));
    return math.sqrt(dx * dx + dz * dz);
  }

  /// The keys of the other tiles that reach more than a hand's
  /// width over its square.
  List<int> _leansOn(TileEntry e) {
    final half = map.tileSize / 2 - 0.1;
    List<int>? out;
    for (final n in map.overCell(e.column, e.row)) {
      if (identical(n, e)) continue;
      final (x0, z0, x1, z1) = map.reachOf(n);
      if (x0 < e.atX + half &&
          x1 > e.atX - half &&
          z0 < e.atZ + half &&
          z1 > e.atZ - half) {
        (out ??= []).add(_key(n.column, n.row));
      }
    }
    return out ?? const [];
  }

  /// How far tile [e]'s square is from the line (x, z) to (lx, lz).
  double _toWay(TileEntry e, double x, double z, double lx, double lz) {
    // (As far as the tile reaches: its square, and what sticks out.)
    final (x0, z0, x1, z1) = map.reachOf(e);
    final mx = (x0 + x1) / 2, mz = (z0 + z1) / 2;
    final halfX = (x1 - x0) / 2, halfZ = (z1 - z0) / 2;
    // In the tile's own space: is the line through it, or how near
    // does it come to its corners, and its ends to its sides?
    final ax = x - mx, az = z - mz, bx = lx - mx, bz = lz - mz;
    double end(double px, double pz) {
      final dx = math.max(0.0, px.abs() - halfX);
      final dz = math.max(0.0, pz.abs() - halfZ);
      return dx * dx + dz * dz;
    }

    var best = math.min(end(ax, az), end(bx, bz));
    if (best == 0) return 0;
    final ex = bx - ax, ez = bz - az;
    final l2 = ex * ex + ez * ez;
    if (l2 < 1e-9) return math.sqrt(best);
    // (Does it cross the square? Clip it to the square's sides.)
    var t0 = 0.0, t1 = 1.0;
    bool clip(double p, double q) {
      if (p.abs() < 1e-12) return q >= 0;
      final r = q / p;
      if (p < 0) {
        if (r > t1) return false;
        if (r > t0) t0 = r;
      } else {
        if (r < t0) return false;
        if (r < t1) t1 = r;
      }
      return true;
    }

    if (clip(-ex, ax + halfX) &&
        clip(ex, halfX - ax) &&
        clip(-ez, az + halfZ) &&
        clip(ez, halfZ - az)) {
      return 0;
    }
    for (final cx in [-halfX, halfX]) {
      for (final cz in [-halfZ, halfZ]) {
        final t = (((cx - ax) * ex + (cz - az) * ez) / l2).clamp(0.0, 1.0);
        final dx = ax + ex * t - cx, dz = az + ez * t - cz;
        best = math.min(best, dx * dx + dz * dz);
      }
    }
    return math.sqrt(best);
  }

  /// Which tiles are wanted with the car at ([x], [z]) heading for
  /// ([lx], [lz]); drops those no longer kept and starts jobs.
  void _evaluate(double x, double z, double lx, double lz) {
    final b = budgets;
    _evaluation++;
    // The far blocks first: which are loaded, and which are near
    // enough that their tiles show in their place. (Found through the
    // squares of the map, a block's width apart: no list of the whole
    // world is gone through.)
    if (map.blocks.isNotEmpty) {
      final reach = b.blockRadius + b.keepMargin;
      final stride = map.blockStride;
      final bc0 = math.max(0, map.columnOf(x - reach));
      final bc1 = math.min(map.columns - 1, map.columnOf(x + reach));
      final br0 = math.max(0, map.rowOf(z - reach));
      final br1 = math.min(map.rows - 1, map.rowOf(z + reach));
      for (
        var r = br0;
        r <= br1;
        r = r >= br1 ? r + 1 : math.min(br1, r + stride)
      ) {
        for (
          var c = bc0;
          c <= bc1;
          c = c >= bc1 ? c + 1 : math.min(bc1, c + stride)
        ) {
          final entry = map.blockAt(c, r);
          if (entry == null) continue;
          final dx = math.max(0.0, math.max(entry.minX - x, x - entry.maxX));
          final dz = math.max(0.0, math.max(entry.minZ - z, z - entry.maxZ));
          final d = math.sqrt(dx * dx + dz * dz);
          var block = _blocks[entry];
          if (block == null && d <= b.blockRadius) {
            block = _blocks[entry] = _Block(entry, _blockIndex[entry]!);
          }
          if (block == null || block.seen == _evaluation) continue;
          block
            ..seen = _evaluation
            ..toCar = d;
          if (d <= b.blockRadius) {
            block.want = true;
          } else if (d > b.blockRadius + b.keepMargin) {
            block.want = false;
          }
          if (d <= b.farRadius) {
            block.near = true;
          } else if (d > b.farRadius + b.keepMargin) {
            block.near = false;
          }
        }
      }
      final gone = <BlockEntry>[];
      for (final block in _blocks.values) {
        if (block.seen != _evaluation) block.want = block.near = false;
        if (!block.want && block.view != null) {
          _retire(block.view!);
          block.view = null;
        }
        if (!block.want && !block.loading) gone.add(block.entry);
      }
      gone.forEach(_blocks.remove);
    }
    // (A near block's tiles all show, so the squares looked at reach a
    // block's width past the far ring; and as far again as a tile may
    // stick out over its square.)
    final reach =
        math.max(b.farRadius, b.noFarRadius) +
        b.keepMargin +
        math.max(map.blockSpan, map.overhang);
    final c0 = map.columnOf(math.min(x, lx) - reach);
    final c1 = map.columnOf(math.max(x, lx) + reach);
    final r0 = map.rowOf(math.min(z, lz) - reach);
    final r1 = map.rowOf(math.max(z, lz) + reach);
    for (final c in _cells.values) {
      c.seen = false;
    }
    for (var r = math.max(0, r0); r <= math.min(map.rows - 1, r1); r++) {
      for (var c = math.max(0, c0); c <= math.min(map.columns - 1, c1); c++) {
        final entry = map.tileAt(c, r);
        if (entry == null) continue;
        final toCar = _toRect(entry, x, z);
        final toWay = _toWay(entry, x, z, lx, lz);
        // (Under a far block: with the whole block, or not at all.)
        final blockEntry = map.blockAt(c, r);
        final block = blockEntry == null ? null : _blocks[blockEntry];
        final under = blockEntry != null;
        final wantFar = under ? (block?.near ?? false) : toCar <= b.farRadius;
        final wantFull = toWay <= b.nearRadius;
        final alone = entry.far == null;
        var cell = _cells[_key(c, r)];
        if (cell == null) {
          if (!wantFar && !wantFull && !(alone && toWay <= b.noFarRadius)) {
            continue;
          }
          cell = _cells[_key(c, r)] = _Cell(entry)..leans = _leansOn(entry);
        }
        cell
          ..seen = true
          ..toCar = toCar
          ..toWay = toWay;
        cell.block = block;
        if (wantFar) {
          cell.wantFar = true;
        } else if (under || toCar > b.farRadius + b.keepMargin) {
          cell.wantFar = false;
        }
        // (A tile with no light version: in full a good way round the
        // car instead, and as far round where it will be in
        // `leadSeconds`, so that it is there before the fog lets it be
        // seen.)
        if (wantFull || (alone && toWay <= b.noFarRadius)) {
          cell.wantNear = true;
        } else if (toWay > b.nearRadius + b.keepMargin &&
            !(alone && toWay <= b.noFarRadius + b.keepMargin)) {
          cell.wantNear = false;
        }
      }
    }
    // A tile wanted in full brings the tiles that reach over it.
    for (final cell in _cells.values) {
      cell.pulled = false;
      if (!cell.seen) cell.wantFar = cell.wantNear = false;
    }
    List<_Cell>? fresh;
    for (final cell in _cells.values) {
      if (!cell.wantNear) continue;
      for (final k in cell.leans) {
        var n = _cells[k];
        if (n == null) {
          final entry = map.tiles[_tileIndex[k]!];
          n = _Cell(entry)
            ..leans = _leansOn(entry)
            ..toCar = _toRect(entry, x, z)
            ..toWay = _toWay(entry, x, z, lx, lz);
          (fresh ??= []).add(n);
        }
        n.pulled = true;
      }
    }
    for (final n in fresh ?? const <_Cell>[]) {
      _cells[_key(n.entry.column, n.entry.row)] = n;
    }
    final gone = <int>[];
    for (final e in _cells.entries) {
      final cell = e.value;
      cell.wantFull = cell.wantNear || cell.pulled;
      if (!cell.wantFull && cell.full != null) _dropFull(cell);
      // (Its light version goes once the block that stands in for it
      // is on screen: never a hole between the two.)
      final cover = cell.block;
      if (!cell.wantFar &&
          cell.far != null &&
          (cover == null || !cover.want || (cover.view?.shown ?? false))) {
        _dropFar(cell);
      }
      if (!cell.wantFar &&
          !cell.wantFull &&
          cell.far == null &&
          cell.full == null &&
          !cell.loadingFar &&
          !cell.loadingFull) {
        gone.add(e.key);
      }
    }
    gone.forEach(_cells.remove);
    for (final v in _views) {
      v.distance = 0;
    }
    for (final cell in _cells.values) {
      cell.far?.distance = cell.toCar;
      cell.full?.distance = cell.toCar;
    }
    for (final block in _blocks.values) {
      block.view?.distance = block.toCar;
    }
    _schedule();
  }

  void _dropFull(_Cell cell) {
    final v = cell.full!;
    cell.full = null;
    if (cell.ground) {
      world.remove(cell.entry);
      cell.ground = false;
    }
    _retire(v);
  }

  void _dropFar(_Cell cell) {
    final v = cell.far!;
    cell.far = null;
    _retire(v);
  }

  void _retire(TileView v) {
    v.dead = true;
    _tiles.children.remove(v.root);
    _views.remove(v);
    // (The place in the pass over the meshes counts them all.)
    if (_rollPending) _rollAt = 0;
    pictures.letGo(v.pictureFiles);
    stats.drops++;
  }

  void _schedule() {
    if (_disposed || error != null) return;
    while (_running < budgets.tileJobs) {
      _Cell? best;
      var bestFull = false;
      var bestScore = double.infinity;
      for (final cell in _cells.values) {
        if (cell.wantFar &&
            cell.far == null &&
            !cell.loadingFar &&
            cell.entry.far != null) {
          // (Light and quick, and what keeps the view whole: first.)
          final score = cell.toCar - 1e7;
          if (score < bestScore) {
            best = cell;
            bestFull = false;
            bestScore = score;
          }
        }
        if (cell.wantFull && cell.full == null && !cell.loadingFull) {
          // (On the car's way first, the nearest of those first.)
          final score = cell.toWay * 1000 + cell.toCar;
          if (score < bestScore) {
            best = cell;
            bestFull = true;
            bestScore = score;
          }
        }
      }
      // (The far blocks: light and far off, after the tiles' light
      // versions and before the tiles in full.)
      _Block? block;
      for (final b in _blocks.values) {
        if (!b.want || b.view != null || b.loading) continue;
        final score = b.toCar - 5e6;
        if (score < bestScore) {
          block = b;
          bestScore = score;
        }
      }
      if (block != null) {
        _startBlock(block);
      } else if (best != null) {
        _start(best, bestFull);
      } else {
        return;
      }
    }
  }

  void _startBlock(_Block block) {
    final e = block.entry;
    block.loading = true;
    _running++;
    stats.jobs++;
    final stamp = _stamp;
    final fromKey = _blend.fromKey, toKey = _blend.toKey;
    workers
        .tile(
          TileRequest(
            block: block.index,
            fromKey: fromKey,
            toKey: toKey,
            blend: _t256 / 256,
            maxVertices: budgets.meshVertices,
          ),
        )
        .then(
          (p) async {
            _running--;
            _schedule();
            final files = TileView.picturesOf(p.model);
            final held = await pictures.hold(files);
            _arrived.add(() {
              block.loading = false;
              if (_disposed || !block.want) {
                pictures.letGo(files);
                return _changed();
              }
              final view = TileView(
                p,
                held,
                at: Vector3(e.atX, e.atY, e.atZ),
                stamp: fromKey == _blend.fromKey && toKey == _blend.toKey
                    ? stamp
                    : -1,
                far: true,
                times: {
                  for (final t in e.part.times.entries) t.key: t.value.file,
                },
              );
              block.view = view;
              view.distance = block.toCar;
              _add(view);
              stats.loads++;
            });
            _changed();
          },
          onError: (Object err) {
            _running--;
            block.loading = false;
            error ??= err is FormatException ? err.message : '$err';
            _changed();
          },
        );
  }

  void _start(_Cell cell, bool full) {
    final e = cell.entry;
    if (full) {
      cell.loadingFull = true;
    } else {
      cell.loadingFar = true;
    }
    final stamp = _stamp;
    final fromKey = _blend.fromKey, toKey = _blend.toKey;
    final clock = Stopwatch()..start();
    _running++;
    stats.jobs++;
    workers
        .tile(
          TileRequest(
            column: e.column,
            row: e.row,
            full: full,
            fromKey: fromKey,
            toKey: toKey,
            blend: _t256 / 256,
            cell: budgets.cell,
            maxVertices: budgets.meshVertices,
          ),
        )
        .then(
          (p) async {
            _running--;
            final ms = clock.elapsedMicroseconds / 1000;
            stats
              ..jobMsTotal += ms
              ..jobMsMost = math.max(stats.jobMsMost, ms);
            _schedule();
            bool wanted() =>
                !_disposed && (full ? cell.wantFull : cell.wantFar);
            void abandon() {
              if (full) {
                cell.loadingFull = false;
                if (cell.ground) {
                  world.remove(e);
                  cell.ground = false;
                }
              } else {
                cell.loadingFar = false;
              }
              _changed();
            }

            if (!wanted()) return abandon();
            // The ground first: the car may drive on it before it is drawn.
            if (full && p.area != null) {
              world.add(e, p.area!);
              cell.ground = true;
              _changed();
            }
            final files = TileView.picturesOf(p.model);
            final Map<String, Object> held;
            try {
              held = await pictures.hold(files);
            } on Object catch (err) {
              error ??= '${e.id}: a picture could not be read ($err)';
              return abandon();
            }
            if (!wanted()) {
              pictures.letGo(files);
              return abandon();
            }
            _arrived.add(() {
              if (!wanted()) {
                pictures.letGo(files);
                return abandon();
              }
              final view = TileView(
                p,
                held.cast(),
                at: Vector3(e.atX, e.atY, e.atZ),
                // (Mixed for another pair of times meanwhile: all again.)
                stamp: fromKey == _blend.fromKey && toKey == _blend.toKey
                    ? stamp
                    : -1,
                far: !full,
                times: {
                  for (final t in (full ? e.times : e.far!.times).entries)
                    t.key: t.value.file,
                },
              );
              if (full) {
                cell
                  ..full = view
                  ..loadingFull = false;
              } else {
                cell
                  ..far = view
                  ..loadingFar = false;
              }
              view.distance = cell.toCar;
              _add(view);
              stats.loads++;
            });
            _changed();
          },
          onError: (Object err) {
            _running--;
            error ??= err is FormatException ? err.message : '$err';
            if (full) {
              cell.loadingFull = false;
            } else {
              cell.loadingFar = false;
            }
            _changed();
          },
        );
  }

  /// A new view: into the scene (unseen), its meshes to the card.
  void _add(TileView view) {
    _views.add(view);
    _tiles.add(view.root);
    view.takingLight = _takingLight && !view.far;
    // (A tile that comes back: broken rails stay broken.)
    view.rails?.redo(world.rails, railPieces);
    view.warming = view.meshes.length;
    for (final m in view.meshes) {
      warmer.add(m.node.mesh!, m.node.material!, () => view.warming--);
    }
    _tables(view);
    _restartRoll();
  }

  /// The colours are to be gone over again, the nearest tiles first.
  void _restartRoll() {
    _rollPending = true;
    _rollMissing = false;
    _rollAt = 0;
    _views.sort((a, b) => a.distance.compareTo(b.distance));
  }

  void _changed() {
    _dirty = true;
    final p = _progress;
    _progress = Completer<void>();
    if (!p.isCompleted) p.complete();
  }

  /// The sky and the backdrop, once.
  void _loadParts() {
    if (_loadingParts) return;
    _loadingParts = true;
    Future<void> part(
      PartRef? ref,
      String id,
      void Function(TileView) done,
    ) async {
      if (ref == null) return;
      try {
        final p = await workers.tile(
          TileRequest(
            part: id,
            fromKey: _blend.fromKey,
            toKey: _blend.toKey,
            blend: _t256 / 256,
            maxVertices: budgets.meshVertices,
          ),
        );
        final files = TileView.picturesOf(p.model, from: ref.file);
        final held = await pictures.hold(files);
        if (_disposed) return pictures.letGo(files);
        final view = TileView(p, held, stamp: -1, from: ref.file);
        _add(view);
        done(view);
      } on Object catch (err) {
        error ??= err is FormatException ? err.message : '$id: $err';
      }
      _changed();
    }

    _running += 2;
    unawaited(
      part(map.sky, 'sky', (v) => _sky = v).whenComplete(() => _running--),
    );
    unawaited(
      part(
        map.backdrop,
        'backdrop',
        (v) => _backdrop = v,
      ).whenComplete(() => _running--),
    );
  }

  // ------------------------------------------------------- time of day

  /// The colours [view] needs for the two times now: read those it
  /// lacks, forget those of other times.
  void _tables(TileView view) {
    final from = _blend.fromKey, to = _blend.toKey;
    final times = view.times;
    for (final key in {from, to}) {
      if (view.tables.containsKey(key) || view.reading.contains(key)) continue;
      final file = times?[key];
      if (file == null) {
        // (No version of its own for that time: as its file is.)
        view.tables[key] = view.tables[_baseKey]!;
        continue;
      }
      view.reading.add(key);
      _tableQueue.add((view, key, file));
    }
    if (times != null) {
      view.tables.removeWhere((k, _) => k != from && k != to && k != _baseKey);
    }
    _pumpTables();
  }

  void _pumpTables() {
    while (_tableRunning < budgets.tableJobs && _tableQueue.isNotEmpty) {
      // (The nearest tile's first.)
      var best = 0;
      for (var i = 1; i < _tableQueue.length; i++) {
        if (_tableQueue[i].$1.distance < _tableQueue[best].$1.distance) {
          best = i;
        }
      }
      final (view, key, file) = _tableQueue.removeAt(best);
      if (view.dead) continue;
      _tableRunning++;
      stats.tableLoads++;
      workers
          .table(file, view.layout)
          .then(
            (lists) {
              _tableRunning--;
              view.reading.remove(key);
              if (!view.dead &&
                  (key == _blend.fromKey || key == _blend.toKey)) {
                final table = Uint32List.fromList(view.tables[_baseKey]!);
                for (final (at, colours) in lists) {
                  table.setRange(at, at + colours.length, colours);
                }
                view.tables[key] = table;
                _restartRoll();
              }
              _pumpTables();
              _changed();
            },
            onError: (Object err) {
              _tableRunning--;
              view.reading.remove(key);
              error ??= err is FormatException ? err.message : '$err';
              _pumpTables();
              _changed();
            },
          );
    }
  }

  /// Moves the clock on and, when it has passed a step, marks the
  /// colours to be mixed again.
  void _tick(double dt) {
    final before = _stamp;
    final was = _blend;
    clock.advance(dt);
    _blend = clock.blend;
    if (was.fromKey != _blend.fromKey || was.toKey != _blend.toKey) {
      _pair++;
      for (final v in _views) {
        _tables(v);
      }
    }
    if (_stamp != before) _restartRoll();
  }

  /// Mixes the colours of the meshes that are behind the clock: at most
  /// [WorldBudgets.blendVertices] ([all]: every one). A recoloured mesh
  /// is a new [Mesh] over the same lists (engine3d sends a mesh once,
  /// by what it is), handed to the card by the [Warmer] and swapped in
  /// when it is there.
  void _roll({bool all = false}) {
    if (!_rollPending) return;
    // (New tiles go to the card before recoloured ones.)
    if (!all && warmer.waiting > budgets.uploadVertices) return;
    final stamp = _stamp, t = _t256;
    final from = _blend.fromKey, to = _blend.toKey;
    var vertices = 0, checks = 0;
    var view = 0, mesh = _rollAt;
    // (Where the last frame stopped: `_rollAt` counts meshes over all
    // the views, the nearest first.)
    while (view < _views.length && mesh >= _views[view].meshes.length) {
      mesh -= _views[view].meshes.length;
      view++;
    }
    if (view >= _views.length) {
      view = 0;
      mesh = 0;
      _rollAt = 0;
      _rollMissing = false;
    }
    while (view < _views.length) {
      final v = _views[view];
      final a = v.tables[from], b = v.tables[to];
      if (a == null || b == null) {
        // (Its colours for these times are still being read.)
        _rollMissing = true;
        _rollAt += v.meshes.length - mesh;
        view++;
        mesh = 0;
        continue;
      }
      while (mesh < v.meshes.length) {
        // (Before it is counted as done: the next frame starts at it.)
        if (!all && ++checks > budgets.blendChecks) return;
        final m = v.meshes[mesh];
        mesh++;
        _rollAt++;
        final ids = m.ids;
        if (ids == null || m.stamp == stamp) continue;
        m.stamp = stamp;
        final old = m.node.mesh!;
        if (fillColours(old.colors!, ids, a, b, t)) {
          final next = Mesh(
            positions: old.positions,
            normals: old.normals,
            uvs: old.uvs,
            indices: old.indices,
            colors: old.colors,
            sortOffsets: old.sortOffsets,
          );
          if (all || !v.shown) {
            // (Not on the card yet, or nobody is looking.)
            m.node.mesh = next;
          } else {
            final cuts = v.rails?.cuts[m.node];
            warmer.add(next, m.node.material!, () {
              // (Recoloured again meanwhile: the newer one wins.)
              if (m.stamp != stamp) return;
              // (A rail broke meanwhile: what went to the card has it.)
              m.node.mesh = v.rails?.cuts[m.node] == cuts
                  ? next
                  : sameMesh(next);
            });
          }
          vertices += ids.length;
          if (vertices > stats.blendVerticesMost) {
            stats.blendVerticesMost = vertices;
          }
          if (!all && vertices >= budgets.blendVertices) return;
        }
      }
      view++;
      mesh = 0;
    }
    // Once round: anything still behind is waiting for its colours.
    _rollAt = 0;
    _rollPending = _rollMissing;
    _rollMissing = false;
  }

  // ------------------------------------------------------- each frame

  /// Whether the car at ([x], [z]) moving ([vx], [vz]) metres a second
  /// has its ground: where it is and where it will be in
  /// [WorldBudgets.holdSeconds]. False: hold it (and [holds] counts).
  bool groundReady(double x, double z, double vx, double vz) {
    final h = budgets.holdSeconds;
    final ok = world.ready(x, z) && world.ready(x + vx * h, z + vz * h);
    if (!ok) holds++;
    return ok;
  }

  final _watch = Stopwatch()..start();

  /// One frame: the clock moves [dt] seconds on, and tiles are loaded
  /// and dropped for a car at ([x], [z]) moving ([vx], [vz]) metres a
  /// second.
  void update(double dt, double x, double z, double vx, double vz) {
    if (_disposed) return;
    _tick(dt);
    _loadParts();
    final lx = x + vx * budgets.leadSeconds, lz = z + vz * budgets.leadSeconds;
    // (Looked at again every few metres: an eighth of a tile at most.)
    // (Or when where it is heading has moved: a car held at a tile's
    // edge still turns and gathers speed.)
    final step = math.min(4.0, map.tileSize / 8);
    final moved =
        (x - _evaluatedAt.x).abs() + (z - _evaluatedAt.z).abs() > step ||
        (lx - _evaluatedLead.x).abs() + (lz - _evaluatedLead.z).abs() > step ||
        _evaluatedAt.x.isNaN;
    final watch = _watch..reset();
    if (moved || _dirty) {
      _evaluatedAt = Vector3(x, 0, z);
      _evaluatedLead = Vector3(lx, 0, lz);
      _dirty = false;
      _evaluate(x, z, lx, lz);
    }
    final evaluated = watch.elapsedMicroseconds / 1000;
    for (var i = 0; i < budgets.buildsPerFrame && _arrived.isNotEmpty; i++) {
      _arrived.removeFirst()();
    }
    final built = watch.elapsedMicroseconds / 1000;
    _roll();
    final rolled = watch.elapsedMicroseconds / 1000;
    stats
      ..evaluateMsMost = math.max(stats.evaluateMsMost, evaluated)
      ..buildMsMost = math.max(stats.buildMsMost, built - evaluated)
      ..blendMsMost = math.max(stats.blendMsMost, rolled - built);
  }

  /// The second half of a frame, before it is drawn: the next meshes
  /// go to the card, the sky is put round [camera], [scene]'s sky and
  /// fog take the hour's colours, and what the camera cannot see in a
  /// view [aspect] times as wide as high is hidden.
  void show(Scene scene, Camera camera, double aspect) {
    if (_disposed) return;
    warmer.frame(camera);
    _lightScene(scene);
    _placeSky(camera);
    cull(camera, aspect);
  }

  bool _takingLight = false;

  /// Whether lamps light the tiles in full round the car (the far
  /// versions are out of any lamp's reach).
  set takingLight(bool on) {
    if (on == _takingLight) return;
    _takingLight = on;
    for (final v in _views) {
      if (!v.far) v.takingLight = on;
    }
  }

  /// How far there is anything to see: the far ring, or as far as
  /// tiles are kept in full when the world has no light versions.
  double get _seen => map.blocks.isNotEmpty
      ? budgets.blockRadius
      : (map.hasFarTiles ? budgets.farRadius : budgets.noFarRadius);

  void _lightScene(Scene scene) {
    final b = _blend;
    final sky = b.colour((l) => l.sky, 0xFF8CC0EC);
    scene
      ..sky = sky
      ..skyHorizon = b.colour((l) => l.horizon, sky)
      ..fogColor = b.colour((l) => l.fog, sky)
      ..fogNear = _seen * budgets.fogNear
      ..fogFar = _seen * budgets.fogFar;
  }

  void _placeSky(Camera camera) {
    final sky = _sky;
    if (sky == null) return;
    final things = sky.extras['skyThings'];
    final radius = things is Map
        ? (things['radius'] as num?)?.toDouble()
        : null;
    sky.root
      ..position = camera.position.clone()
      ..scale = Vector3.all(
        radius == null || radius <= 0 ? 1 : budgets.drawDistance * 0.9 / radius,
      );
    // The sun and the moon, turned between the two times' places.
    final t = _blend.t;
    for (final e in sky.moverNodes.entries) {
      final places = sky.movers[e.key]!;
      final a = places[_blend.fromKey] ?? places[_baseKey];
      final b = places[_blend.toKey] ?? places[_baseKey];
      if (a == null || b == null) continue;
      double mix(int i) => a[i] + (b[i] - a[i]) * t;
      // (The short way round.)
      final dot = a[3] * b[3] + a[4] * b[4] + a[5] * b[5] + a[6] * b[6];
      final s = dot < 0 ? -1.0 : 1.0;
      e.value
        ..position = Vector3(mix(0), mix(1), mix(2))
        ..rotation = (Quaternion(
          a[3] + (b[3] * s - a[3]) * t,
          a[4] + (b[4] * s - a[4]) * t,
          a[5] + (b[5] * s - a[5]) * t,
          a[6] + (b[6] * s - a[6]) * t,
        )..normalize())
        ..scale = Vector3(mix(7), mix(8), mix(9));
    }
  }

  /// Shows the tiles and the pieces of them [camera] can see, with the
  /// lights as the hour has them, and hides the rest. A tile in full
  /// stands in for its far version once all of it is on the card.
  /// Whether [cell]'s tile is on screen in full: all of it is on the
  /// card, and so is every tile that reaches over it (near the car;
  /// a tile only here for its neighbour's sake shows as it comes).
  bool _up(_Cell cell) {
    final full = cell.full;
    if (full == null || !full.shown) return false;
    if (!cell.wantNear) return true;
    for (final k in cell.leans) {
      if (!(_cells[k]?.full?.shown ?? false)) return false;
    }
    return true;
  }

  void cull(Camera camera, double aspect) {
    final f = camera.forward;
    final right = Vector3(math.cos(camera.yaw), 0, -math.sin(camera.yaw));
    final up = right.cross(f);
    final tv = math.tan(camera.fov * math.pi / 360) * 1.02;
    final th = tv * aspect;
    final planes = [
      f,
      f * th + right,
      f * th - right,
      f * tv + up,
      f * tv - up,
    ];
    final eye = camera.position;
    bool seen(List<double> b) {
      for (final p in planes) {
        final x = (p.x > 0 ? b[3] : b[0]) - eye.x;
        final y = (p.y > 0 ? b[4] : b[1]) - eye.y;
        final z = (p.z > 0 ? b[5] : b[2]) - eye.z;
        if (p.x * x + p.y * y + p.z * z < 0) return false;
      }
      return true;
    }

    final lights = _blend.lightsOn ? 1 : 2;
    var triangles = 0;
    final clear = _clearSeen..clear();
    void tile(TileView v, bool show) {
      final visible = show && v.shown && seen(v.box);
      v.root.visible = visible;
      if (!visible) return;
      for (final m in v.meshes) {
        final s = (m.group == 0 || m.group == lights) && seen(m.box);
        m.node.visible = s;
        if (!s) continue;
        triangles += m.triangles;
        if (m.clear) {
          // (How far its box is from the eye.)
          final b = m.box;
          final dx = math.max(0.0, math.max(b[0] - eye.x, eye.x - b[3]));
          final dy = math.max(0.0, math.max(b[1] - eye.y, eye.y - b[4]));
          final dz = math.max(0.0, math.max(b[2] - eye.z, eye.z - b[5]));
          m.toEye = dx * dx + dy * dy + dz * dz;
          clear.add(m);
        }
      }
    }

    // A far block shows until every tile it stands in for can show
    // itself; then they all change over at once (never both: the
    // block's land lies a little over or under theirs).
    for (final block in _blocks.values) {
      final view = block.view;
      if (view == null) continue;
      var covered = block.near;
      if (covered) {
        for (final t in block.entry.entries) {
          final cell = _cells[_key(t.column, t.row)];
          if (cell == null || !(_up(cell) || (cell.far?.shown ?? false))) {
            covered = false;
            break;
          }
        }
      }
      tile(view, !covered);
      block.shown = view.shown && !covered;
    }
    for (final cell in _cells.values) {
      final full = cell.full, far = cell.far;
      final whole = _up(cell), mine = !(cell.block?.shown ?? false);
      if (full != null) tile(full, mine && whole);
      if (far != null) tile(far, mine && !whole);
    }
    for (final v in [_sky, _backdrop]) {
      if (v == null) continue;
      v.root.visible = v.shown;
      for (final m in v.meshes) {
        m.node.visible = m.group == 0 || m.group == lights;
        triangles += m.triangles;
      }
    }
    // The see-through pieces: the nearest, up to the budget.
    var seeThrough = 0;
    if (clear.isNotEmpty) {
      clear.sort((a, b) => a.toEye.compareTo(b.toEye));
      for (final m in clear) {
        final n = m.triangles;
        if (seeThrough > 0 && seeThrough + n > _clearNow) {
          m.node.visible = false;
          triangles -= n;
          clearLeftOut += n;
        } else {
          seeThrough += n;
        }
      }
    }
    shownClearTriangles = seeThrough;
    shownTriangles = triangles;
  }

  // ------------------------------------------------------ whole loads

  /// Whether everything wanted is here and shown.
  bool get settled {
    if (error != null) return true;
    if (_running > 0 || _tableRunning > 0) return false;
    if (_arrived.isNotEmpty || _tableQueue.isNotEmpty || !warmer.idle) {
      return false;
    }
    for (final c in _cells.values) {
      if (c.loadingFar || c.loadingFull) return false;
      if (c.wantFull && c.full == null) return false;
      if (c.wantFar && c.far == null && c.entry.far != null) return false;
    }
    for (final b in _blocks.values) {
      if (b.loading || (b.want && b.view == null)) return false;
    }
    return !_rollPending;
  }

  /// Loads everything wanted with the car standing at ([x], [z]) and
  /// shows it, as fast as it comes and without the frame budgets: the
  /// first load, behind a loading screen.
  Future<void> settle(double x, double z) async {
    while (!_disposed) {
      update(0, x, z, 0, 0);
      while (_arrived.isNotEmpty) {
        _arrived.removeFirst()();
      }
      warmer.flush();
      _roll(all: true);
      if (settled) return;
      await _progress.future;
    }
  }

  /// Waits for the work under way (jobs, pictures) to come in; frames
  /// go on meanwhile. For tests.
  Future<void> get progress => _progress.future;

  /// What is held now.
  StreamStats measure() {
    var full = 0, far = 0, vertices = 0, tables = 0;
    for (final c in _cells.values) {
      if (c.full != null) full++;
      if (c.far != null) far++;
    }
    for (final v in _views) {
      vertices += v.vertices;
      tables += v.tables.values.toSet().length;
    }
    return stats
      ..fullTiles = full
      ..farTiles = far
      ..farBlocks = _blocks.values.where((b) => b.view != null).length
      ..grounds = world.loaded
      ..vertices = vertices
      ..tables = tables
      ..pictures = pictures.live
      ..pictureHolders = pictures.holders;
  }

  /// How many squares of the map are being looked after (wanted, here
  /// or on their way): bounded by the far ring, whatever the map's size.
  int get cells => _cells.length;

  /// Every tile here with its views (for tests).
  /// (`up`: its tile in full is the one on screen.)
  Iterable<({TileEntry entry, TileView? full, TileView? far, bool up})>
  get held => [
    for (final c in _cells.values)
      (entry: c.entry, full: c.full, far: c.far, up: _up(c)),
  ];

  /// The ids of the tiles here in full and in their far version.
  List<String> get fullIds => [
    for (final c in _cells.values)
      if (c.full != null) c.entry.id,
  ]..sort();
  List<String> get farIds => [
    for (final c in _cells.values)
      if (c.far != null) c.entry.id,
  ]..sort();

  /// A tile's view (for tests): in full, or its far version.
  TileView? viewOf(String id, {bool far = false}) {
    for (final c in _cells.values) {
      if (c.entry.id == id) return far ? c.far : c.full;
    }
    return null;
  }

  /// Whether something is drawn where the tile at [column], [row]
  /// stands: the tile in full, its light version, or the far block that
  /// stands in for it.
  bool covered(int column, int row) {
    final cell = _cells[_key(column, row)];
    if (cell != null && (_up(cell) || (cell.far?.shown ?? false))) {
      return true;
    }
    final block = map.blockAt(column, row);
    return block != null && (_blocks[block]?.view?.shown ?? false);
  }

  /// The far blocks here, by id, each with whether it is on screen
  /// after the last [cull].
  Map<String, bool> get blockIds => {
    for (final b in _blocks.values)
      if (b.view != null) b.entry.id: b.view!.root.visible,
  };

  /// The views of the far blocks here (for tests).
  Iterable<TileView> get blockViews => [
    for (final b in _blocks.values) ?b.view,
  ];

  TileView? get skyView => _sky;
  TileView? get backdropView => _backdrop;

  /// Leaves the world: everything is let go.
  void dispose() {
    _disposed = true;
    for (final v in _views) {
      v.dead = true;
    }
    _views.clear();
    _cells.clear();
    _blocks.clear();
    _arrived.clear();
    _tiles.children.clear();
    pictures.dispose();
    workers.close();
    if (!_progress.isCompleted) _progress.complete();
  }
}

/// Reads a world's map file (a background job: [job] is where and its
/// name).
Future<WorldMap> readWorldMap((WorldSource source, String file) job) async {
  final (source, file) = job;
  final List<int> bytes;
  try {
    bytes = await source.read(file);
  } on Object catch (e) {
    throw FormatException('$file: cannot be read ($e)');
  }
  return WorldMap.parse(utf8.decode(bytes, allowMalformed: true), file: file);
}
