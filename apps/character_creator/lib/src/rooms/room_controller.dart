import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter/foundation.dart';
import 'package:car_kit/car_kit.dart' show carTypeFor, roomCarCompanions;
import 'package:room_kit/room_kit.dart';

import '../saved_library.dart';
import 'room_history.dart';

export 'ready_rooms.dart';

/// The room being made, with undo and redo, and what the hand holds in
/// Place: an object or a door or window, picked from a grid or picked up
/// from the room. A door or window in hand rides the cursor along the
/// nearest wall; the room on show has it cut in where it would go. In
/// Logic: the thing picked ([logicPick]), its state, its links (made by
/// pointing the cursor at their targets), its contents and its text.
class RoomController extends ChangeNotifier with SaveSlots {
  RoomController([RoomDesign? start])
    : _design = repairRoom(start ?? startRoom);

  RoomDesign _design;
  static const history = 100;
  final _undo = RoomSteps(history);
  final _redo = RoomSteps(history);

  RoomDesign get design => _design;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// The building being changed on the Buildings page (its id; null or
  /// gone: the first one).
  String? building;

  /// The window being changed on the Buildings page (its number).
  int window = 0;
  void pickWindow(int n) {
    window = n;
    notifyListeners();
  }

  /// Makes [id] the building being changed.
  void pickBuilding(String id) {
    building = id;
    notifyListeners();
  }

  /// The tree or cliff wall the Surroundings page is changing (an id;
  /// null: the first).
  String? lining;

  /// Makes [id] the wall being changed.
  void pickLining(String id) {
    lining = id;
    notifyListeners();
  }

  /// The style of object the Objects page shows (null: every one).
  ObjectStyle? showStyle;

  /// Shows only objects of style [s] on the Objects page (null: all).
  void pickStyle(ObjectStyle? s) {
    showStyle = s;
    notifyListeners();
  }

  /// The moving platform the Platforms page is changing (an id; null or
  /// gone: the first).
  String? platform;

  /// Makes [id] the platform being changed.
  void pickPlatform(String id) {
    platform = id;
    notifyListeners();
  }

  /// What a change could not do, in words (shown once, then cleared).
  String? problem;

  /// What a change took away with it, in words (windows of a room going
  /// outdoors...; shown once, then cleared).
  String? notice;

  /// Changes the room to [next] (made whole first).
  void set(RoomDesign next) => _setTo(next, repairRoom(next));

  /// The room becomes [d]: [next] made whole.
  void _setTo(RoomDesign next, RoomDesign d) {
    if (d == _design) {
      notifyListeners();
      return;
    }
    final gone = _gone(_design, next, d);
    if (gone.isNotEmpty) {
      notice = 'Taken away: ${gone.join(', ')}. Undo brings it all back';
    }
    _undo.add(_design, slot);
    _redo.clear();
    _design = d;
    // (A smaller room: the cursor stays in it.)
    clampCursor();
    notifyListeners();
  }

  /// What of [had] a change took away that nobody asked to go: still in
  /// [next] as it was asked for, but not in [now], the room it came to
  /// (windows of a room going outdoors, a closed road's street). Named,
  /// the first few.
  static List<String> _gone(RoomDesign had, RoomDesign next, RoomDesign now) {
    final out = <String, int>{};
    void lost(String name) => out[name] = (out[name] ?? 0) + 1;
    void ids<T>(
      List<T> Function(RoomDesign d) of,
      String Function(T v) id,
      String Function(T v) name,
    ) {
      final mine = {for (final v in of(had)) id(v)};
      final left = {for (final v in of(now)) id(v)};
      for (final v in of(next)) {
        if (mine.contains(id(v)) && !left.contains(id(v))) lost(name(v));
      }
    }

    ids((d) => d.openings, (o) => o.id, (o) {
      if (o.kind == OpeningKind.window) return 'window';
      return had.outdoor ? 'gateway' : 'door';
    });
    ids(
      (d) => d.objects,
      (o) => o.id,
      (o) => (roomObjectType(o.type)?.label ?? 'thing').toLowerCase(),
    );
    ids((d) => d.decks, (k) => k.id, (_) => 'deck');
    // (A deck's stairs, of a deck still there.)
    ids(
      (d) => [
        for (final k in d.decks)
          if (now.decks.any((n) => n.id == k.id))
            for (final s in k.stairs) '${k.id} ${s.id}',
      ],
      (s) => s,
      (_) => 'stairs',
    );
    ids((d) => d.pits, (p) => p.id, (_) => 'pit');
    ids(
      (d) => [
        for (final p in d.pits)
          if (now.pit(p.id) != null)
            for (final s in p.stairs) '${p.id} ${s.id}',
      ],
      (s) => s,
      (_) => 'stairs',
    );
    ids((d) => d.areas, (a) => a.id, (_) => 'ground patch');
    ids((d) => d.paths, (p) => p.id, (_) => 'path');
    ids((d) => d.streets, (s) => s.id, (_) => 'street');
    ids((d) => d.tracks, (t) => t.id, (_) => 'race track');
    ids((d) => d.arenas, (a) => a.id, (_) => 'arena');
    ids((d) => d.buildings, (b) => b.id, (_) => 'building');
    ids((d) => d.fenceRuns, (f) => f.id, (_) => 'fence');
    ids((d) => d.closures, (c) => c.id, (_) => 'road closure');
    ids((d) => d.linings, (l) => l.id, (l) => l.kind.label.toLowerCase());
    ids((d) => d.landforms, (f) => f.id, (_) => 'level or ramp');
    ids(
      (d) => d.waters,
      (w) => w.id,
      (w) => w.kind == WaterKind.sea ? 'sea' : 'lake or river',
    );
    for (var i = now.marks.length; i < next.marks.length; i++) {
      if (i < had.marks.length) lost('marked spot');
    }
    void flag(bool Function(RoomDesign d) on, String name) {
      if (on(had) && on(next) && !on(now)) lost(name);
    }

    flag((d) => d.terrain != null, 'terrain');
    flag((d) => d.cut.isNotEmpty, 'floor plan');
    flag((d) => d.rough, 'rough rock walls');
    flag((d) => d.crumbled, 'crumbled walls');
    flag((d) => d.vaulted && !d.rough && !d.crumbled, 'arched ceiling');
    flag((d) => d.wires, 'wires');
    final all = [
      for (final e in out.entries)
        e.value == 1 ? e.key : '${e.key} \u00d7${e.value}',
    ];
    return all.length <= 5
        ? all
        : [...all.take(4), '${all.length - 4} more kinds of things'];
  }

