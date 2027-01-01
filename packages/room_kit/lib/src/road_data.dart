/// What a game reads of an area's roads (streets.dart): the .glb's file
/// extras `roads` (apps/character_creator/EXPORTS.md "Roads and
/// traffic"). For each street: its speed class, its middle line, its
/// pieces, every lane's middle line in the way its traffic drives (with
/// where a lane opens or merges away), and its two ends: where it is,
/// which way it leaves, its lanes across, and whether it joins another
/// street there or is open (where a road in another area can be joined
/// on: same lanes and lane width, the end's position and way matched).
library;

import 'dart:math' as math;

import 'design.dart';
import 'road_bank.dart';
import 'road_lead.dart' show joinRuns;
import 'road_stunts.dart' show rampGravity;

List<double> _p3(double x, double y, double z) => [
  round4(x),
  round4(y),
  round4(z),
];

/// The yaw of a way [fx], [fz] (degrees about +Y, 0 along +Z).
double _yaw(double fx, double fz) =>
    round4((math.atan2(fx, fz) * 180 / math.pi + 360) % 360);

/// The comfortable speed round a curve of [radius] metres (km/h): what
/// traffic slows to (a quarter of g sideways).
int curveKmh(double radius) => (3.6 * math.sqrt(9.81 * radius * 0.25)).round();

/// How far apart the points along a road's lines are (metres).
const roadDataSpacing = 2.0;

