exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
R='../../apps/character_creator/lib/src/rooms/'
edit(R+'room_controller.dart',[
("""    cursorX = x;
    cursorZ = z;
    final incoming = _design.linksTo(id);""","""    cursorX = x;
    cursorZ = z;
    cursorLevel = o.level;
    final incoming = _design.linksTo(id);"""),
("heldOpening != null ? null : openingAt(_design, cursorX, cursorZ);","heldOpening != null\n      ? null\n      : openingAt(_design, cursorX, cursorZ, level: level) ??\n            openingAt(_design, cursorX, cursorZ);"),
("    final o = openingAtCursor(_design, w, cursorX, cursorZ);","    final o = openingAtCursor(_design, w, cursorX, cursorZ, level);"),
("""      cursorX = x;
      cursorZ = z;
    }
    notifyListeners();
  }

  /// The thing the cursor is on""","""      cursorX = x;
      cursorZ = z;
      cursorLevel = w.level;
    }
    notifyListeners();
  }

  /// The thing the cursor is on"""),
])
edit(R+'room_stage.dart',[
("""      final root = Node(name: 'cursor', position: Vector3(0, 0.015, 0))
        ..add(
          Node(
            name: 'frame',
            mesh: b.build(),
            material: Surface(
              color: fits""","""      final root =
          Node(name: 'cursor', position: Vector3(0, d.floorOf(spot) + 0.015, 0))
        ..add(
          Node(
            name: 'frame',
            mesh: b.build(),
            material: Surface(
              color: fits"""),
("""          for (final (x, z) in openingCells(d, w)) (x, z, 1, 1),
      ],
      d,
      0,""","""          for (final (x, z) in openingCells(d, w)) (x, z, 1, 1),
      ],
      d,
      w == null ? 0 : d.floorOf(w),"""),
])
edit(R+'room_tabs.dart',[
("""      if (o.style == null)
        NumberRow(
          'Width',""","""      if (o.level == 1 || raisedProblem(d, o) == null)
        ChoiceRow('Stands on', [
          for (final (level, label) in const [(0, 'The floor'), (1, 'The deck')])
            Choice(
              label,
              selected: o.level == level,
              pick: () => change(o.copyWith(level: level)),
            ),
        ], id: 'onLevel:${o.id}'),
      if (o.style == null)
        NumberRow(
          'Width',"""),
("  final room = ctx.d.wallHeight - 0.15 - RoomOpening.minSill;","  final foot = ctx.d.floorOf(o);\n  final room = ctx.d.wallHeight - foot - 0.15 - RoomOpening.minSill;"),
("""        ((built.top - o.top).abs() > 0.01 ||
            (built.bottom - o.bottom).abs() > 0.01))""","""        ((built.top - foot - o.top).abs() > 0.01 ||
            (built.bottom - foot - o.bottom).abs() > 0.01))"""),
("""        'This wall takes it from ${_metres(built.bottom)} '
        'to ${_metres(built.top)} up.',""","""        'This wall takes it from ${_metres(built.bottom - foot)} '
        'to ${_metres(built.top - foot)} up.',"""),
])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok app')