  /// [next] only if nothing in it is lost or moved on the way (an object,
  /// an opening, a deck or its stairs that would no longer fit, a floor
  /// plan that is not whole): false, and [problem] says why.
  bool setKeeping(RoomDesign next, String why) {
    final d = repairRoom(next);
    if (!_whole(d, next)) {
      refuse(why);
      return false;
    }
    _setTo(next, d);
    return true;
  }

  /// Whether [a] is [b], but for what their flights stand on (found anew
  /// when the deck under a flight's foot moves or is taken away).
  static bool _sameDecks(List<RoomDeck> a, List<RoomDeck> b) {
    List<RoomDeck> bare(List<RoomDeck> list) => [
      for (final k in list)
        k.copyWith(stairs: [for (final s in k.stairs) s.copyWith(base: 0)]),
    ];
    return listEquals(bare(a), bare(b));
  }

  /// Says why something could not be done.
  void refuse(String why) {
    problem = why;
    notifyListeners();
  }

  /// Starts again from [d] (a loaded room): history cleared, hand empty.
  void load(RoomDesign d) {
    _undo.clear();
    _redo.clear();
    _design = repairRoom(d);
    notice = null;
    _letGo();
    chosenMark = null;
    building = null;
    logicPick = null;
    cursorLevel = 0;
    clampCursor();
    notifyListeners();
  }

  /// The room under the hand is another one (loaded, undone, redone):
  /// nothing of the one before stays in hand, and a brush stroke ends.
  void _letGo() {
    held = null;
    heldOpening = null;
    heldSpot = null;
    heldMark = null;
    _incoming = const [];
    endStroke();
  }

  void _step(RoomSteps from, RoomSteps to) {
    if (from.isEmpty) return;
    final (d, s) = from.takeLast(_design);
    to.add(_design, slot);
    _design = d;
    slot = s;
    _letGo();
    clampCursor();
    notifyListeners();
  }

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void rename(String name) {
    final n = name.trim();
    if (n.isEmpty || n == _design.name) return;
    set(_design.copyWith(name: n));
  }

  // ---- Place

  /// What is in hand (null: nothing): an object not in the room yet.
  PlacedObject? held;

  /// The links to what is in hand, from things still in the room: put
  /// back when it goes down again (a move keeps them; letting go of it
  /// loses them, as it is gone).
  List<(String, RoomLink)> _incoming = const [];

  /// The cursor's cell, and the level it is on (0 the floor, 1 a deck).
  int cursorX = 0, cursorZ = 0;
  int cursorLevel = 0;

  /// Puts the cursor on level [l] (a deck's only if the room has one).
  void setLevel(int l) {
    cursorLevel = _design.decks.isEmpty ? 0 : l.clamp(0, 1);
    notifyListeners();
  }

  /// The cursor's level as it is now (back to the floor once no deck is
  /// left).
  int get level => _design.decks.isEmpty ? 0 : cursorLevel;

  /// Puts a new [type] in hand (from the picture grid).
  void hold(String type) {
    final t = roomObjectType(type);
    if (t == null) return;
    heldOpening = null;
    _incoming = const [];
    held = PlacedObject(
      id: '',
      type: type,
      x: cursorX,
      z: cursorZ,
      tags: t.tags.names,
      state: t.tags.startState,
      value: t.tags.startValue,
    );
    clampCursor();
    notifyListeners();
  }

  /// Puts an Item Creator item in hand (its design's JSON): false if it
  /// cannot be built.
  bool holdItem(Map<String, Object?> item) {
    final type = itemTypeFor(item);
    if (type == null) return false;
    heldOpening = null;
    _incoming = const [];
    held = PlacedObject(id: '', type: type, x: cursorX, z: cursorZ, item: item);
    clampCursor();
    notifyListeners();
    return true;
  }

  /// Puts a moving platform made as [made] in hand.
  void holdPlatform(PlatformMade made) {
    heldOpening = null;
    _incoming = const [];
    held = platformObject(RoomPlatform.of(made))
        .copyWith(x: cursorX, z: cursorZ);
    clampCursor();
    notifyListeners();
  }

  /// Puts a Car Creator car in hand as scenery (its design's JSON, its
  /// damage in it): false if it cannot be built.
  bool holdCar(Map<String, Object?> car) {
    final type = carTypeFor(car);
    if (type == null) return false;
    heldOpening = null;
    _incoming = const [];
    held = PlacedObject(id: '', type: type, x: cursorX, z: cursorZ, car: car);
    clampCursor();
    notifyListeners();
    return true;
  }

  /// The cells the cursor covers: what is in hand, or one.
  (int, int) get cursorSize {
    final h = held;
    final t = h == null ? null : roomObjectType(h.type);
    return t?.footprint(h!.turn) ?? (1, 1);
  }