/// What a game needs of [d]'s streets (see the library comment).
List<Map<String, Object?>> streetGameData(RoomDesign d) {
  if (!d.outdoor || d.streets.isEmpty) return const [];
  final net = streetNetOf(d);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double y(double x, double z) =>
      landAtGrid(d, (x + hw) / RoomDesign.cell, (z + hd) / RoomDesign.cell) +
      streetLift;
  final out = <Map<String, Object?>>[];
  for (var i = 0; i < net.streets.length; i++) {
    final st = net.streets[i];
    final len = net.length(i);
    final lw = st.laneWidth;
    final speed = st.speedClass;
    // (Stations along it: every 2 m and its very end.)
    final ss = <double>[
      for (var s = 0.0; s < len - 0.25; s += roadDataSpacing) s,
      len,
    ];
    // (On a bridge its deck's height; else the land's under it.)
    List<double> point(double s, double o) {
      final (x, z, fx, fz) = net.frameAt(i, s);
      final px = x - fz * o, pz = z + fx * o;
      return _p3(
        px,
        net.isOffLand(i, s) ? streetSurfaceAt(d, net, i, s, o) : y(px, pz),
        pz,
      );
    }

    // Lanes: each run of each lane, in the way its traffic drives.
    final lanes = <Map<String, Object?>>[];
    final most = <String, int>{};
    for (final l in st.pieceLanes) {
      most['forward'] = math.max(most['forward'] ?? 0, l.forward.round());
      most['backward'] = math.max(most['backward'] ?? 0, l.backward.round());
    }
    // (Which side of the line each way is on.)
    final fwdRight = st.drive == DriveSide.right;
    for (final dir in const ['forward', 'backward']) {
      final right = (dir == 'forward') == fwdRight;
      final sign = right ? 1.0 : -1.0;
      for (var j = 0; j < most[dir]!; j++) {
        // (Its width and middle at s; 0 wide: not there.)
        (double, double) laneAt(double s) {
          final l = net.lanesAt(i, s);
          final n = dir == 'forward' ? l.forward : l.backward;
          final w = (n - j).clamp(0.0, 1.0) * lw;
          final sc = st.section(l);
          final inner = sc.divide + sign * (l.median / 2 + j * lw);
          final mid = inner + sign * w / 2;
          // (A slip road's taper: its lanes as narrow as it is, out from
          // its street's edge.)
          final f = net.slipGrown(i, s);
          if (f >= 1) return (w, mid);
          final edge = net.slipSide(i) > 0 ? sc.right : -sc.left;
          return (w * f, edge + (mid - edge) * f);
        }

        // Its runs along the street (where it is over 5 cm wide).
        final runs = <List<double>>[];
        var was = false;
        for (final s in ss) {
          // (A slip road's lanes run from its very start, where they
          // leave or join its street's lane.)
          final on =
              laneAt(s).$1 > 0.05 ||
              (net.slipOf(i) >= 0 && s < net.slipTaperOf(i));
          if (on && !was) runs.add([]);
          if (on) runs.last.add(s);
          was = on;
        }
        for (final (r, run) in runs.indexed) {
          final ordered = dir == 'forward' ? run : run.reversed.toList();
          final id =
              '${st.id}_${dir[0]}$j${runs.length > 1 ? '_${r + 1}' : ''}';
          // (How it begins and ends as driven: at the road's end, or
          // opening from / merging into the lane inside it.)
          String how(double s) {
            if (s <= 0.01 || s >= len - 0.01) return 'roadEnd';
            return 'taper';
          }

          final first = ordered.first, last = ordered.last;
          // (Where it is its full width: where traffic may drive in it
          // and cars may be put; in a taper it is narrower than a car.)
          final full = [
            for (final s in run)
              if (laneAt(s).$1 >= lw * 0.99) s,
          ];
          final inside = '${st.id}_${dir[0]}${j - 1}';
          lanes.add({
            'id': id,
            'street': st.id,
            'direction': dir,
            'index': j,
            'from': round4(run.first),
            'to': round4(run.last),
            'speedKmh': speed.kmh,
            'width': round4(lw),
            'begins': how(first),
            if (how(first) == 'taper' && j > 0) 'opensFrom': inside,
            'ends': how(last),
            if (how(last) == 'taper' && j > 0) 'mergesInto': inside,
            's': [for (final s in ordered) round4(s)],
            'points': [for (final s in ordered) point(s, laneAt(s).$2)],
            'widths': [for (final s in ordered) round4(laneAt(s).$1)],
            // (Round a ring: on from its last point to its first.)
            if (net.loop(i)) 'loop': true,
            'full': full.isEmpty
                ? null
                : [round4(full.first), round4(full.last)],
            // (Where a whole car stands in it: clear of the road's ends
            // and the area's edge.)
            'cars': full.isEmpty
                ? null
                : _carsIn(d, net, i, full.first, full.last, laneAt),
          });
        }
      }
    }

    // The ends: where each is, which way it leaves the road, its lanes.
    final heightGaps = <Map<String, Object?>>[];
    Map<String, Object?> end(bool atStart) {
      final s = atStart ? 0.0 : len;
      final (x, z, fx, fz) = net.frameAt(i, s);
      final ox = atStart ? -fx : fx, oz = atStart ? -fz : fz;
      final l = net.lanesAt(i, s);
      final sc = st.section(l);
      // (On another street's road: it joins it there.)
      Map<String, Object?>? joins;
      final slipOf = net.slipOf(i);
      if (atStart && slipOf >= 0) {
        joins = {
          'street': net.streets[slipOf].id,
          's': round4(st.slip!.at.clamp(0.0, net.length(slipOf))),
          'slip': st.slip!.kind.name,
        };
      } else if (net.forkOf(i) case final f? when atStart) {
        joins = {
          'street': net.streets[f.host].id,
          's': round4(f.hostS(0)),
          'fork': st.fork!.kind.name,
        };
      } else {
        for (final j in net.streetsNear(x, z)) {
          if (j == i || net.roadOf(j, x, z) > 0) continue;
          joins = {
            'street': net.streets[j].id,
            's': round4(net.spot(j, x, z).s),
          };
          break;
        }
      }
      if (joins != null) {
        // (Meeting the other road at another height: marked.)
        final j = net.streets.indexWhere((o) => o.id == joins!['street']);
        final gap =
            streetSurfaceAt(d, net, i, s) -
            streetSurfaceAt(
              d,
              net,
              j,
              (joins['s']! as num).toDouble(),
              // (Beside a banked road: where it lies across it.)
              atStart && (slipOf == j || net.forkOf(i)?.host == j)
                  ? net.spot(j, x, z).o
                  : 0,
            );
        if (gap.abs() > 0.3) {
          heightGaps.add({
            'kind': 'heightGap',
            'from': round4(s),
            'to': round4(s),
            'gap': round4(gap),
            'note':
                'its ${atStart ? 'start' : 'end'} meets ${joins['street']} '
                '${gap.abs().toStringAsFixed(1)} m '
                '${gap > 0 ? 'above' : 'below'} its road',
          });
        }
      }
      bool reaches(Map ln) {
        final ps = ln['s']! as List;
        return ps.isNotEmpty &&
            ((((ps.first as num) - s).abs() < 0.01) ||
                (((ps.last as num) - s).abs() < 0.01));
      }

      final here = [
        for (final ln in lanes)
          if (reaches(ln)) ln,
      ];
      // (Across it, left to right as seen looking out of the road.)
      double offsetOf(Map ln) {
        final ps = ln['s'] as List;
        final k = (((ps.first as num) - s).abs() < 0.01) ? 0 : ps.length - 1;
        final (_, _, fx2, fz2) = net.frameAt(i, s);
        final p = (ln['points'] as List)[k] as List;
        final o = ((p[0] as num) - x) * -fz2 + ((p[2] as num) - z) * fx2;
        // (Looking out of the start, right and left swap.)
        return atStart ? -o : o;
      }

      here.sort((a, b) => offsetOf(a).compareTo(offsetOf(b)));
      return {
        'end': atStart ? 'start' : 'end',
        's': round4(s),
        'position': point(s, 0),
        'outward': [round4(ox), 0, round4(oz)],
        'yaw': _yaw(ox, oz),
        'lanes': {
          'forward': l.forward.round(),
          'backward': l.backward.round(),
          'median': round4(l.median),
          'laneWidth': round4(lw),
          'drive': st.drive.name,
        },
        'left': round4(atStart ? sc.right : sc.left),
        'right': round4(atStart ? sc.left : sc.right),
        'across': [
          for (final ln in here)
            {
              'lane': ln['id'],
              'offset': round4(offsetOf(ln)),
              'leaving': (ln['direction'] == 'forward') != atStart,
            },
        ],
        'joins': joins,
        'open': joins == null,
      };
    }

    // Markers: where it runs past the area's edge (its road cut off).
    final marks = [
      for (final (from, to) in _pastEdge(d, net, i))
        {
          'kind': 'pastAreaEdge',
          'from': round4(from),
          'to': round4(to),
          'note': 'its road runs past the area\'s edge here and is cut off',
        },
    ];

    // (A ring has no ends: streets join it along it, `joined`.)
    final ends = net.loop(i)
        ? const <Map<String, Object?>>[]
        : [end(true), end(false)];
    final bridges = _bridgeData(d, net, i);
    final allMarks = [
      ...marks,
      ...heightGaps,
      for (final b in bridges)
        ...(b['marks']! as List).cast<Map<String, Object?>>(),
      ..._tunnelMarks(d, net, i),
      ..._slipMarks(net, i),
      ..._forkMarks(d, net, i),
    ];
    final spans = net.pieceSpans(i);
    final pl = st.pieceLanes;
    out.add({
      'id': st.id,
      'laid': st.byPieces ? 'pieces' : 'points',
      'drive': st.drive.name,
      'speedClass': speed.name,
      'speedKmh': speed.kmh,
      'laneWidth': round4(lw),
      'width': round4(st.width),
      'walk': st.walk,
      'kerb': st.kerb,
      'length': round4(len),
      'centreLine': {
        'spacing': roadDataSpacing,
        's': [for (final s in ss) round4(s)],
        'points': [for (final s in ss) point(s, 0)],
      },
      if (st.byPieces)
        'pieces': [
          for (final (k, p) in st.pieces.indexed)
            {
              'index': k,
              'from': round4(spans[k].$1),
              'to': round4(spans[k].$2),
              ...p.toJson(),
              'lanesStart': _lanes(pl[k]),
              'lanesEnd': _lanes(pl[k + 1]),
              if (p.kind == RoadPieceKind.curve)
                'curveKmh': math.min(
                  speed.kmh,
                  p.bank > 0
                      ? bankedCurveKmh(p.radius, p.bank)
                      : curveKmh(p.radius),
                ),
            },
        ],
      if (net.slipOf(i) >= 0)
        'slip': {...st.slip!.toJson(), 'street': net.streets[net.slipOf(i)].id},
      if (net.forkOf(i) case final f?) 'fork': _forkData(d, net, i, f),
      if (net.loop(i)) 'loop': true,
      if (net.banked(i))
        'bank': {
          'most': round4(
            ss.fold(0.0, (a, s) => math.max(a, net.bankAt(i, s).abs())),
          ),
          's': [for (final s in ss) round4(s)],
          'degrees': [for (final s in ss) round4(net.bankAt(i, s))],
        },
      if (net.hills(i).isNotEmpty) ..._hillData(d, net, i),
      if (_muralData(d, net, i) case final m when m.isNotEmpty) 'murals': m,
      if (net.crests(i).isNotEmpty) 'crests': _crestData(d, net, i),
      'lanes': lanes,
      'ends': ends,
      'bridges': bridges,
      if (net.tunnels(i).isNotEmpty)
        'tunnels': [
          for (final (k, (a, b)) in net.tunnels(i).indexed)
            _tunnelData(d, net, i, k, a, b),
        ],
      'rails': [
        for (final r in streetRails(d, net, i))
          {
            'side': r.right ? 'right' : 'left',
            'from': round4(r.points.first.$1),
            'to': round4(r.points.last.$1),
            'height': railHeight,
            'postGap': railPostGap,
            's': [for (final (s, _, _, _, _) in r.points) round4(s)],
            'points': [for (final (_, x, y, z, _) in r.points) _p3(x, y, z)],
            // (How low each post reaches: the ground under it, or the
            // deck's own height on a bridge.)
            'ground': [for (final (_, _, _, _, g) in r.points) round4(g)],
          },
      ],
      'crossings': [
        for (final (a, b) in net.crossings(i)) [round4(a), round4(b)],
      ],
      'marks': allMarks,
    });
  }
  _linkSlips(net, out);
  _linkForks(net, out);
  _joined(net, out);
  return out;
}

/// On each street, the other streets' ends that join it (`joined`:
/// `{street, end, s}`, in order along it): where traffic comes in from
/// them and turns off into them, round a roundabout most of all.
void _joined(StreetNet net, List<Map<String, Object?>> out) {
  for (final r in out) {
    r['joined'] = <Map<String, Object?>>[];
  }
  for (final r in out) {
    for (final e in (r['ends']! as List).cast<Map<String, Object?>>()) {
      final j = e['joins'] as Map<String, Object?>?;
      if (j == null) continue;
      final to = out.where((o) => o['id'] == j['street']).firstOrNull;
      (to?['joined'] as List?)?.add({
        'street': r['id'],
        'end': e['end'],
        's': j['s'],
      });
    }
  }
  for (final r in out) {
    (r['joined']! as List).sort(
      (a, b) => ((a as Map)['s'] as num).compareTo((b as Map)['s'] as num),
    );
  }
}

