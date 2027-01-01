exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
edit('lib/src/design.dart',[
("    this.trim = WallTrim.none,\n","    this.trim = WallTrim.none,\n    this.lamps = RoomLamps.standard,\n"),
("""  final WallTrim trim;

  /// Snow lying""","""  final WallTrim trim;

  /// How bright its lamps are, how far they reach and how much light it
  /// has of its own ([RoomLamps]). Indoor rooms only.
  final RoomLamps lamps;

  /// Snow lying"""),
("    WallTrim? trim,\n","    WallTrim? trim,\n    RoomLamps? lamps,\n"),
("      trim: trim ?? this.trim,\n","      trim: trim ?? this.trim,\n      lamps: lamps ?? this.lamps,\n"),
("    if (!trim.plain && !outdoor) 'wallTrim': trim.toJson(),\n","    if (!trim.plain && !outdoor) 'wallTrim': trim.toJson(),\n    if (lamps != RoomLamps.standard && !outdoor) 'lamps': lamps.toJson(),\n"),
("      trim: outdoor ? WallTrim.none : WallTrim.fromJson(j['wallTrim']),\n","      trim: outdoor ? WallTrim.none : WallTrim.fromJson(j['wallTrim']),\n      lamps: outdoor ? RoomLamps.standard : RoomLamps.fromJson(j['lamps']),\n"),
("      other.trim == trim &&\n      other.snow","      other.trim == trim &&\n      other.lamps == lamps &&\n      other.snow"),
("      trim,\n      snow,","      trim,\n      lamps,\n      snow,"),
("/// An indoor room's dressed walls: one side","""/// An indoor room's light: how bright its lamps are and how far they
/// reach (times what each lamp has of its own), and how much light the
/// room has without them (1: soft daylight, the floor already fully
/// lit; less: darker, so the lamps' pools show). [standard]: as every
/// room was.
class RoomLamps {
  const RoomLamps({this.brightness = 1, this.reach = 1, this.daylight = 1});
  static const standard = RoomLamps();
  final double brightness, reach, daylight;

  static const minBrightness = 0.1, maxBrightness = 3.0;
  static const minReach = 0.3, maxReach = 3.0;
  static const minDaylight = 0.1, maxDaylight = 1.0;
  static const brightnessStep = 0.1, reachStep = 0.1, daylightStep = 0.05;

  static double _on(double v, double low, double high, double step) {
    final n = (1 / step).round();
    return (v.clamp(low, high) * n).round() / n;
  }

  RoomLamps copyWith({double? brightness, double? reach, double? daylight}) =>
      RoomLamps(
        brightness: _on(
          brightness ?? this.brightness,
          minBrightness,
          maxBrightness,
          brightnessStep,
        ),
        reach: _on(reach ?? this.reach, minReach, maxReach, reachStep),
        daylight: _on(
          daylight ?? this.daylight,
          minDaylight,
          maxDaylight,
          daylightStep,
        ),
      );

  Map<String, Object?> toJson() => {
    if (brightness != 1) 'brightness': brightness,
    if (reach != 1) 'reach': reach,
    if (daylight != 1) 'daylight': daylight,
  };

  static RoomLamps fromJson(Object? j) => j is! Map
      ? standard
      : standard.copyWith(
          brightness: numOf(j['brightness'])?.toDouble(),
          reach: numOf(j['reach'])?.toDouble(),
          daylight: numOf(j['daylight'])?.toDouble(),
        );

  @override
  bool operator ==(Object other) =>
      other is RoomLamps &&
      other.brightness == brightness &&
      other.reach == reach &&
      other.daylight == daylight;

  @override
  int get hashCode => Object.hash(brightness, reach, daylight);
}

/// An indoor room's dressed walls: one side"""),
])
edit('lib/src/rules.dart',[("  if (out.outdoor && !out.trim.plain) out = out.copyWith(trim: WallTrim.none);\n","""  if (out.outdoor && !out.trim.plain) out = out.copyWith(trim: WallTrim.none);
  if (out.outdoor && out.lamps != RoomLamps.standard) {
    out = out.copyWith(lamps: RoomLamps.standard);
  }
""")])
edit('lib/src/room_sky.dart',[("  if (!d.outdoor) return (roomAmbient, roomSunColour);\n","""  if (!d.outdoor) {
    // (A room with less light of its own: [RoomLamps.daylight].)
    final k = d.lamps.daylight;
    if (k == 1) return (roomAmbient, roomSunColour);
    int dim(int c) {
      int ch(int sh) => ((c >> sh & 255) * k).round();
      return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    }

    return (dim(roomAmbient), dim(roomSunColour));
  }
""")])
edit('lib/src/catalogue.dart',[("""  /// How much stronger a beamed light is inside""","""  /// It in a room whose lamps are [lamps].
  LightTag inRoom(RoomLamps lamps) => lamps.brightness == 1 && lamps.reach == 1
      ? this
      : LightTag(
          x,
          y,
          z,
          colour: colour,
          range: range * lamps.reach,
          power: power * lamps.brightness,
          beam: beam,
        );

  /// How much stronger a beamed light is inside""")])
