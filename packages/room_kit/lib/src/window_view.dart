/// What a building's window shows and what is on it ([WindowView]): the
/// painted room every lit window has, a dark pane, or real glass with a
/// shallow piece of room behind it, like a shop's display (building_
/// build.dart, window_build.dart builds them). It only has to look like
/// the same room as the one inside, which is a room of its own with the
/// same style of window ([RoomOpening], the glass styles).
library;

import 'design.dart' show colourFromHex, colourHex;
import 'read.dart';

/// What is behind a window's glass.
enum WindowShows {
  /// As the building has it: a painted room picked for it, lit at night,
  /// or one of the few left dark.
  usual('As it comes'),

  /// Dark at night too.
  dark('Dark'),

  /// The painted room, lit at night (never one of the dark ones).
  painted('Painted room'),

  /// Real glass, a shallow piece of room behind it.
  room('Room behind glass');

  const WindowShows(this.label);
  final String label;
}

/// The light in a window's piece of room.
enum WindowLight {
  none('Unlit', 0xFF5A6478, 0),
  warm('Warm', 0xFFFFCB86, 1),
  dim('Dim', 0xFFE09A58, 0.45),
  cold('Cold', 0xFFBFE0E4, 0.95),
  screen('Screen', 0xFF7FA6E8, 0.6);

  const WindowLight(this.label, this.colour, this.power);
  final String label;
  final int colour;
  final double power;
}

/// What can be on a window, seen from both sides.
enum WindowThing {
  boards('Boards');

  const WindowThing(this.label);
  final String label;

  /// Those named in [j] (a list), in the enum's order.
  static List<WindowThing> listFrom(Object? j) => [
    for (final w in values)
      if (j is List && j.contains(w.name)) w,
  ];
}

/// Something in a window's piece of room: a room object of [type]
/// ([value]: its state, null: its first, a light on), its middle [x]
/// metres right of the window's middle seen from outside and [back]
/// metres behind the glass, turned [turn] degrees (0: its front to the
/// glass); [on]: standing on the one before it in the list.
class WindowItem {
  const WindowItem(
    this.type, {
    this.x = 0,
    this.back = 0.6,
    this.turn = 0,
    this.value,
    this.colourway,
    this.on = false,
  });
  final String type;
  final double x, back, turn;
  final String? value, colourway;
  final bool on;

  Map<String, Object?> toJson() => {
    'type': type,
    'x': x,
    'back': back,
    if (turn != 0) 'turn': turn,
    'value': ?value,
    'colourway': ?colourway,
    if (on) 'on': true,
  };

  static WindowItem? fromJson(Object? j) {
    if (j is! Map || j['type'] is! String) return null;
    double n(String k, double or) => numOf(j[k])?.toDouble() ?? or;
    return WindowItem(
      j['type'] as String,
      x: n('x', 0).clamp(-3, 3),
      back: n('back', 0.6).clamp(0, 3),
      turn: n('turn', 0) % 360,
      value: j['value'] is String ? j['value'] as String : null,
      colourway: j['colourway'] is String ? j['colourway'] as String : null,
      on: j['on'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WindowItem && '${other.toJson()}' == '${toJson()}';

  @override
  int get hashCode => '${toJson()}'.hashCode;
}

/// Where someone can be behind a window: a place for a game's character
/// ([seat]: how high they sit, 0: standing), as [WindowItem] places
/// things. Nobody is built there: the file has a node with its place.
class WindowPerson {
  const WindowPerson({
    this.x = 0,
    this.back = 0.8,
    this.turn = 0,
    this.seat = 0,
  });
  final double x, back, turn, seat;

  Map<String, Object?> toJson() => {
    'x': x,
    'back': back,
    if (turn != 0) 'turn': turn,
    if (seat > 0) 'seat': seat,
  };

  static WindowPerson? fromJson(Object? j) {
    if (j is! Map) return null;
    double n(String k, double or) => numOf(j[k])?.toDouble() ?? or;
    return WindowPerson(
      x: n('x', 0).clamp(-3, 3),
      back: n('back', 0.8).clamp(0, 3),
      turn: n('turn', 0) % 360,
      seat: n('seat', 0).clamp(0, 1.2),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WindowPerson && '${other.toJson()}' == '${toJson()}';

  @override
  int get hashCode => '${toJson()}'.hashCode;
}

/// One window of a building ([AreaBuilding.windows]).
class WindowView {
  const WindowView({
    this.shows = WindowShows.usual,
    this.light = WindowLight.warm,
    this.depth = 1.5,
    this.walls = 0xFF8C8068,
    this.floor = 0xFF6A5442,
    this.things = const [],
    this.person,
    this.on = const [],
  });
  final WindowShows shows;

  /// The piece of room: its light, how deep it is (metres), the colours
  /// of its walls and floor, what stands in it (at most [maxThings]),
  /// where someone can be.
  final WindowLight light;
  final double depth;
  final int walls, floor;
  final List<WindowItem> things;
  final WindowPerson? person;

  /// What is on the window.
  final List<WindowThing> on;

  static const maxThings = 4, minDepth = 0.6, maxDepth = 2.5;

  bool get isUsual => shows == WindowShows.usual && on.isEmpty;

  WindowView copyWith({
    WindowShows? shows,
    WindowLight? light,
    double? depth,
    int? walls,
    int? floor,
    List<WindowItem>? things,
    WindowPerson? Function()? person,
    List<WindowThing>? on,
  }) => WindowView(
    shows: shows ?? this.shows,
    light: light ?? this.light,
    depth: depth ?? this.depth,
    walls: walls ?? this.walls,
    floor: floor ?? this.floor,
    things: things ?? this.things,
    person: person == null ? this.person : person(),
    on: on ?? this.on,
  );

  Map<String, Object?> toJson() => {
    'shows': shows.name,
    if (shows == WindowShows.room) ...{
      'light': light.name,
      'depth': depth,
      'walls': colourHex(walls),
      'floor': colourHex(floor),
      if (things.isNotEmpty) 'things': [for (final t in things) t.toJson()],
      'person': ?person?.toJson(),
    },
    if (on.isNotEmpty) 'on': [for (final w in on) w.name],
  };

  static WindowView? fromJson(Object? j) {
    if (j is! Map) return null;
    const plain = WindowView();
    T named<T extends Enum>(List<T> all, Object? v, T or) =>
        all.where((e) => e.name == v).firstOrNull ?? or;
    return WindowView(
      shows: named(WindowShows.values, j['shows'], plain.shows),
      light: named(WindowLight.values, j['light'], plain.light),
      depth: (numOf(j['depth'])?.toDouble() ?? plain.depth).clamp(
        minDepth,
        maxDepth,
      ),
      walls: 0xFF000000 | (colourFromHex(j['walls']) ?? plain.walls),
      floor: 0xFF000000 | (colourFromHex(j['floor']) ?? plain.floor),
      things: [
        if (j['things'] case final List l)
          for (final t in l.take(maxThings)) ?WindowItem.fromJson(t),
      ],
      person: WindowPerson.fromJson(j['person']),
      on: WindowThing.listFrom(j['on']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WindowView && '${other.toJson()}' == '${toJson()}';

  @override
  int get hashCode => '${toJson()}'.hashCode;
}