/// Links each slip road's lanes with the lane of its street they leave
/// or join (`divergesFrom` / `mergesInto` and where, on the slip road's
/// lane; `exits` / `entries` on its street's lane): traffic follows them.
void _linkSlips(StreetNet net, List<Map<String, Object?>> out) {
  for (var i = 0; i < net.streets.length; i++) {
    final t = net.slipOf(i);
    if (t < 0) continue;
    final slip = net.streets[i].slip!;
    final at = slip.at.clamp(0.0, net.length(t));
    final target = net.streets[t];
    // (The way that side's traffic goes, and its outermost lane there.)
    final dir = slip.right == (target.drive == DriveSide.right)
        ? 'forward'
        : 'backward';
    Map<String, Object?>? outer;
    for (final ln in out[t]['lanes']! as List) {
      final m = ln as Map<String, Object?>;
      if (m['direction'] != dir) continue;
      final from = (m['from']! as num).toDouble();
      final to = (m['to']! as num).toDouble();
      if (at < from - 0.5 || at > to + 0.5) continue;
      if (outer == null || (m['index']! as int) > (outer['index']! as int)) {
        outer = m;
      }
    }
    if (outer == null) continue;
    // (Beside it as far as there: traffic changes over anywhere between.)
    final beside = net.leadOf(i)?.runs.last.$4;
    for (final ln in out[i]['lanes']! as List) {
      final m = ln as Map<String, Object?>;
      final s = m['s']! as List;
      if (slip.kind == SlipKind.off) {
        if (((s.first as num) - 0).abs() > 0.01) continue;
        m['begins'] = 'slip';
        m['taper'] = round4(net.slipTaperOf(i));
        m['divergesFrom'] = outer['id'];
        m['divergesAt'] = round4(at);
        ((outer['exits'] ??= <Object?>[]) as List).add({
          'lane': m['id'],
          's': round4(at),
          if (beside != null) 'to': round4(beside),
        });
      } else {
        if (((s.last as num) - 0).abs() > 0.01) continue;
        m['ends'] = 'slip';
        m['taper'] = round4(net.slipTaperOf(i));
        m['mergesInto'] = outer['id'];
        m['mergesAt'] = round4(at);
        ((outer['entries'] ??= <Object?>[]) as List).add({
          'lane': m['id'],
          's': round4(at),
          if (beside != null) 'to': round4(beside),
        });
      }
    }
  }
}

/// Fork [i] for a game: its place on its street, how far along each the
/// two are one road ([ForkLead]), and the point where their edges part.
Map<String, Object?> _forkData(RoomDesign d, StreetNet net, int i, ForkLead f) {
  final side = net.streets[i].fork!.right == (f.way > 0) ? -1.0 : 1.0;
  final (x, z, fx, fz) = net.frameAt(i, f.len);
  final sc = net.sectionAt(i, f.len);
  final o = side * ((side > 0 ? sc.right : sc.left) + net.streets[i].walk);
  final px = x - fz * o, pz = z + fx * o;
  return {
    ...net.streets[i].fork!.toJson(),
    'street': net.streets[f.host].id,
    'over': round4(f.len),
    'along': [round4(f.over.$1), round4(f.over.$2)],
    if (f.parts) 'nose': _p3(px, groundHeight(d, px, pz), pz),
  };
}

/// Links each fork's lanes with the lane of its street each one starts
/// in: traffic leaves for it (`exits`, `divergesFrom`) or comes in from it
/// (`entries`, `mergesInto`) anywhere along the stretch they share.
void _linkForks(StreetNet net, List<Map<String, Object?>> out) {
  for (var i = 0; i < net.streets.length; i++) {
    final f = net.forkOf(i);
    if (f == null) continue;
    final (from, to) = f.over;
    ((out[f.host]['forks'] ??= <Object?>[]) as List).add({
      'street': net.streets[i].id,
      'side': f.right ? 'right' : 'left',
      'kind': net.streets[i].fork!.kind.name,
      'from': round4(from),
      'to': round4(to),
    });
    final at = f.hostS(0);
    double offset(Map lane, double s, int street) {
      final ss = (lane['s']! as List).cast<num>();
      var k = 0;
      for (var q = 1; q < ss.length; q++) {
        if ((ss[q] - s).abs() < (ss[k] - s).abs()) k = q;
      }
      final p = ((lane['points']! as List)[k] as List).cast<num>();
      return net.spot(street, p[0].toDouble(), p[2].toDouble()).o;
    }

    for (final m in (out[i]['lanes']! as List).cast<Map<String, Object?>>()) {
      final ss = (m['s']! as List).cast<num>();
      if (ss.every((v) => v.abs() > 0.01)) continue;
      final away = m['direction'] == 'forward';
      final way = away == (f.way > 0) ? 'forward' : 'backward';
      final mine = offset(m, 0, f.host);
      Map<String, Object?>? lane;
      var near = net.streets[i].laneWidth * 0.75;
      for (final o
          in (out[f.host]['lanes']! as List).cast<Map<String, Object?>>()) {
        if (o['direction'] != way) continue;
        if (at < (o['from']! as num) - 0.5 || at > (o['to']! as num) + 0.5) {
          continue;
        }
        final off = (offset(o, at, f.host) - mine).abs();
        if (off < near) {
          near = off;
          lane = o;
        }
      }
      if (lane == null) continue;
      m[away ? 'begins' : 'ends'] = 'fork';
      m[away ? 'divergesFrom' : 'mergesInto'] = lane['id'];
      m[away ? 'divergesAt' : 'mergesAt'] = round4(at);
      ((lane[away ? 'exits' : 'entries'] ??= <Object?>[]) as List).add({
        'lane': m['id'],
        's': round4(at),
        'to': round4(f.hostS(f.len)),
      });
    }
  }
}

/// What does not work well about fork [i]: it never leaves its street, is
/// wider than it, gets too steep getting back to its own climb, or the two
/// part on a bridge or in a tunnel.
List<Map<String, Object?>> _forkMarks(RoomDesign d, StreetNet net, int i) {
  final f = net.forkOf(i);
  if (f == null) return const [];
  final street = net.streets[f.host].id;
  final (from, to) = f.over;
  final mine = net.sectionAt(i, 0), its = net.sectionAt(f.host, f.hostS(0));
  Map<String, Object?> mark(String kind, String note) => {
    'kind': kind,
    'from': 0,
    'to': round4(f.len),
    'street': street,
    'note': note,
  };
  var steep = 0.0;
  for (var s = f.len; s + 2 <= math.min(net.length(i), f.len + 150); s += 2) {
    steep = math.max(
      steep,
      (streetSurfaceAt(d, net, i, s + 2) - streetSurfaceAt(d, net, i, s))
              .abs() /
          2,
    );
  }
  // (Both on a bridge where they are one road, or neither.)
  bool on(List<(double, double)> runs, double s) =>
      runs.any((r) => s > r.$1 && s < r.$2);
  final tunnel =
      net.tunnels(f.host).any((r) => r.$1 < to && r.$2 > from) ||
      net.tunnels(i).any((r) => r.$1 < f.len);
  var apart = 0.0;
  for (var s = 0.25; s < f.len; s += 0.5) {
    if (on(net.bridges(i), s) != on(net.bridges(f.host), f.hostS(s))) {
      apart += 0.5;
    }
  }
  return [
    if (steep > 0.23)
      mark(
        'forkSteep',
        'it gets ${(steep * 100).round()} in 100 steep past where it leaves '
            '$street, which climbs or falls another way: give its first '
            'pieces a rise nearer that road\'s, or make it longer',
      ),
    if (!f.parts)
      mark(
        'forkNeverParts',
        'it lies over $street all the way: curve one of them away sooner',
      ),
    if (mine.left + mine.right > its.left + its.right + 0.1)
      mark(
        'forkWider',
        'it is wider than $street where it starts and sticks out past its '
            'other edge: give it that road\'s lanes there and widen it later',
      ),
    if (tunnel || apart > 1.5)
      mark(
        'forkOffLand',
        tunnel
            ? 'it parts from $street in a tunnel, where the two are not built '
                  'as one: fork on the land or on a bridge'
            : 'one of it and $street is on a bridge and the other is not '
                  'where they are one road: make both bridges there, or '
                  'neither',
      ),
  ];
}

