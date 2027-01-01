def ed(p,pairs):
    s=open(p).read()
    for a,b in pairs:
        assert s.count(a)==1,(p,a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
K='packages/room_kit/lib/src/'
ed(K+'buildings.dart',[
("    this.roofFence = false,\n","    this.roofFence = false,\n    this.doorsAlong = 0,\n"),
("  /// A bar fence round a flat roof, inside its parapet.","  /// Cells a school entrance and a clock tower are moved along the front\n  /// from its middle (to the right as it is drawn from the front; below 0,\n  /// to the left), as far as the front has room ([BuildingPlan.doorsAt]).\n  final int doorsAlong;\n\n  /// A bar fence round a flat roof, inside its parapet."),
("    bool? roofFence,\n","    bool? roofFence,\n    int? doorsAlong,\n"),
("    roofFence: roofFence ?? this.roofFence,\n","    roofFence: roofFence ?? this.roofFence,\n    doorsAlong: doorsAlong ?? this.doorsAlong,\n"),
("    if (roofFence) 'roofFence': true,\n","    if (roofFence) 'roofFence': true,\n    if (doorsAlong != 0) 'doorsAlong': doorsAlong,\n"),
("      roofFence: j['roofFence'] == true,\n","      roofFence: j['roofFence'] == true,\n      doorsAlong: whole('doorsAlong', 0),\n"),
("      other.roofFence == roofFence &&\n","      other.roofFence == roofFence &&\n      other.doorsAlong == doorsAlong &&\n"),
("      roofFence,\n      paving,","      roofFence,\n      doorsAlong,\n      paving,"),
("    floors: floors.clamp(1, maxFloors).toInt(),\n","    floors: floors.clamp(1, maxFloors).toInt(),\n    doorsAlong: doorsAlong.clamp(-maxSize ~/ 2, maxSize ~/ 2).toInt(),\n"),
("""    final (x0, x1, _, _) = body(0);
    final c = (x0 + x1) / 2;
    const step = pairWidth + pairPost;
""","""    final c = doorsAt;
    const step = pairWidth + pairPost;
"""),
("      if (x1 - x0 >= 9.5) ...[","      if (_threePairs) ...["),
("""    final (x0, x1, _, _) = body(0);
    final c = (x0 + x1) / 2;
    final half = math.min(3.8, (x1 - x0) / 2 - 1.2);
    return (c - half, c + half);""","""    final c = doorsAt;
    return (c - _towerHalf, c + _towerHalf);"""),
("  /// A school entrance's doors: each pair's key","""  bool get _threePairs => body(0).$2 - body(0).$1 >= 9.5;
  double get _towerHalf => math.min(3.8, (body(0).$2 - body(0).$1) / 2 - 1.2);

  /// The middle of a school entrance and a clock tower along the front:
  /// the front's own, moved by [AreaBuilding.doorsAlong] as far as there
  /// is wall for them.
  double get doorsAt {
    final (x0, x1, _, _) = body(0);
    final pairs = _threePairs ? 3 : 1;
    final doors = pairs * (pairWidth + pairPost) / 2 - pairPost / 2 + 0.9;
    final half = math.max(
      entrance ? doors : 0.0,
      clockTower ? _towerHalf : 0.0,
    );
    final room = math.max(0.0, (x1 - x0) / 2 - half - 0.4);
    return (x0 + x1) / 2 +
        (b.doorsAlong * RoomDesign.cell).clamp(-room, room).toDouble();
  }

  /// A school entrance's doors: each pair's key"""),
])
ed('apps/character_creator/lib/src/rooms/room_buildings.dart',[
("      walled ? 'Gate' : 'Shutter',","      walled\n          ? 'Gate'\n          : fronted && b.ground == GroundFloor.entrance\n          ? 'Front doors'\n          : 'Shutter',"),
("""    if (walled)
      flag(
        'Corner towers',""","""    if (fronted &&
        (b.ground == GroundFloor.entrance || BuildingPlan(b).clockTower))
      NumberRow(
        'Doors along the front',
        id: '$id:doorsAlong',
        value: b.doorsAlong.toDouble().clamp(
          -b.width / 2,
          b.width / 2,
        ),
        min: -b.width / 2,
        max: b.width / 2,
        steps: b.width,
        format: (v) => v == 0
            ? 'Middle'
            : '${_m(v.abs() * RoomDesign.cell)} ${v < 0 ? 'left' : 'right'}',
        onChanged: (v) => set(b.copyWith(doorsAlong: v.round())),
      ),
    if (walled)
      flag(
        'Corner towers',"""),
("""        'Lit band round the roof',
        'crown',
        b.crown,
        (v) => b.copyWith(crown: v),
      ),""","""        'Lit band round the roof',
        'crown',
        b.crown,
        (v) => b.copyWith(crown: v),
      ),
      if (b.form == BuildingForm.box) ...[
        flag(
          'Clock tower',
          'clockTower',
          b.clockTower,
          (v) => b.copyWith(clockTower: v),
        ),
        flag(
          'Fence round the roof',
          'roofFence',
          b.roofFence,
          (v) => b.copyWith(roofFence: v),
        ),
      ],"""),
])