  void clampCursor() {
    final (w, d) = cursorSize;
    // (A thing bigger than the room keeps to its back left corner: it
    // shows that it does not fit.)
    cursorX = cursorX.clamp(0, math.max(0, _design.width - w));
    cursorZ = cursorZ.clamp(0, math.max(0, _design.depth - d));
  }

  void moveCursor(int dx, int dz) {
    cursorX += dx;
    cursorZ += dz;
    clampCursor();
    notifyListeners();
  }

  /// Whether what is in hand can go down where the cursor is.
  PlaceCheck? get check {
    final h = held;
    if (h == null) return null;
    final type = h.platform == null
        ? h.type
        : platformTypeAt(_design, h, cursorX, cursorZ, level: level);
    return checkPlace(_design, type, cursorX, cursorZ, h.turn, level: level);
  }

  /// The object the cursor is on (the top one on its level), if any.
  PlacedObject? get under {
    final hits = objectsAt(_design, cursorX, cursorZ, level: level);
    return hits.isEmpty ? null : hits.first;
  }

  /// Puts what is in hand down at the cursor: true if it went.
  bool place() {
    if (heldOpening != null) return _placeOpening();
    final h = held;
    if (h == null) return false;
    final (d, why) = placeObject(
      _design,
      h.type,
      cursorX,
      cursorZ,
      h.turn,
      id: h.id.isEmpty ? null : h.id,
      from: h,
      level: level,
    );
    if (d == null) {
      problem = why;
      notifyListeners();
      return false;
    }
    held = null;
    // (A platform put down is the one its page changes.)
    if (h.platform != null) {
      platform = h.id.isNotEmpty
          ? h.id
          : d.objects.lastWhere((o) => o.platform != null).id;
    }
    set(restoreLinks(d, _incoming));
    _incoming = const [];
    return true;
  }

  /// Takes the object under the cursor out of the room into the hand
  /// (or, with none there, the door or window on the wall beside it).
  bool pickUp() {
    if (held != null || heldOpening != null) return false;
    final o = under;
    if (o == null) return _pickUpOpening();
    final (d, why) = removeObject(_design, o.id);
    if (d == null) {
      problem = why;
      notifyListeners();
      return false;
    }
    final t = roomObjectType(o.type);
    final (w, dd) = t?.footprint(o.turn) ?? (1, 1);
    // (The cursor goes to the object's first cell, so it stays put.)
    if (w > 1 || dd > 1) {
      cursorX = o.x;
      cursorZ = o.z;
    }
    held = o.copyWith(on: () => null);
    _incoming = _design.linksTo(o.id);
    set(d);
    return true;
  }

  /// Puts a copy of the object under the cursor in hand (same turn and
  /// state, a new id when it goes down): true if there was one.
  bool duplicate() {
    if (held != null || heldOpening != null) return false;
    final o = under;
    if (o == null) {
      final w = openingHere;
      if (w == null) return false;
      heldOpening = w.copyWith(id: '', open: false, locked: false);
      _incoming = const [];
      notifyListeners();
      return true;
    }
    // (A copy keeps its state, its links, contents and text; links to
    // the one copied stay with that one.)
    _incoming = const [];
    held = o.copyWith(id: '', x: cursorX, z: cursorZ, on: () => null);
    clampCursor();
    notifyListeners();
    return true;
  }

  /// Lets go of what is in hand (it is not in the room: it is gone).
  void drop() {
    if (held == null && heldOpening == null) return;
    held = null;
    heldOpening = null;
    _incoming = const [];
    notifyListeners();
  }

  /// Turns what is in hand a quarter ([dir] 1: anticlockwise), or the
  /// object under the cursor where it stands (if it still fits).
  void turn(int dir) {
    final w = heldOpening;
    if (w != null) {
      if (w.hinged) heldOpening = _turned(w, dir);
      notifyListeners();
      return;
    }
    final h = held;
    if (h != null) {
      held = h.copyWith(turn: (h.turn + dir) % 4);
      clampCursor();
      notifyListeners();
      return;
    }
    final o = under;
    if (o == null) {
      final w = openingHere;
      if (w != null && w.hinged) set(_design.withOpening(_turned(w, dir)));
      return;
    }
    if (_design.objects.any((x) => x.on == o.id)) {
      problem = 'Take what is on it off first';
      notifyListeners();
      return;
    }
    final (d, why) = placeObject(
      _design,
      o.type,
      o.x,
      o.z,
      (o.turn + dir) % 4,
      id: o.id,
      from: o,
      level: o.level,
    );
    if (d == null) {
      problem = why;
      notifyListeners();
      return;
    }
    set(d);
  }

  /// The object a colourway goes on: what is in hand, else the one
  /// under the cursor.
  PlacedObject? get colourTarget => held ?? under;

  /// Paints what is in hand, or the object under the cursor, in its
  /// type's colourway [id] (null or 'original': its own look).
  void setColourway(String? id) {
    final way = id == originalColourway.id ? null : id;
    final h = held;
    if (h != null) {
      held = h.copyWith(colourway: () => way);
      notifyListeners();
      return;
    }
    final o = under;
    if (o == null || o.colourway == way) return;
    set(_design.withObject(o.copyWith(colourway: () => way)));
  }

  // ---- doors and windows in hand

  /// A door or window in hand (null: none): it goes on the wall nearest
  /// the cursor ([openingSpot]).
  RoomOpening? heldOpening;

  /// Puts a new door or window of [style] (null: the plain [kind]) in
  /// hand.
  void holdOpening(String? style, {OpeningKind kind = OpeningKind.door}) {
    held = null;
    _incoming = const [];
    heldOpening = RoomOpening.of(
      '',
      openingStyle(style),
      RoomWall.back,
      1,
      kind: kind,
    );
    notifyListeners();
  }