/// Street [i]'s bridges for a game: where each is along it, its deck's
/// height, its piers, the roads under it and how much room each has
/// under it, and its markers (lowClearance: under [bridgeClearance] over
/// a road; longSpan: more than [bridgeMaxSpan] without a pier).
List<Map<String, Object?>> _bridgeData(RoomDesign d, StreetNet net, int i) {
  final out = <Map<String, Object?>>[];
  final st = net.streets[i];
  for (final (bi, (a, b)) in net.bridges(i).indexed) {
    final piers = bridgePiers(d, net, i, a, b);
    // What passes under it, every metre along and across it.
    final under = <String, ({double s, double clearance})>{};
    var lowest = double.infinity, highest = double.negativeInfinity;
    var widest = 0.0;
    for (var s = a; s <= b + 1e-6; s += 1) {
      final top = streetSurfaceAt(d, net, i, s);
      lowest = math.min(lowest, top);
      highest = math.max(highest, top);
      final (l, r) = bridgeEdges(net, i, s);
      widest = math.max(widest, l + r);
      final (x, z, fx, fz) = net.frameAt(i, s);
      for (var o = -l; o <= r + 1e-6; o += 1) {
        final px = x - fz * o, pz = z + fx * o;
        for (final j in net.streetsNear(px, pz)) {
          if (j == i || net.roadOf(j, px, pz) > 0) continue;
          final sj = net.spot(j, px, pz).s;
          final c =
              top +
              net.tilt(i, s, o) -
              streetLift -
              deckDepth(st) -
              streetSurfaceAt(d, net, j, sj, net.spot(j, px, pz).o);
          final id = net.streets[j].id;
          if (c < (under[id]?.clearance ?? double.infinity)) {
            under[id] = (s: sj, clearance: c);
          }
        }
      }
    }
    // (Its longest stretch without a pier: between its ends and its
    // piers, along it.)
    final at = <double>[a, for (final p in piers) net.spot(i, p.$1, p.$2).s, b]
      ..sort();
    var longest = 0.0;
    for (var k = 1; k < at.length; k++) {
      longest = math.max(longest, at[k] - at[k - 1]);
    }
    final marks = <Map<String, Object?>>[
      for (final e in under.entries)
        if (e.value.clearance < bridgeClearance)
          {
            'kind': 'lowClearance',
            'from': round4(a),
            'to': round4(b),
            'street': e.key,
            'clearance': round4(e.value.clearance),
            'note':
                'only ${e.value.clearance.toStringAsFixed(1)} m under it over '
                '${e.key}: tall bodies and roof loads may not pass',
          },
      if (longest > bridgeMaxSpan)
        {
          'kind': 'longSpan',
          'from': round4(a),
          'to': round4(b),
          'span': round4(longest),
          'note':
              '${longest.toStringAsFixed(0)} m without a pier (roads under '
              'it leave no room for one): fine in a game, unlike a real one',
        },
    ];
    out.add({
      'id': '${st.id}_$bi',
      'from': round4(a),
      'to': round4(b),
      'length': round4(b - a),
      'deck': {
        'lowest': round4(lowest),
        'highest': round4(highest),
        'depth': round4(deckDepth(st)),
        'parapet': parapetHigh(st),
        'width': round4(widest),
        if (st.viaduct != null) 'barrier': viaductBarrierWidth,
      },
      'parapets': [
        for (final right in const [false, true])
          ...bridgeParapetLines(d, net, i, a, b, right: right),
      ],
      'piers': [
        for (final (x, z, foot, top, _, _) in piers)
          {
            'position': _p3(x, foot, z),
            'height': round4(top - foot),
            'size': pierWide(st),
            if (st.viaduct != null) 'round': true,
          },
      ],
      if (st.viaduct case final v?)
        'viaduct': _viaductData(d, net, i, bi, a, b, v),
      'over': [
        for (final e in under.entries)
          {
            'street': e.key,
            's': round4(e.value.s),
            'clearance': round4(e.value.clearance),
          },
      ],
      'longestSpan': round4(longest),
      'marks': marks,
    });
  }
  return out;
}

/// Half the length and width of the room a car takes in a lane (metres):
/// the biggest kei body with its bumpers and a hand's breadth round it.
const carRoomLong = 2.2, carRoomWide = 0.95;

/// Between [from] and [to] along street [i], the stretch (from, to) of the
/// lane at [laneAt] a whole car's middle can be on: the car is on the road
/// and in the area from bumper to bumper (null: nowhere).
List<double>? _carsIn(
  RoomDesign d,
  StreetNet net,
  int i,
  double from,
  double to,
  (double, double) Function(double s) laneAt,
) {
  final len = net.length(i);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  bool fits(double s) {
    if (!net.loop(i) &&
        (s < carRoomLong - 1e-6 || s > len - carRoomLong + 1e-6)) {
      return false;
    }
    final (x, z, fx, fz) = net.frameAt(i, s);
    final o = laneAt(s).$2;
    final cx = x - fz * o, cz = z + fx * o;
    // (How far it reaches along x and z, either way round.)
    final rx = fx.abs() * carRoomLong + fz.abs() * carRoomWide;
    final rz = fz.abs() * carRoomLong + fx.abs() * carRoomWide;
    return cx.abs() + rx <= hw + 1e-6 && cz.abs() + rz <= hd + 1e-6;
  }

  // (Its longest stretch, looked for every 10 cm.)
  (double, double)? best;
  double? start;
  final n = math.max(1, ((to - from) / 0.1).ceil());
  for (var k = 0; k <= n; k++) {
    final s = from + (to - from) * k / n;
    if (!fits(s)) {
      start = null;
      continue;
    }
    start ??= s;
    if (best == null || s - start > best.$2 - best.$1) best = (start, s);
  }
  return best == null ? null : [round4(best.$1), round4(best.$2)];
}

/// A viaduct's lamps for a game: where each is, their colour, how far and
/// how strongly they light, and the nodes of their lit and dark faces.
Map<String, Object?> _viaductData(
  RoomDesign d,
  StreetNet net,
  int i,
  int bi,
  double a,
  double b,
  ViaductLook look,
) {
  final lamps = viaductLamps(d, net, i, a, b);
  Map<String, Object?> kind(bool under) {
    final t = viaductLight(look, under: under);
    return {
      'range': t.range,
      'power': t.power,
      'positions': [
        for (final l in lamps)
          if (l.under == under) _p3(l.at.x, l.at.y, l.at.z),
      ],
    };
  }

  final node = 'street_bridge_${net.streets[i].id}_${bi}_lamps';
  return {
    'lit': look.lit,
    'light': look.light.name,
    'colour':
        '#${(look.light.colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
    if (look.barrierLamps) 'barrierLamps': kind(false),
    if (look.underLamps) 'underLamps': kind(true),
    if (lamps.isNotEmpty) 'nodes': {'lit': node, 'dark': '${node}_off'},
  };
}

