s=open('lib/src/scene/world/world_streamer.dart').read()
def rep(old,new):
    global s
    assert s.count(old)>=1, old
    s=s.replace(old,new,1)
rep("""class _Cell {""","""/// A far block as the streamer keeps it.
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
  int seen = -1;
  double toCar = 0;
}

class _Cell {""")
rep("""    this.farRadius = 420,""","""    this.farRadius = 420,
    this.blockRadius = 1400,""")
rep("""  /// A tile that has no light version is kept""","""  /// A far block (one light file for 4 x 4 tiles) is loaded when it is
  /// within this of the car, metres; it is shown while it is farther
  /// than [farRadius] (nearer, its tiles show in its place).
  final double blockRadius;

  /// A tile that has no light version is kept""")
rep("""  final _cells = HashMap<int, _Cell>();""","""  final _cells = HashMap<int, _Cell>();
  final _blocks = HashMap<BlockEntry, _Block>.identity();
  late final _blockIndex = Map<BlockEntry, int>.identity()
    ..addAll({for (final (i, b) in map.blocks.indexed) b: i});
  int _evaluation = 0;""")
rep("""    final b = budgets;
    final reach = b.farRadius + b.keepMargin;
    final c0 = map.columnOf(math.min(x, lx) - reach);""","""    final b = budgets;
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
      for (var r = br0; r <= br1; r = r >= br1 ? r + 1 : math.min(br1, r + stride)) {
        for (var c = bc0; c <= bc1; c = c >= bc1 ? c + 1 : math.min(bc1, c + stride)) {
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
    // block's width past the far ring.)
    final reach = b.farRadius + b.keepMargin + map.blockSpan;
    final c0 = map.columnOf(math.min(x, lx) - reach);""")
rep("""        final wantFar = toCar <= b.farRadius;
        final wantFull = toWay <= b.nearRadius;""","""        // (Under a far block: with the whole block, or not at all.)
        final blockEntry = map.blockAt(c, r);
        final block = blockEntry == null ? null : _blocks[blockEntry];
        final under = blockEntry != null;
        final wantFar = under ? (block?.near ?? false) : toCar <= b.farRadius;
        final wantFull = toWay <= b.nearRadius;""")
rep("""        if (wantFar) {
          cell.wantFar = true;
        } else if (toCar > b.farRadius + b.keepMargin) {
          cell.wantFar = false;
        }""","""        cell.block = block;
        if (wantFar) {
          cell.wantFar = true;
        } else if (under || toCar > b.farRadius + b.keepMargin) {
          cell.wantFar = false;
        }""")
rep("""      if (!cell.wantFar && cell.far != null) _dropFar(cell);""","""      // (Its light version goes once the block that stands in for it
      // is on screen: never a hole between the two.)
      final cover = cell.block;
      if (!cell.wantFar &&
          cell.far != null &&
          (cover == null || !cover.want || (cover.view?.shown ?? false))) {
        _dropFar(cell);
      }""")
rep("""  /// Its ground is in the driving world.
  bool ground = false;""","""  /// The far block that stands in for it, when one is kept.
  _Block? block;

  /// Its ground is in the driving world.
  bool ground = false;""")
rep("""    for (final cell in _cells.values) {
      cell.far?.distance = cell.toCar;
      cell.full?.distance = cell.toCar;
    }
    _schedule();""","""    for (final cell in _cells.values) {
      cell.far?.distance = cell.toCar;
      cell.full?.distance = cell.toCar;
    }
    for (final block in _blocks.values) {
      block.view?.distance = block.toCar;
    }
    _schedule();""")
rep("""      if (best == null) return;
      _start(best, bestFull);
    }
  }
""","""      // (The far blocks: light and far off, after the tiles' light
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
""")
rep("""    for (final v in [_sky, _backdrop]) {
      if (v == null) continue;
      v.root.visible = v.shown;""","""    // A far block shows until every tile it stands in for is on screen
    // itself.
    for (final block in _blocks.values) {
      final view = block.view;
      if (view == null) continue;
      var covered = block.near;
      if (covered) {
        for (final t in block.entry.entries) {
          final cell = _cells[_key(t.column, t.row)];
          if (cell == null ||
              !((cell.full?.shown ?? false) || (cell.far?.shown ?? false))) {
            covered = false;
            break;
          }
        }
      }
      tile(view, !covered);
    }
    for (final v in [_sky, _backdrop]) {
      if (v == null) continue;
      v.root.visible = v.shown;""")
rep("""      if (c.wantFar && c.far == null && c.entry.far != null) return false;
    }""","""      if (c.wantFar && c.far == null && c.entry.far != null) return false;
    }
    for (final b in _blocks.values) {
      if (b.loading || (b.want && b.view == null)) return false;
    }""")
rep("""  double get _seen => map.hasFarTiles ? budgets.farRadius : budgets.noFarRadius;""","""  double get _seen => map.blocks.isNotEmpty
      ? budgets.blockRadius
      : (map.hasFarTiles ? budgets.farRadius : budgets.noFarRadius);""")
rep("""  int fullTiles = 0, farTiles = 0, grounds = 0;""","""  int fullTiles = 0, farTiles = 0, farBlocks = 0, grounds = 0;""")
rep("""      '$fullTiles full, $farTiles far, $grounds grounds, $vertices '""","""      '$fullTiles full, $farTiles far, $farBlocks far blocks, $grounds '
      'grounds, $vertices '""")
rep("""      ..farTiles = far""","""      ..farTiles = far
      ..farBlocks = _blocks.values.where((b) => b.view != null).length""")
rep("""  TileView? get skyView => _sky;""","""  /// The far blocks here, by id, each with whether it is on screen
  /// after the last [cull].
  Map<String, bool> get blockIds => {
    for (final b in _blocks.values)
      if (b.view != null) b.entry.id: b.view!.root.visible,
  };

  /// The views of the far blocks here (for tests).
  Iterable<TileView> get blockViews => [
    for (final b in _blocks.values) ?b.view,
  ];

  TileView? get skyView => _sky;""")
rep("""    _cells.clear();
    _arrived.clear();""","""    _cells.clear();
    _blocks.clear();
    _arrived.clear();""")
open('lib/src/scene/world/world_streamer.dart','w').write(s)