  /// Picks up a door or window that is in the room (its id kept: Move).
  void moveOpening(String id) {
    final o = _design.opening(id);
    if (o == null) return;
    held = null;
    // (The cursor goes to its first cell, so it stays put.)
    final (x, z) = openingCells(_design, o).first;
    cursorX = x;
    cursorZ = z;
    cursorLevel = o.level;
    final incoming = _design.linksTo(id);
    set(
      _design.copyWith(
        openings: [
          for (final x in _design.openings)
            if (x.id != id) x,
        ],
      ),
    );
    heldOpening = o;
    _incoming = incoming;
    notifyListeners();
  }

  /// The door or window on the wall beside the cursor (with nothing in
  /// hand).
  RoomOpening? get openingHere => heldOpening != null
      ? null
      : openingAt(_design, cursorX, cursorZ, level: level) ??
            openingAt(_design, cursorX, cursorZ);

  /// Where the door or window in hand would go (its id given if new).
  RoomOpening? get openingSpot {
    final w = heldOpening;
    if (w == null) return null;
    final o = openingAtCursor(_design, w, cursorX, cursorZ, level);
    return o.id.isEmpty ? o.copyWith(id: _design.freeId(o.kind.name)) : o;
  }

  (RoomOpening, RoomDesign, (RoomDesign?, String?))? _spotMemo;

  /// The room with the door or window in hand put down where the cursor
  /// is, or why it cannot go there (null: none in hand).
  (RoomDesign?, String?)? get openingCheck {
    final o = openingSpot;
    if (o == null) return null;
    final m = _spotMemo;
    if (m != null && m.$1 == o && identical(m.$2, _design)) return m.$3;
    final r = placeOpening(_design, o);
    _spotMemo = (o, _design, r);
    return r;
  }

  /// The room to show: with the door or window in hand cut in where it
  /// would go (when it fits there).
  RoomDesign get shownDesign => openingCheck?.$1 ?? _design;

  /// Whether the door or window in hand can go where the cursor is.
  bool get shownFits => openingCheck?.$1 != null;

  bool _placeOpening() {
    final (d, why) = openingCheck!;
    if (d == null) {
      problem = why;
      notifyListeners();
      return false;
    }
    heldOpening = null;
    set(restoreLinks(d, _incoming));
    _incoming = const [];
    return true;
  }

  bool _pickUpOpening() {
    final w = openingHere;
    if (w == null) return false;
    moveOpening(w.id);
    return true;
  }

  // ---- the floor plan and the decks

  /// Puts floor in or takes it out at cell ([x], [z]) (shaping the floor
  /// plan): true if it changed. The floor stays in one piece, and
  /// nothing may stand where floor goes.
  bool togglePlanCell(int x, int z) {
    final d = _design;
    if (x < 0 || z < 0 || x >= d.width || z >= d.depth) return false;
    final cut = {...d.cut};
    if (!cut.remove((x, z))) cut.add((x, z));
    final why = planProblem(cut, d.width, d.depth);
    if (why != null) {
      refuse(why);
      return false;
    }
    return setKeeping(
      d.copyWith(cut: cut),
      cut.contains((x, z))
          ? 'Something is in the way there'
          : 'A door or window is in the way there',
    );
  }

  /// The whole grid floor again.
  void fillPlan() =>
      setKeeping(_design.copyWith(cut: const {}), 'Something is in the way');

  /// Adds a deck where one fits (6 × 4 cells, 2.4 m up; the room raised
  /// to keep 2 m over it).
  bool addDeck() {
    final d = _design;
    if (d.decks.length >= RoomDesign.maxDecks) {
      refuse('The room has all the decks it can');
      return false;
    }
    const h = 2.4;
    final w = math.min(8, d.width), dp = math.min(4, d.depth);
    for (var z = 0; z + dp <= d.depth; z++) {
      for (var x = 0; x + w <= d.width; x++) {
        var ok = true;
        for (var i = x; i < x + w && ok; i++) {
          for (var j = z; j < z + dp && ok; j++) {
            ok = d.isFloor(i, j) && d.deckAt(i, j) == null;
          }
        }
        if (!ok) continue;
        var next = d.copyWith(
          decks: [
            ...d.decks,
            RoomDeck(
              id: d.freeId('deck'),
              x: x,
              z: z,
              width: w,
              depth: dp,
              height: h,
            ),
          ],
        );
        // (A yard's walls need only reach the deck: no ceiling.)
        final need = d.openSky ? h : h + RoomDeck.headroom;
        if (!d.outdoor && d.height < need) {
          next = next.copyWith(height: need);
        }
        final r = repairRoom(next);
        if (listEquals(r.decks, next.decks) &&
            r.objects.length == d.objects.length) {
          set(r);
          return true;
        }
      }
    }
    refuse('There is no room for a deck');
    return false;
  }

  /// Adds stairs (or a ramp) to deck [id], on the first edge with room
  /// for them.
  bool addStairs(String id, {bool ramp = false}) {
    final d = _design;
    final k = d.deck(id);
    if (k == null) return false;
    if (k.stairs.length >= RoomDeck.maxStairs) {
      refuse('The deck has all the stairs it can');
      return false;
    }
    final sid = d.freeId(ramp ? 'ramp' : 'stairs');
    for (final side in const [
      RoomWall.front,
      RoomWall.right,
      RoomWall.left,
      RoomWall.back,
    ]) {
      final (a0, a1) = k.edgeSpan(side);
      for (var at = a0; at + 2 <= a1; at++) {
        // (Down to the floor, or to a lower deck beside it.)
        final s = deckFlight(
          d,
          k,
          RoomStair(id: sid, ramp: ramp, side: side, at: at),
        );
        if (s == null) continue;
        final next = d.withDeck(k.copyWith(stairs: [...k.stairs, s]));
        final r = repairRoom(next);
        if (listEquals(r.decks, next.decks) &&
            r.objects.length == d.objects.length) {
          set(r);
          return true;
        }
      }
    }
    refuse(
      ramp ? 'There is no room for a ramp' : 'There is no room for stairs',
    );
    return false;
  }