/// Street [i]'s tunnel [k] from [a] to [b] for a game: where it is, its
/// inside across it, its mouths and its lamps.
Map<String, Object?> _tunnelData(
  RoomDesign d,
  StreetNet net,
  int i,
  int k,
  double a,
  double b,
) {
  final st = net.streets[i];
  final (ma, mb) = tunnelMouths(d, net, i, a, b);
  String hex(int c) =>
      '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  final ss = [for (var s = a; s < b - 0.25; s += roadDataSpacing) s, b];
  // (The least room over any lane: at its outer edges, where the arch
  // comes down.)
  var low = double.infinity, crown = double.infinity;
  final inside = <Map<String, Object?>>[];
  for (final s in ss) {
    final sc = net.sectionAt(i, s);
    final t = tunnelSection(net, i, s);
    low = math.min(
      low,
      math.min(tunnelRoofAt(t, -sc.left), tunnelRoofAt(t, sc.right)),
    );
    crown = math.min(crown, tunnelWall + t.rise);
    inside.add({
      's': round4(s),
      'left': round4(t.left),
      'right': round4(t.right),
      'crown': round4(tunnelWall + t.rise),
    });
  }
  return {
    'id': '${st.id}_$k',
    'from': round4(a),
    'to': round4(b),
    'length': round4(b - a),
    'mouth': st.tunnel.mouth.name,
    'mouths': {'start': ma, 'end': mb},
    'clearance': round4(low),
    'crown': round4(crown),
    'wall': tunnelWall,
    'inside': inside,
    'light': hex(st.tunnel.light.colour),
    'lamps': [
      for (final l in tunnelLamps(net, i, a, b))
        () {
          final (x, z, fx, fz) = net.frameAt(i, l.s);
          return {
            's': round4(l.s),
            'position': _p3(
              x - fz * l.o,
              streetSurfaceAt(d, net, i, l.s, l.o) + l.y - 0.1,
              z + fx * l.o,
            ),
          };
        }(),
    ],
  };
}

/// What does not work well about slip road [i]: it leaves its street on a
/// curve without running beside it first (a gap or an overlap where they
/// part), or inside a tunnel.
List<Map<String, Object?>> _slipMarks(StreetNet net, int i) {
  final t = net.slipOf(i);
  if (t < 0) return const [];
  final to = net.slipTaperOf(i);
  final street = net.streets[t].id;
  // (How far the street bends away from the way the slip road leaves it,
  // over its taper.)
  final at = net.streets[i].slip!.at.clamp(0.0, net.length(t));
  final (x0, z0, fx, fz) = net.frameAt(t, at);
  final (_, _, gx, gz) = net.frameAt(i, 0);
  final way = fx * gx + fz * gz < 0 ? -1.0 : 1.0;
  var worst = 0.0, inTunnel = false;
  for (var s = 0.0; s <= to; s += 1) {
    var h = at + way * s;
    if (net.loop(t)) h %= net.length(t);
    if (h < 0 || h > net.length(t)) break;
    final (x, z, _, _) = net.frameAt(t, h);
    worst = math.max(worst, ((x - x0) * -fz + (z - z0) * fx).abs());
    inTunnel = inTunnel || net.tunnels(t).any((r) => h > r.$1 && h < r.$2);
  }
  return [
    if (inTunnel)
      {
        'kind': 'slipInTunnel',
        'from': 0,
        'to': round4(to),
        'street': street,
        'note':
            'it joins $street inside a tunnel, whose wall has no opening: '
            'join it outside',
      },
    if (net.leadOf(i) == null && worst > 0.5)
      {
        'kind': 'slipOffCurve',
        'from': 0,
        'to': round4(to),
        'street': street,
        'gap': round4(worst),
        'note':
            'it leaves $street on a curve and the two part (or cross) by '
            '${worst.toStringAsFixed(1)} m over its taper: give its slip a '
            '`beside` of ${StreetNet.slipTaper.round()} m or more',
      },
  ];
}

/// What does not work well about street [i]'s tunnels: a road over one too
/// low to leave a roof between them, a street ending on its road inside.
List<Map<String, Object?>> _tunnelMarks(RoomDesign d, StreetNet net, int i) {
  final out = <Map<String, Object?>>[];
  for (final (a, b) in net.tunnels(i)) {
    final thin = <int, (double, double)>{};
    for (var s = a + 0.5; s < b; s += 1) {
      final t = tunnelSection(net, i, s);
      final (x, z, fx, fz) = net.frameAt(i, s);
      for (final o in [-t.left, t.mid, t.right]) {
        final px = x - fz * o, pz = z + fx * o;
        for (final j in net.streetsNear(px, pz)) {
          if (j == i || net.outerOf(j, px, pz) > 0) continue;
          final sj = net.spot(j, px, pz);
          final roof =
              streetSurfaceAt(d, net, j, sj.s, sj.o) -
              streetSurfaceAt(d, net, i, s, o) -
              tunnelRoofAt(t, o);
          if (roof < (thin[j]?.$2 ?? 0.3)) thin[j] = (s, roof);
        }
      }
    }
    for (var j = 0; j < net.streets.length; j++) {
      if (j == i) continue;
      for (final s in [0.0, net.length(j)]) {
        final (x, z, _, _) = net.frameAt(j, s);
        final sp = net.spot(i, x, z);
        if (sp.s <= a || sp.s >= b || sp.dist > 1) continue;
        if ((streetSurfaceAt(d, net, j, s) - streetSurfaceAt(d, net, i, sp.s))
                .abs() >
            2) {
          continue;
        }
        thin.remove(j);
        out.add({
          'kind': 'joinsInTunnel',
          'from': round4(a),
          'to': round4(b),
          'street': net.streets[j].id,
          's': round4(sp.s),
          'note':
              '${net.streets[j].id} joins it inside the tunnel, where its '
              'wall has no opening: join it outside',
        });
      }
    }
    for (final e in thin.entries) {
      out.add({
        'kind': 'thinRoof',
        'from': round4(a),
        'to': round4(b),
        'street': net.streets[e.key].id,
        'gap': round4(e.value.$2),
        'note':
            '${net.streets[e.key].id} runs over this tunnel with too little '
            'ground between them: raise it or lower the tunnel',
      });
    }
  }
  return out;
}

Map<String, Object?> _lanes(RoadLanes l) => {
  'forward': l.forward.round(),
  'backward': l.backward.round(),
  'median': round4(l.median),
};

/// Where street [i] of [net] runs past [d]'s edges (either edge of its
/// road outside the area): each stretch (metres along it, from, to).
List<(double, double)> _pastEdge(RoomDesign d, StreetNet net, int i) {
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final len = net.length(i);
  final out = <(double, double)>[];
  double? past, prev;
  for (var s = 0.0; ; s = math.min(len, s + roadDataSpacing)) {
    final (x, z, fx, fz) = net.frameAt(i, s);
    final sc = net.sectionAt(i, s);
    bool beyond(double o) =>
        (x - fz * o).abs() > hw + 0.01 || (z + fx * o).abs() > hd + 0.01;
    final off = beyond(sc.right) || beyond(-sc.left);
    if (off) past ??= s;
    if ((!off || s >= len) && past != null) {
      out.add((past, off ? s : prev!));
      past = null;
    }
    prev = s;
    if (s >= len) break;
  }
  return out;
}

/// What is wrong with street [s] in [d] (null: nothing): it runs past
/// the area's edge, where its road is cut off.
String? streetProblem(RoomDesign d, RoomStreet s) {
  final net = streetNetOf(d);
  final i = net.streets.indexWhere((x) => x.id == s.id);
  if (i < 0) return null;
  final past = _pastEdge(d, net, i);
  if (past.isEmpty) return null;
  final (a, b) = past.first;
  return 'It runs past the area\'s edge (${a.round()} m to ${b.round()} m '
      'along it): its road is cut off there.';
}

/// A bridge deck's depth under its road, its parapets' height and
/// width, and a pier's side (metres).
const bridgeDeck = 0.6, bridgeParapet = 0.9, bridgeParapetWidth = 0.25;
const bridgePier = 0.8;

