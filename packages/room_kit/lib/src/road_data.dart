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
    List<double> point(double s, double o) {
      final (x, z, fx, fz) = net.frameAt(i, s);
      final px = x - fz * o, pz = z + fx * o;
      return _p3(px, y(px, pz), pz);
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
          return (w, inner + sign * w / 2);
        }

        // Its runs along the street (where it is over 5 cm wide).
        final runs = <List<double>>[];
        var was = false;
        for (final s in ss) {
          final on = laneAt(s).$1 > 0.05;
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
            'full': full.isEmpty
                ? null
                : [round4(full.first), round4(full.last)],
          });
        }
      }
    }

    // The ends: where each is, which way it leaves the road, its lanes.
    Map<String, Object?> end(bool atStart) {
      final s = atStart ? 0.0 : len;
      final (x, z, fx, fz) = net.frameAt(i, s);
      final ox = atStart ? -fx : fx, oz = atStart ? -fz : fz;
      final l = net.lanesAt(i, s);
      final sc = st.section(l);
      // (On another street's road: it joins it there.)
      Map<String, Object?>? joins;
      for (var j = 0; j < net.streets.length; j++) {
        if (j == i || net.roadOf(j, x, z) > 0) continue;
        joins = {'street': net.streets[j].id, 's': round4(net.spot(j, x, z).s)};
        break;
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
        'position': _p3(x, y(x, z), z),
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
                'curveKmh': math.min(speed.kmh, curveKmh(p.radius)),
            },
        ],
      'lanes': lanes,
      'ends': [end(true), end(false)],
      'crossings': [
        for (final (a, b) in net.crossings(i)) [round4(a), round4(b)],
      ],
      'marks': marks,
    });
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