  // ---- Pits

  /// Digs a pit (4 × 2.5 m, 2 m deep, long enough for stairs down;
  /// holding [liquid], if any) where the cursor is, or as near to it as
  /// one fits; a smaller one when that is all there is room for.
  bool addPit({PitLiquid? liquid}) {
    final d = _design;
    if (d.outdoor) {
      refuse('Pits are for indoor rooms');
      return false;
    }
    if (d.pits.length >= RoomDesign.maxPits) {
      refuse('The room has all the pits it can');
      return false;
    }
    final id = d.freeId('pit');
    for (final (w, l) in const [(8, 5), (4, 4), (2, 2), (1, 1)]) {
      final at = [
        for (var x = 0; x + w <= d.width; x++)
          for (var z = 0; z + l <= d.depth; z++) (x, z),
      ];
      int far((int, int) c) {
        final dx = 2 * c.$1 + w - 1 - 2 * cursorX;
        final dz = 2 * c.$2 + l - 1 - 2 * cursorZ;
        return dx * dx + dz * dz;
      }

      at.sort((a, b) {
        final f = far(a).compareTo(far(b));
        if (f != 0) return f;
        return a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2);
      });
      for (final (x, z) in at) {
        final p = RoomPit(
          id: id,
          x: x,
          z: z,
          width: w,
          depth: l,
          deep: 2,
          liquid: liquid,
        );
        // (A new one on its own, not opening into one beside it.)
        if (pitProblem(d, p) != null || d.pits.any(p.touches)) continue;
        final next = d.copyWith(pits: [...d.pits, p]);
        final r = repairRoom(next);
        if (_whole(r, next)) {
          _setTo(next, r);
          return true;
        }
      }
    }
    refuse('There is no room for a pit');
    return false;
  }

  /// Whether nothing that [next] asks for was lost in [now], it made
  /// whole.
  static bool _whole(RoomDesign now, RoomDesign next) =>
      now.objects.length == next.objects.length &&
      now.openings.length == next.openings.length &&
      now.cut.length == next.cut.length &&
      _sameDecks(now.decks, next.decks) &&
      listEquals(now.pits, next.pits);

  /// Pit [p] as it now is, only if it fits so: false, and [problem] says
  /// why not.
  bool changePit(RoomPit p) {
    final d = _design;
    // (The liquid's surface stays a hand over the floor of a pit made
    // shallower.)
    if (p.liquid != null && p.level > p.deep - 0.1) {
      p = p.copyWith(level: ((p.deep - 0.1) * 20).floor() / 20);
    }
    // (Made bottomless: no floor for stairs or water.)
    if (p.bottomless) p = p.copyWith(stairs: const [], liquid: () => null);
    var why = pitProblem(d, p);
    if (why == null) {
      final with_ = d.withPit(p);
      for (final s in p.stairs) {
        why ??= pitStairProblem(with_, p, s);
      }
    }
    if (why != null) {
      refuse(why);
      return false;
    }
    return setKeeping(d.withPit(p), 'Something stands there');
  }

  /// Adds stairs (or a ramp) down into pit [id], on the first edge with
  /// room for them.
  bool addPitStairs(String id, {bool ramp = false}) {
    final d = _design;
    final p = d.pit(id);
    if (p == null) return false;
    if (p.stairs.length >= RoomPit.maxStairs) {
      refuse('The pit has all the stairs it can');
      return false;
    }
    final sid = d.freeId(ramp ? 'ramp' : 'stairs');
    String? why;
    for (final side in const [
      RoomWall.front,
      RoomWall.right,
      RoomWall.left,
      RoomWall.back,
    ]) {
      final (a0, a1) = p.edgeSpan(side);
      for (final w in const [2, 1]) {
        for (var at = a0; at + w <= a1; at++) {
          final s = RoomStair(
            id: sid,
            ramp: ramp,
            side: side,
            at: at,
            width: w,
          );
          final no = pitStairProblem(d, p, s);
          if (no != null) {
            why ??= no;
            continue;
          }
          final next = d.withPit(p.copyWith(stairs: [...p.stairs, s]));
          final r = repairRoom(next);
          if (_whole(r, next)) {
            _setTo(next, r);
            return true;
          }
        }
      }
    }
    refuse(why ?? 'Something stands where they would go');
    return false;
  }

  // ---- Logic

  /// The thing picked in Logic (an object's or a door's id; null: none).
  String? logicPick;

  /// The thing [logicPick] names, if it is still in the room.
  String? get picked {
    final id = logicPick;
    if (id == null) return null;
    return _design.object(id) != null || _design.opening(id) != null
        ? id
        : null;
  }

  /// Picks thing [id] in Logic, the cursor going to it.
  void pickThing(String? id) {
    logicPick = id;
    final o = id == null ? null : _design.object(id);
    final w = id == null ? null : _design.opening(id);
    if (o != null) {
      cursorX = o.x;
      cursorZ = o.z;
    } else if (w != null) {
      final (x, z) = openingCells(_design, w).first;
      cursorX = x;
      cursorZ = z;
      cursorLevel = w.level;
    }
    notifyListeners();
  }

  /// The thing the cursor is on: an object, or a door beside it.
  String? get thingHere {
    final o = under;
    if (o != null) return o.id;
    final w = openingHere;
    return w != null && w.kind == OpeningKind.door ? w.id : null;
  }

  /// Puts thing [id] in state [v].
  void setValue(String id, String v) => set(withValue(_design, id, v));

  /// Links the picked object to the thing under the cursor, or takes
  /// that link off: true if it changed.
  bool linkHere() {
    final from = picked, to = thingHere;
    if (from == null || _design.object(from) == null) {
      refuse('Pick an object to link from first');
      return false;
    }
    if (to == null) {
      refuse('Nothing here to link to');
      return false;
    }
    final (d, why) = toggleLink(_design, from, to);
    if (d == null) {
      refuse(why!);
      return false;
    }
    set(d);
    return true;
  }

  // ---- the terrain (outdoors: the Terrain page)

  /// What a dab does, how big the brush is (radius, metres), how hard it
  /// works (1..10) and the ground it paints.
  TerrainTool terrainTool = TerrainTool.raise;
  double brushSize = 3;
  int brushStrength = 5;
  String paintGround = 'phDirt';

  /// Steps [terrainTool] on [dir] (the pad's X).
  void stepTool(int dir) {
    const all = TerrainTool.values;
    terrainTool = all[(terrainTool.index + dir) % all.length];
    notifyListeners();
  }

  /// Makes the brush bigger ([dir] 1) or smaller, a metre a step.
  void stepBrush(int dir) => setTool(size: brushSize + dir);

  void setTool({
    TerrainTool? tool,
    double? size,
    int? strength,
    String? ground,
  }) {
    terrainTool = tool ?? terrainTool;
    brushSize = (size ?? brushSize).clamp(
      RoomTerrain.minBrush,
      RoomTerrain.maxBrush,
    );
    brushStrength = (strength ?? brushStrength).clamp(
      RoomTerrain.minStrength,
      RoomTerrain.maxStrength,
    );
    paintGround = ground ?? paintGround;
    notifyListeners();
  }

  /// Gives the area a terrain, keeping its ground as it is (the patches'
  /// heights and grounds; an indoor room goes outdoors, as the Room
  /// page's Outdoors does, saying what goes).
  void makeTerrain() {
    var d = _design;
    if (d.terrain != null) return;
    if (!d.outdoor) {
      d = d.copyWith(outdoor: true, fence: 1.0);
    }
    final base = d;
    final t = terrainFrom(
      base,
      (x, z) => groundHeight(base, x, z),
      (x, z) => groundFinishHere(base, x, z),
    );
    set(d.copyWith(terrain: () => t, areas: const []));
  }

  /// Back to flat ground (undo brings the terrain back).
  void dropTerrain() {
    if (_design.terrain == null) return;
    set(_design.copyWith(terrain: () => null));
  }

  /// Weathers the whole terrain (erosion): false if something standing
  /// on it would no longer fit.
  bool erodeTerrain() {
    final t = _design.sculpted;
    if (t == null) return false;
    _erosions++;
    return setKeeping(
      _design.copyWith(terrain: () => t.eroded(seed: _erosions)),
      'Something standing there would no longer fit',
    );
  }

  int _erosions = 0;

  /// The height Flatten levels to in this stroke.
  double? _level;
  bool _stroking = false;

  /// One dab of the brush at room-space ([x], [z]) (metres). [stroke]:
  /// it carries on the stroke so far (a drag), one step to undo for the
  /// whole stroke. True if the ground changed.
  bool sculptAt(double x, double z, {bool stroke = false}) {
    final d = _design;
    // (The brush works the land under an arena: the arena stays.)
    final t = d.sculpted;
    if (t == null) return false;
    if (!stroke) endStroke();
    final (fx, fz) = terrainPoint(d, t, x, z);
    final r = brushSize / (d.widthM / (t.nx - 1));
    if (terrainTool == TerrainTool.flatten && _level == null) {
      _level = groundHeight(d, x, z);
    }
    final next = t.brush(
      terrainTool,
      fx,
      fz,
      r,
      brushStrength,
      level: _level,
      ground: paintGround,
      base: d.floor,
    );
    if (next == null) {
      if (terrainTool == TerrainTool.paint &&
          paintGround != d.floor &&
          !t.grounds.contains(paintGround) &&
          t.grounds.length >= RoomTerrain.maxGrounds) {
        refuse(
          "Six grounds at most: paint one out with the area's own ground "
          'first',
        );
      }
      return false;
    }
    final nd = repairRoom(d.copyWith(terrain: () => next));
    if (nd.objects.length != d.objects.length ||
        nd.openings.length != d.openings.length) {
      refuse('Something standing there would no longer fit');
      return false;
    }
    if (_stroking) {
      // (The same stroke: the step before it is already kept.)
      _redo.clear();
      _design = nd;
      notifyListeners();
    } else {
      set(nd);
      _stroking = true;
    }
    return true;
  }

  /// Ends a stroke (the next dab is a step of its own).
  void endStroke() {
    _stroking = false;
    _level = null;
  }

  // ---- Battle

  /// The battle spot being moved (whose, which one; null: none).
  (BattleSide, int)? heldSpot;

  /// Sets up a battle (the standard one).
  void setUpBattle() {
    heldSpot = null;
    set(_design.copyWith(battle: () => RoomBattle.standard(_design)));
  }

  /// Takes the battle set-up away (undo brings it back).
  void dropBattle() {
    heldSpot = null;
    set(_design.copyWith(battle: () => null));
  }

  void _battle(RoomBattle Function(RoomBattle b) change) {
    final b = _design.battle;
    if (b == null) return;
    set(_design.copyWith(battle: () => change(b)));
  }

  /// [n] spots for the party ([party]) or the enemies: new ones go on
  /// along their row, the last ones go.
  void setSpots(int n, {required bool party}) =>
      setSideSpots(n, party ? BattleSide.party : BattleSide.enemies);

  /// [n] spots for [side] (the huge enemy and the parked vehicles may
  /// have none): new ones
  /// go on along their row, the last ones go.
  void setSideSpots(int n, BattleSide side) {
    heldSpot = null;
    _battle((b) {
      var list = [...b.spotsOf(side)];
      n = n.clamp(side.min, side.max);
      if (n < list.length) list = list.sublist(0, n);
      while (list.length < n) {
        final next = b.withSpots(side, list).nextSpotOf(_design, side);
        if (next == null) break;
        list.add(next);
      }
      return b.withSpots(side, list);
    });
  }

  void setBackdrop(BattleBackdrop k) => _battle((b) => b.copyWith(backdrop: k));

  /// The battle camera: [c], or null to frame both sides again.
  void setBattleCamera(BattleCamera? c) =>
      _battle((b) => b.copyWith(camera: () => c));

  /// How many battle spots have something standing on them (a thing, a
  /// building, water; a game's fighter would stand in it): the Battle
  /// page warns.
  int get blockedSpots {
    final b = _design.battle;
    if (b == null) return 0;
    return [
      for (final side in BattleSide.values)
        for (final s in b.spotsOf(side))
          if (battleSideSpotTaken(_design, b, s, side)) s,
    ].length;
  }

  /// The battle camera as it is (its own or framed; null: no battle).
  BattleCamera? get battleCamera {
    final b = _design.battle;
    return b == null ? null : battleCameraOf(_design, b);
  }

  /// The battle camera standing at [at], looking along [forward] (at the
  /// ground ahead, or 10 m out when it looks up), [fov] degrees.
  void battleCameraFrom(
    (double, double, double) at,
    (double, double, double) forward,
    double fov,
  ) {
    final (x, y, z) = at;
    final (fx, fy, fz) = forward;
    final k = fy < -0.05 ? ((y - 0.8) / -fy).clamp(0.0, 60.0) : 10.0;
    double r(double v) => (v * 100).round() / 100;
    setBattleCamera(
      BattleCamera(
        (r(x), r(y), r(z)),
        (r(x + fx * k), r(y + fy * k), r(z + fz * k)),
        fov: fov.clamp(20.0, 90.0),
      ),
    );
  }

  /// The spot nearest the cursor's cell (within 0.6 m): whose, which
  /// one.
  (BattleSide, int)? get spotHere {
    final b = _design.battle;
    if (b == null) return null;
    final (x, z) = _design.cellCentre(cursorX, cursorZ);
    (BattleSide, int)? best;
    var bestD = 0.6 * 0.6;
    for (final side in BattleSide.values) {
      for (final (i, s) in b.spotsOf(side).indexed) {
        final d = (s.x - x) * (s.x - x) + (s.z - z) * (s.z - z);
        if (d <= bestD) {
          bestD = d;
          best = (side, i);
        }
      }
    }
    return best;
  }

  /// A: picks up the spot here, or puts the one in hand down here (not
  /// within 0.6 m of another). False, with [problem], when it cannot.
  bool spotAction() {
    final b = _design.battle;
    if (b == null) return false;
    final h = heldSpot;
    if (h == null) {
      final here = spotHere;
      if (here == null) {
        refuse('No spot here');
        return false;
      }
      heldSpot = here;
      notifyListeners();
      return true;
    }
    final (x, z) = _design.cellCentre(cursorX, cursorZ);
    final here = spotHere;
    if (here != null && here != h) {
      refuse('Another spot is there');
      return false;
    }
    final (side, i) = h;
    final list = [...b.spotsOf(side)];
    list[i] = list[i].movedTo(x, z);
    heldSpot = null;
    set(_design.copyWith(battle: () => b.withSpots(side, list)));
    return true;
  }

  /// Lets go of the spot in hand (it stays where it was).
  void dropSpot() {
    if (heldSpot == null) return;
    heldSpot = null;
    notifyListeners();
  }

  // ---- Marked spots (start, exits, people, chests)

  /// The marked spot in hand while they are moved (its index; null:
  /// none).
  int? heldMark;

  /// The marked spot the Spots page changes (its index; null: none).
  int? chosenMark;

  /// The chosen spot (null: none, or gone).
  RoomMark? get chosen {
    final i = chosenMark;
    return i != null && i < _design.marks.length ? _design.marks[i] : null;
  }

  void _marks(List<RoomMark> next) =>
      set(_design.copyWith(marks: fitMarks(_design, next)));

  /// The marked spot nearest the cursor's cell (within 0.6 m).
  int? get markHere {
    final (x, z) = _design.cellCentre(cursorX, cursorZ);
    int? best;
    var bestD = 0.6 * 0.6;
    for (final (i, m) in _design.marks.indexed) {
      final d = (m.x - x) * (m.x - x) + (m.z - z) * (m.z - z);
      if (d <= bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  /// A new spot of [kind] on the cursor's cell, chosen. False, with
  /// [problem], when it cannot go there.
  bool addMark(MarkKind kind) {
    if (_design.marks.where((m) => m.kind == kind).length >= RoomMark.maxEach) {
      refuse('No more ${kind.label.toLowerCase()} spots');
      return false;
    }
    if (markHere != null) {
      refuse('Another spot is there');
      return false;
    }
    final (x, z) = _design.cellCentre(cursorX, cursorZ);
    heldMark = null;
    chosenMark = _design.marks.length;
    _marks([..._design.marks, RoomMark(kind, x, z)]);
    return true;
  }

  /// A: picks up the marked spot here, or puts the one in hand down here
  /// (not within 0.6 m of another). False, with [problem], when it
  /// cannot.
  bool markAction() {
    final h = heldMark;
    if (h == null) {
      final here = markHere;
      if (here == null) {
        refuse('No spot here');
        return false;
      }
      heldMark = here;
      chosenMark = here;
      notifyListeners();
      return true;
    }
    final here = markHere;
    if (here != null && here != h) {
      refuse('Another spot is there');
      return false;
    }
    final (x, z) = _design.cellCentre(cursorX, cursorZ);
    final list = [..._design.marks];
    if (h >= list.length) {
      heldMark = null;
      return false;
    }
    list[h] = list[h].copyWith(x: x, z: z);
    heldMark = null;
    _marks(list);
    return true;
  }

  /// Chooses spot [i] for the Spots page's rows.
  void chooseMark(int i) {
    chosenMark = i;
    notifyListeners();
  }

  /// Lets go of the marked spot in hand (it stays where it was).
  void dropMark() {
    if (heldMark == null) return;
    heldMark = null;
    notifyListeners();
  }

  /// Turns the spot in hand, else the one here, else the chosen one,
  /// [dir] eighths of a turn.
  bool turnMark(int dir) {
    final i = heldMark ?? markHere ?? chosenMark;
    if (i == null || i >= _design.marks.length) return false;
    final m = _design.marks[i];
    chosenMark = i;
    _marks([
      for (final (k, o) in _design.marks.indexed)
        k == i ? m.copyWith(facing: (m.facing + dir * 45) % 360) : o,
    ]);
    return true;
  }

  /// The chosen spot facing [deg] degrees.
  void setMarkFacing(int deg) {
    final i = chosenMark;
    if (chosen == null) return;
    _marks([
      for (final (k, o) in _design.marks.indexed)
        k == i ? o.copyWith(facing: deg) : o,
    ]);
  }

  /// The chosen exit leads to room [name] ('' : none set).
  void setMarkTo(String name) {
    final i = chosenMark;
    if (chosen?.kind != MarkKind.exit) return;
    _marks([
      for (final (k, o) in _design.marks.indexed)
        k == i ? o.copyWith(to: name) : o,
    ]);
  }

  /// Takes the chosen spot away (undo brings it back).
  void removeMark() {
    final i = chosenMark;
    if (chosen == null) return;
    heldMark = null;
    chosenMark = null;
    _marks([
      for (final (k, o) in _design.marks.indexed)
        if (k != i) o,
    ]);
  }

  /// A door's next way round ([dir] steps): opening in or out, hinged
  /// left or right.
  static RoomOpening _turned(RoomOpening o, int dir) {
    const ways = [(true, true), (true, false), (false, false), (false, true)];
    final i = ways.indexOf((o.swingIn, o.hingeLeft));
    final (swingIn, hingeLeft) = ways[(i + dir) % 4];
    return o.copyWith(swingIn: swingIn, hingeLeft: hingeLeft);
  }
}

/// The rooms saved on this device (the Asset Locker has them too):
/// newest first, each under its own id (names can repeat).
class RoomLibrary extends SavedLibrary<RoomDesign> {
  RoomLibrary(super.storage);

  @override
  String get file => 'rooms.json';
  @override
  String get listKey => 'rooms';
  @override
  String get thumbKind => 'm';

  @override
  RoomDesign? decode(Object? json) {
    final d = RoomDesign.fromJson(json);
    return d == null ? null : repairRoom(d);
  }

  @override
  Map<String, Object?> encode(RoomDesign d) => d.toJson();
  @override
  String nameOf(RoomDesign d) => d.name;
}

/// A room as the Asset Locker keeps it: the design's JSON.
List<int> roomBytes(RoomDesign d) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(d.toJson()));

/// Reads a room back from the Asset Locker's bytes (a [FormatException]
/// if it is something else).
RoomDesign roomFromBytes(List<int> bytes) {
  final json = jsonDecode(utf8.decode(bytes));
  try {
    final d = RoomDesign.fromJson(json);
    if (d != null) return repairRoom(d);
  } on Object {
    // (Broken inside: a word where a number goes, a number past any
    // room's.)
    throw const FormatException('The room is broken');
  }
  throw const FormatException('Not a room');
}

/// Whether the Asset Locker's [bytes] are a room.
bool isRoomBytes(List<int> bytes) {
  try {
    final j = jsonDecode(utf8.decode(bytes));
    return j is Map && j['kind'] == RoomDesign.kind;
  } on FormatException {
    return false;
  }
}

/// The room's .glb, built off the UI thread: the design and the look's
/// index (its textures' filter).
Uint8List roomGlbJob((Map<String, Object?>, int) job) =>
    exportRoomGlb(RoomDesign.fromJson(job.$1)!, look: FacetLook.values[job.$2]);

/// The room's placed cars' .glb files, by their suffixes (car_kit's
/// [roomCarCompanions]; none when it has no car), built off the UI
/// thread: the design and the look's index.
Map<String, Uint8List> roomCarsJob((Map<String, Object?>, int) job) =>
    roomCarCompanions(job.$1, look: FacetLook.values[job.$2]);

/// The room's other times of day's .glb files, by their suffixes
/// (room_kit's [roomTimeOfDayFiles]; none when no time is set), built
/// off the UI thread: the design and the look's index.
Map<String, Uint8List> roomTimesJob((Map<String, Object?>, int) job) =>
    roomTimeOfDayFiles(
      RoomDesign.fromJson(job.$1)!,
      look: FacetLook.values[job.$2],
    );