/// The longest a bridge runs without a pier under it before it is marked
/// (metres).
const bridgeMaxSpan = 30.0;

/// How high a bridge's underside should stand over a road under it
/// (metres): over the tallest kei body (a van, 1.9 m) with a roof box
/// and room to spare. Less is marked (lowClearance).
const bridgeClearance = 4.0;

/// The height of street [i]'s road surface [s] metres along it (its
/// grade, its rise, the road's lift over it), [o] metres to the right of
/// its middle line (where it is banked it is not level across).
double streetSurfaceAt(
  RoomDesign d,
  StreetNet net,
  int i,
  double s, [
  double o = 0,
]) {
  final l = gradeNetOf(d).lineOf(net.streets[i]);
  return (l?.surface(s) ?? net.elevAt(i, s)) +
      streetLift +
      (o == 0 ? 0 : net.tilt(i, s, o));
}

/// How far street [i]'s deck reaches either side of its middle line
/// [s] metres along it (to the parapets' outsides): (left, right).
(double, double) bridgeEdges(StreetNet net, int i, double s) {
  final st = net.streets[i];
  final sc = net.sectionAt(i, s);
  final w = st.walk + parapetWide(st);
  // (Room for its guardrail inside the parapet on a side that has one.)
  double rail(bool right) => st.rails.on(right: right) ? railOut + 0.3 : 0;
  final (lo, hi) = deckRoad(net, i, s, sc);
  return (w + rail(false) - lo, hi + w + rail(true));
}

/// Street [i]'s road's edges [s] metres along it (offsets, right of its
/// middle line more than 0): a slip road's as far as its taper has grown.
(double, double) roadEdges(StreetNet net, int i, double s, [RoadSection? sc]) {
  if (net.slipOf(i) >= 0 && s < net.slipTaperOf(i)) return net.slipSpan(i, s);
  sc ??= net.sectionAt(i, s);
  return (-sc.left, sc.right);
}

/// [roadEdges] of street [i]'s own deck: where a fork lies on its street's
/// deck, only what is past that road's edge is its own (its street's deck
/// carries the rest).
(double, double) deckRoad(StreetNet net, int i, double s, [RoadSection? sc]) {
  final (lo, hi) = roadEdges(net, i, s, sc);
  final f = net.forkOf(i);
  if (f == null || s > f.len) return (lo, hi);
  final (x, z, fx, fz) = net.frameAt(i, s);
  double edge(double hostS) {
    final (l, r) = roadEdges(net, f.host, hostS);
    return f.right ? r : l;
  }

  final (hs, ho) = f.at(s);
  var o = (edge(hs) - ho) * f.way;
  for (var n = 0; n < 5; n++) {
    final sp = net.spot(f.host, x - fz * o, z + fx * o);
    o += (edge(sp.s) - sp.o) * f.way;
  }
  o = o.clamp(lo, hi);
  return forkHostRight(f) ? (lo, o) : (o, hi);
}

/// Whether a fork's street is on its right as it leaves it.
bool forkHostRight(ForkLead f) => f.right != (f.way > 0);

/// How wide a fork's own part of a deck is before piers stand under it
/// (metres): its street's carry it till then.
const forkDeckOwn = 5.0;

/// Whether street [i]'s bridge has piers of its own [s] metres along it.
bool deckCarried(StreetNet net, int i, double s) {
  final f = net.forkOf(i);
  if (f == null || s > f.len) return false;
  final (lo, hi) = deckRoad(net, i, s);
  return hi - lo < forkDeckOwn;
}

/// Whether any slip road or fork may open street [i]'s deck ([deckOpen]):
/// it is one, or has one.
bool deckJoins(StreetNet net, int i) =>
    net.slipOf(i) >= 0 ||
    net.forkOf(i) != null ||
    [for (var q = 0; q < net.streets.length; q++) q]
        .any((q) => net.slipOf(q) == i || net.forkOf(q)?.host == i);

/// Whether street [i]'s deck is open on its [right] (or left) side [s]
/// metres along it: a slip road or a fork of it lies against it there, or it is one
/// and its street does. No parapet, pavement or rail between the two; past
/// where they part, one each.
bool deckOpen(
  RoomDesign d,
  StreetNet net,
  int i,
  double s, {
  required bool right,
}) {
  bool meets(int j) {
    final (l, r) = bridgeEdges(net, i, s);
    final (lo, hi) = deckRoad(net, i, s);
    final (x, z, fx, fz) = net.frameAt(i, s);
    double? a, b, sj;
    for (final o in right ? [hi, r] : [-l, lo]) {
      final sp = net.spot(j, x - fz * o, z + fx * o);
      if (sp.s < 0.02 || sp.s > net.length(j) - 0.02) return false;
      if ((sp.dist - sp.o.abs()).abs() > 0.05) return false;
      sj ??= sp.s;
      a = a == null ? sp.o : math.min(a, sp.o);
      b = b == null ? sp.o : math.max(b, sp.o);
    }
    final (jl, jr) = bridgeEdges(net, j, sj!);
    if (a! > jr - 0.06 || b! < 0.06 - jl) return false;
    final o = right ? hi : lo;
    final oj = (a + b) / 2;
    return (streetSurfaceAt(d, net, i, s, o) -
                streetSurfaceAt(d, net, j, sj, oj.clamp(-jl, jr)))
            .abs() <
        1;
  }

  final host = net.slipOf(i);
  if (host >= 0) {
    return net.slipSide(i) > 0 == right && meets(host);
  }
  if (net.forkOf(i) case final f?) {
    if (forkHostRight(f) == right && meets(f.host)) return true;
  }
  for (var j = 0; j < net.streets.length; j++) {
    if (net.forkOf(j) case final f?) {
      if (f.host == i && f.right == right && meets(j)) return true;
    }
    if (net.slipOf(j) == i && net.streets[j].slip!.right == right && meets(j)) {
      return true;
    }
  }
  return false;
}

/// Where the gap between street [i]'s road and the slip road (or the
/// street) open to it on its [right] ([deckOpen]) ends, [s] metres along
/// it: that road's near edge (x, its surface's height, z). Null where the
/// two touch.
(double, double, double)? deckGore(
  RoomDesign d,
  StreetNet net,
  int i,
  double s, {
  required bool right,
}) {
  final (lo, hi) = deckRoad(net, i, s);
  final (x, z, fx, fz) = net.frameAt(i, s);
  final host = net.slipOf(i);
  final fork = net.forkOf(i);
  (double, double, double)? best;
  var near = double.infinity;
  for (var j = 0; j < net.streets.length; j++) {
    final beside = host >= 0
        ? j == host
        : (net.slipOf(j) == i && net.streets[j].slip!.right == right) ||
              (net.forkOf(j)?.host == i && net.forkOf(j)!.right == right) ||
              (fork?.host == j && forkHostRight(fork!) == right);
    if (!beside) continue;
    final way = right ? 1.0 : -1.0, from = right ? hi : lo;
    var out = 0.0;
    late StreetSpot sp;
    for (var n = 0; n < 6; n++) {
      final o = from + out * way;
      sp = net.spot(j, x - fz * o, z + fx * o);
      final (jl, jr) = deckRoad(net, j, sp.s);
      out += sp.o < 0 ? jl - sp.o : sp.o - jr;
    }
    if (out < 0.005 || out > near || out > 6) continue;
    near = out;
    final o = from + out * way;
    best = (x - fz * o, streetSurfaceAt(d, net, j, sp.s, sp.o), z + fx * o);
  }
  return best;
}