edit('lib/src/sky_build.dart',[("""  final sky = SkyLook.of(d);
  int bright(""","""  // (Indoors there is no sky: the room's own light and its way.)
  if (!d.outdoor) {
    return {
      'multiply': colourHex(colour(1)),
      'tint': colourHex(colour(1 / strength)),
      'strength': round4(strength),
      'direction': [
        round4(roomSunDirection.x),
        round4(roomSunDirection.y),
        round4(roomSunDirection.z),
      ],
      'colour': colourHex(sun),
    };
  }
  final sky = SkyLook.of(d);
  int bright(""")])
edit('lib/src/build.dart',[
("""      // (Outdoors: the light under its sky, dimmer and cooler at dusk.)
      if (d.outdoor)
        'light': {""","""      // (Outdoors: the light under its sky, dimmer and cooler at dusk;
      // indoors: a room's own that is not the plain daylight.)
      if (d.outdoor || d.lamps.daylight != 1)
        'light': {"""),
("""        ).transformed3(Vector3(l.x, l.y, l.z)),
        l,
        on: o.flag('on'),""","""        ).transformed3(Vector3(l.x, l.y, l.z)),
        l.inRoom(d.lamps),
        on: o.flag('on'),"""),
("""          ..position.setValues(x, y, z)
          ..rotation.setFrom(rot);
    final wall = t.mount""","""          ..position.setValues(x, y, z)
          ..rotation.setFrom(rot);
    // (Its lamp as it is in this room, for a game that lights it.)
    if (t.tags.light case final l? when d.lamps != RoomLamps.standard) {
      if (part.extras['logic'] case final Map logic) {
        part.extras['logic'] = {
          ...logic.cast<String, Object?>(),
          'light': l.inRoom(d.lamps).toJson(),
        };
      }
    }
    final wall = t.mount"""),
])
edit('lib/src/glb_export.dart',[
("            if (!d.trim.plain) 'wallTrim': d.trim.toJson(),\n","""            if (!d.trim.plain) 'wallTrim': d.trim.toJson(),
            // (The lamps' brightness and reach, already in each lamp's own
            // `light`, and the room's own light, already baked in.)
            if (d.lamps != RoomLamps.standard) ...{
              'lamps': d.lamps.toJson(),
              if (!d.outdoor) 'light': ?m.root.extras['light'],
            },
"""),
])
for p in ['room_stage','room_walk']:
    q='../../apps/character_creator/lib/src/rooms/%s.dart'%p
    sc='_scene' if p=='room_stage' else 'scene'
    edit(q,[("          %s\n            ..sky = 0x00000000\n            ..ambient = roomAmbient\n            ..sunColor = roomSunColour\n"%sc,"          final (ambient, sun) = outdoorLight(d);\n          %s\n            ..sky = 0x00000000\n            ..ambient = ambient\n            ..sunColor = sun\n"%sc)])
edit('../../apps/character_creator/lib/src/rooms/room_tabs.dart',[
("""/// The walls' second finish and mouldings ([WallTrim]).
""","""/// A room's lamps and its own light ([RoomLamps]).
List<PageRow> _lampRows(RoomCtx ctx) {
  final d = ctx.d, l = d.lamps;
  String percent(double v) => '${(v * 100).round()}%';
  NumberRow row(
    String label,
    String id,
    double value,
    double min,
    double max,
    double step,
    RoomLamps Function(double v) apply,
    String help,
  ) => NumberRow(
    label,
    id: id,
    value: value,
    min: min,
    max: max,
    steps: ((max - min) / step).round(),
    format: percent,
    help: help,
    onChanged: (v) => ctx.set(d.copyWith(lamps: apply(v))),
  );
  return [
    HeadingRow('Light'),
    row(
      'Room light',
      'daylight',
      l.daylight,
      RoomLamps.minDaylight,
      RoomLamps.maxDaylight,
      RoomLamps.daylightStep,
      (v) => l.copyWith(daylight: v),
      'The light it has without its lamps: turn it down so they show',
    ),
    row(
      'Lamp brightness',
      'lampBrightness',
      l.brightness,
      RoomLamps.minBrightness,
      RoomLamps.maxBrightness,
      RoomLamps.brightnessStep,
      (v) => l.copyWith(brightness: v),
      'Every lamp in the room',
    ),
    row(
      'Lamp reach',
      'lampReach',
      l.reach,
      RoomLamps.minReach,
      RoomLamps.maxReach,
      RoomLamps.reachStep,
      (v) => l.copyWith(reach: v),
      'How far every lamp lights: less keeps a small room in pools',
    ),
  ];
}

/// The walls' second finish and mouldings ([WallTrim]).
"""),
("    if (!d.outdoor) ..._wallTrimRows(ctx),\n","    if (!d.outdoor) ...[..._lampRows(ctx), ..._wallTrimRows(ctx)],\n"),
])
edit('../../apps/clip_studio/lib/src/scene.dart',[("      place = BuiltPlace(_roomScene()..root.add(room.root));","""      // (Lit as the room itself is.)
      final (ambient, sun) = outdoorLight(room.model.design);
      place = BuiltPlace(
        _roomScene()
          ..ambient = ambient
          ..sunColor = sun
          ..root.add(room.root),
      );""")])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