/// The stretches of street [i]'s bridge from [a] to [b] with a parapet on
/// its [right] (or left): not where its deck is open to another road
/// ([deckOpen], by the metre, as it is built) or its rails have a gap.
List<(double, double)> parapetStretches(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b, {
  required bool right,
}) {
  final n = math.max(2, (b - a).ceil());
  if (!deckJoins(net, i))
    return net.streets[i].openTo(right: right, from: a, to: b);
  final runs = joinRuns([
    for (var j = 0; j < n; j++)
      if (!deckOpen(d, net, i, a + (b - a) * (j + 0.5) / n, right: right))
        (a + (b - a) * j / n, a + (b - a) * (j + 1) / n),
  ]);
  return [
    for (final (from, to) in runs)
      ...net.streets[i].openTo(right: right, from: from, to: to),
  ];
}

/// One side's parapet (a viaduct's barrier) of street [i]'s bridge from
/// [a] to [b] as a game's walls: the foot of its inner face (what a car on
/// the bridge hits) about every metre, leaning with a banked deck, as
/// street_build and viaduct_build draw it; its height over that and how
/// thick it is, outward. One wall, or more where it stops for a slip road
/// running beside it or a gap ([parapetStretches]).
List<Map<String, Object?>> bridgeParapetLines(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b, {
  required bool right,
}) {
  final st = net.streets[i];
  final foot = st.walk > 0 ? math.max(st.kerb, 0.0) : 0.0;
  final wide = parapetWide(st);
  final n = math.max(2, (b - a).ceil());
  final runs = [
    for (final (from, to) in parapetStretches(d, net, i, a, b, right: right))
      [
        from,
        for (var k = 1; k < n; k++)
          if (a + (b - a) * k / n case final s
              when s > from + 1e-6 && s < to - 1e-6)
            s,
        to,
      ],
  ];
  return [
    for (final run in runs)
      {
        'side': right ? 'right' : 'left',
        'height': parapetHigh(st),
        'thickness': wide,
        's': [for (final s in run) round4(s)],
        'points': [
          for (final s in run)
            () {
              final (l, r) = bridgeEdges(net, i, s);
              final o = right ? r - wide : wide - l;
              final (x, z, fx, fz) = net.frameAt(i, s);
              return _p3(
                x - fz * o,
                streetSurfaceAt(d, net, i, s, o) + foot,
                z + fx * o,
              );
            }(),
        ],
      },
  ];
}

/// How far out from a street's pavement's edge (its road's, with none)
/// its guardrails' faces stand, their top's height over its surface and
/// how far apart their posts are (metres).
const railOut = 0.45, railHeight = 0.78, railPostGap = 2.0;

/// Street [i]'s murals as they lie on its walls (`murals`).
List<Map<String, Object?>> _muralData(RoomDesign d, StreetNet net, int i) => [
  for (final m in muralsOf(d))
    if (m.street == i)
      {
        'index': m.index,
        'node': muralNode(net.streets[i].id, m.index),
        ...m.look.toJson(),
        'where': m.up ? 'uphill' : 'drop',
        'long': round4(m.long),
        'texture': 'tex:${d.realistic ? 'rp_' : ''}${m.texture}',
        'textureSize': [m.texels.$1, m.texels.$2],
        // (Its foot, a point at each bend of the wall.)
        'line': [
          for (final s in m.strips) [for (final c in s) _p3(c.x0, c.y0, c.z0)],
        ],
      },
];

/// Street [i]'s stretches in a hillside (`hills`) and the rock faces and
/// walls beside it (`faces`: solid, `line` the foot of one uphill of it,
/// the top of one that holds it up).
Map<String, Object?> _hillData(RoomDesign d, StreetNet net, int i) {
  final runs = hillLandOf(d)!.runs;
  return {
    'hills': [
      for (final (a, b, l) in net.hills(i))
        {'from': round4(a), 'to': round4(b), ...l.toJson()},
    ],
    'faces': [
      for (final (k, r) in runs.indexed)
        if (r.street == i)
          {
            'side': r.right ? 'right' : 'left',
            'where': r.up ? 'uphill' : 'drop',
            'kind': r.face.name,
            'solid': true,
            'from': round4(r.points.first.s),
            'to': round4(r.points.last.s),
            's': [for (final p in r.points) round4(p.s)],
            'line': [for (final p in r.points) _p3(p.x, p.y, p.z)],
            'height': [for (final p in r.points) round4(p.height)],
            'nodes': [
              for (final (n, _) in hillSpans(r).indexed)
                hillNode(net, runs, k, n),
            ],
          },
    ],
  };
}

/// The speeds a crest's or a jump's flights are worked out at (metres a
/// second): about 45 to 150 km/h.
const crestSpeeds = [12.0, 16.0, 20.0, 25.0, 30.0, 36.0, 42.0];

/// Street [i]'s crests and jumps: where, how high, and each way a car may
/// take one (a jump: the way it faces) the speed it leaves the ground
/// from and its flight at each of [crestSpeeds] (no air drag; it keeps to
/// the road until the road falls away under it faster than it would fall).
List<Map<String, Object?>> _crestData(RoomDesign d, StreetNet net, int i) {
  const by = 0.25, g = rampGravity;
  final len = net.length(i);
  double y(double s) => streetSurfaceAt(d, net, i, s);
  Map<String, Object?> way(double a, double b, int dir) {
    final from = dir > 0 ? a : b, long = b - a;
    double at(double u) => from + dir * u;
    double h(double u) => y(at(u).clamp(0, len));
    double slope(double u) => (h(u + by) - h(u - by)) / (2 * by);
    double bend(double u) => (h(u + by) + h(u - by) - 2 * h(u)) / (by * by);
    var sharpest = 1e-9, lip = 0.0;
    for (var u = by; u < long; u += by) {
      if (-bend(u) > sharpest) {
        sharpest = -bend(u);
        lip = u;
      }
    }
    // A flight at [v] leaving [u] along it (null: it touches again at once,
    // only light on its wheels there).
    Map<String, Object?>? flight(double v, double u) {
      final m = slope(u), vh = v / math.sqrt(1 + m * m);
      final (x0, z0, fx, fz) = net.frameAt(i, at(u));
      final y0 = h(u);
      var t = 0.0, over = 0.0;
      while (t < 12) {
        t += 0.01;
        final x = x0 + fx * dir * vh * t, z = z0 + fz * dir * vh * t;
        final yy = y0 + vh * m * t - g / 2 * t * t;
        Map<String, Object?> ends(double y, {double? on, double? impact}) => {
          'speed': v,
          'speedKmh': (v * 3.6).round(),
          'leaves': round4(at(u)),
          'at': _p3(x, y, z),
          'distance': round4(vh * t),
          'airtime': round4(t),
          'height': round4(over),
          'onRoad': on != null,
          if (on != null) 'lands': round4(on),
          if (impact != null) 'impact': round4(impact) else 'offArea': true,
        };
        if (x.abs() > d.widthM / 2 || z.abs() > d.depthM / 2) return ends(yy);
        final sp = net.spot(i, x, z);
        final sc = net.sectionAt(i, sp.s);
        final on =
            sp.o > -sc.left &&
            sp.o < sc.right &&
            sp.s < len - 0.01 &&
            sp.s > 0.01;
        final ground = on
            ? streetSurfaceAt(d, net, i, sp.s, sp.o)
            : groundHeight(d, x, z);
        over = math.max(over, yy - ground);
        if (yy > ground) continue;
        if (t < 0.15) return null;
        final run = on
            ? (y((sp.s + by).clamp(0, len)) - y((sp.s - by).clamp(0, len))) /
                  (2 * by) *
                  dir
            : 0.0;
        return ends(
          ground,
          on: on ? sp.s : null,
          impact: math.max(
            0,
            (vh * run - (vh * m - g * t)) / math.sqrt(1 + run * run),
          ),
        );
      }
      return null;
    }

    final flights = <Map<String, Object?>>[];
    for (final v in crestSpeeds) {
      for (var u = by; u < long; u += by) {
        final m = slope(u);
        if (-bend(u) * v * v / (1 + m * m) <= g) continue;
        if (flight(v, u) case final f?) {
          flights.add(f);
          break;
        }
      }
    }
    final (lx, lz, fx, fz) = net.frameAt(i, at(lip));
    return {
      'way': dir > 0 ? 'forward' : 'backward',
      'lip': round4(at(lip)),
      'lipAt': _p3(lx, h(lip), lz),
      'direction': [round4(fx * dir), 0, round4(fz * dir)],
      'angle': round4(
        math.atan(
              [for (var u = by; u < lip + 4 && u < long; u += by) slope(u)]
                  .reduce(math.max),
            ) *
            180 /
            math.pi,
      ),
      'airKmh': round4(math.sqrt(g / sharpest) * 3.6),
      'flights': flights,
    };
  }

  return [
    for (final (a, b, c) in net.crests(i))
      {
        'kind': c.kind.name,
        'from': round4(a),
        'to': round4(b),
        'height': round4(c.height),
        'ways': [
          if (c.kind == CrestKind.crest || !c.back) way(a, b, 1),
          if (c.kind == CrestKind.crest || c.back) way(a, b, -1),
        ],
      },
  ];
}

/// Street [i]'s guardrails: each run of rail along each side (`right`:
/// right of the way it is laid), as points every metre or so along it
/// (`s`; x, the rail's foot height (its road's surface, its pavement's on
/// a street with them), z; and the land's height under it, where its
/// posts reach down to). A run stops where another street's road or
/// pavement comes within a metre and a half (a junction, a slip road),
/// and at the area's edge.
List<({bool right, List<(double, double, double, double, double)> points})>
streetRails(RoomDesign d, StreetNet net, int i) {
  final st = net.streets[i];
  final out =
      <({bool right, List<(double, double, double, double, double)> points})>[];
  final hills = net.hills(i).any((h) => h.$3.rail) ? hillLandOf(d) : null;
  if (st.rails == StreetRails.none && hills == null) return out;
  final len = net.length(i);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final n = math.max(2, len.ceil());
  for (final right in const [false, true]) {
    final all = st.rails.on(right: right);
    if (!all && hills == null) continue;
    var run = <(double, double, double, double, double)>[];
    void flush() {
      if (run.length >= 2) out.add((right: right, points: run));
      run = [];
    }

    // (Every metre or so, and each gap's two ends and its middle.)
    final gaps = [
      for (final g in st.railGaps)
        if (g.side.on(right: right) && g.from < len) g,
    ];
    final stations = <double>{
      for (var k = 0; k <= n; k++) len * k / n,
      for (final g in gaps) ...[
        g.from,
        (g.from + math.min(g.to, len)) / 2,
        if (g.to < len) g.to,
      ],
    }.toList()..sort();
    for (final s in stations) {
      // (And along a mountain road's drop.)
      if (gaps.any((g) => s > g.from && s < g.to) ||
          (!all && !hills!.rail(i, s, right: right))) {
        flush();
        continue;
      }
      final (x, z, fx, fz) = net.frameAt(i, s);
      final sc = net.sectionAt(i, s);
      final o = right
          ? sc.right + st.walk + railOut
          : -(sc.left + st.walk + railOut);
      final px = x - fz * o, pz = z + fx * o;
      var clear = px.abs() < hw - 0.2 && pz.abs() < hd - 0.2;
      // (Round a fork and its street as round one road: only the sides
      // that face each other stop.)
      final skip = net.hasForks ? net.forkFar(i, s, right: right) : null;
      if (clear && net.othersOuter(i, px, pz, past: 0, skip: skip) < 1.5) {
        // (One passing well over or under it does not meet it.)
        final here = streetSurfaceAt(d, net, i, s);
        for (var j = 0; j < net.streets.length && clear; j++) {
          if (j == i || (skip?.contains(j) ?? false)) continue;
          if (net.outerOf(j, px, pz) >= 1.5) continue;
          final there = streetSurfaceAt(d, net, j, net.spot(j, px, pz).s);
          if ((there - here).abs() < 2) clear = false;
        }
      }
      // (A slip road's taper: none where it is still narrower than its
      // lane, beside its street.)
      if (clear && net.slipGrown(i, s) < 1) clear = false;
      if (clear &&
          net.isOffLand(i, s) &&
          deckOpen(d, net, i, s, right: right)) {
        clear = false;
      }
      // (In a tunnel its walls stand there.)
      if (clear &&
          net.tunnels(i).any((t) => s > t.$1 - 0.4 && s < t.$2 + 0.4)) {
        clear = false;
      }
      if (!clear) {
        flush();
        continue;
      }
      final foot =
          streetSurfaceAt(d, net, i, s, o) -
          streetLift +
          (st.walk > 0 ? math.max(0.0, st.kerb) : 0.0);
      final ground = net.isOffLand(i, s)
          ? foot
          : landAtGrid(
              d,
              (px + hw) / RoomDesign.cell,
              (pz + hd) / RoomDesign.cell,
            );
      run.add((s, px, foot, pz, math.min(ground, foot)));
    }
    flush();
  }
  return out;
}

/// Where the piers of street [i]'s bridge from [a] to [b] (metres along
/// it) stand: its middle on a short bridge, else every 14 m or less from
/// 3 m in at each end (where its embankments hold it); one under the
/// deck's middle on a narrow deck (under 10 m) or two; each left out
/// where it would stand on a road or a pavement, or past the area's
/// edge: (x, z, foot height, top height (the deck's underside), and the
/// way along the street fx, fz).
List<(double, double, double, double, double, double)> bridgePiers(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b,
) {
  if (net.streets[i].viaduct != null) return viaductPiers(d, net, i, a, b);
  final out = <(double, double, double, double, double, double)>[];
  final inner = b - a - 6;
  if (inner <= 0) return out;
  final n = math.max(1, (inner / 14).ceil());
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final along = inner < 14
      ? [(a + b) / 2]
      : [for (var k = 0; k <= n; k++) a + 3 + inner * k / n];
  for (final s in along) {
    if (deckCarried(net, i, s)) continue;
    final (x, z, fx, fz) = net.frameAt(i, s);
    final (l, r) = bridgeEdges(net, i, s);
    final w = l + r;
    final mid = (r - l) / 2;
    final os = w < 10 ? [mid] : [mid - w * 0.3, mid + w * 0.3];
    for (final o in os) {
      final top = streetSurfaceAt(d, net, i, s, o) - streetLift - bridgeDeck;
      final px = x - fz * o, pz = z + fx * o;
      if (px.abs() > hw - 0.5 || pz.abs() > hd - 0.5) continue;
      // (Clear of every road and pavement round its foot.)
      var clear = true;
      for (final (ex, ez) in const [
        (0.0, 0.0),
        (1.0, 1.0),
        (1.0, -1.0),
        (-1.0, 1.0),
        (-1.0, -1.0),
      ]) {
        if (net.outer(px + ex * bridgePier, pz + ez * bridgePier, past: 0) <
            0.3) {
          clear = false;
        }
      }
      if (!clear) continue;
      final foot =
          landAtGrid(
            d,
            (px + hw) / RoomDesign.cell,
            (pz + hd) / RoomDesign.cell,
          ) -
          0.3;
      if (top - foot < 0.5) continue;
      out.add((px, pz, foot, top, fx, fz));
    }
  }
  return out;
}
