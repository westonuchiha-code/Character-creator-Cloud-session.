/// The room logic's small objects: triggers (a wall switch, a floor
/// button, a lever, a key: used, each acts on what it links to) and
/// things to read (a note, a sign: their text is the object's). Blocky
/// and chunky after ROOM_STYLE.md, every block lined up so the builder
/// carves where they meet, layers standing proud (docs/MODEL_RULES.md).
library;

import 'catalogue.dart';

const _paper = 0xFFF4EEDC, _ink = 0xFF1E1A2A, _pink = 0xFFFF5AA8;
const _lime = 0xFF9CFF4A, _yellow = 0xFFFFD84A, _red = 0xFFE03A3A;
const _steel = 0xFF4A4E58, _chrome = 0xFFC8D0DA, _brass = 0xFFE8B84A;

/// The logic objects, in the order of the picture grid.
final logicObjects = <RoomObjectType>[
  // A light switch on the wall: a plate, a pink rocker and a lime lamp
  // that glows while it is on.
  RoomObjectType(
    'lgSwitch',
    'Wall switch',
    'Logic',
    1,
    1,
    1.18,
    (k) {
      k.box(0.10, 0.15, 0.014, _paper, 0, 1.1, 0.017);
      // (Pushed 4 mm into the plate: the plate's face is carved round it.)
      k.box(0.036, 0.06, 0.016, _pink, 0, 1.115, 0.028);
      k.box(0.016, 0.016, 0.01, _lime, 0, 1.055, 0.025, group: 'glow');
    },
    mount: RoomMount.wall,
    tags: const RoomTags(trigger: 'switch'),
  ),
  // A floor button: a steel plate, a yellow ring, a red cap.
  RoomObjectType('lgButton', 'Floor button', 'Logic', 1, 1, 0.075, (k) {
    k.box(0.36, 0.03, 0.36, _steel, 0, 0.015, 0);
    k.cyl(0.13, 0.014, _yellow, 0, 0.03, 0, segments: 10);
    k.cyl(0.095, 0.03, _red, 0, 0.044, 0, segments: 10);
  }, tags: const RoomTags(trigger: 'button')),
  // A floor lever: a housing, a collar, a chrome stick, a red knob.
  RoomObjectType('lgLever', 'Lever', 'Logic', 1, 1, 0.58, (k) {
    k.box(0.32, 0.12, 0.24, _steel, 0, 0.06, 0);
    k.box(0.09, 0.04, 0.09, _yellow, 0, 0.14, 0);
    // (Each part pushed 1 cm into the one below it.)
    k.box(0.03, 0.38, 0.03, _chrome, 0, 0.34, 0);
    k.box(0.08, 0.08, 0.08, _red, 0, 0.54, 0);
  }, tags: const RoomTags(trigger: 'lever')),
  // A big brass key lying flat: a square bow, a shaft, two teeth.
  RoomObjectType(
    'lgKey',
    'Key',
    'Logic',
    1,
    1,
    0.012,
    (k) {
      const t = 0.012, y = t / 2;
      for (final z in [-0.0225, 0.0225]) {
        k.box(0.06, t, 0.015, _brass, -0.045, y, z);
      }
      for (final x in [-0.0675, -0.0225]) {
        k.box(0.015, t, 0.03, _brass, x, y, 0);
      }
      k.box(0.09, t, 0.014, _brass, 0.03, y, 0);
      k.box(0.012, t, 0.016, _brass, 0.05, y, 0.015);
      k.box(0.012, t, 0.012, _brass, 0.068, y, 0.013);
    },
    small: true,
    tags: const RoomTags(trigger: 'key'),
  ),
  // A note: a sheet of paper, three lines of writing, a strip of tape.
  RoomObjectType(
    'lgNote',
    'Note',
    'Logic',
    1,
    1,
    0.009,
    (k) {
      k.box(0.21, 0.006, 0.15, _paper, 0, 0.003, 0);
      for (final (z, w) in const [
        (-0.035, 0.15),
        (-0.005, 0.13),
        (0.025, 0.1),
      ]) {
        k.box(w, 0.002, 0.01, _ink, -0.02 + (0.15 - w) / 2 - 0.005, 0.007, z);
      }
      k.box(0.06, 0.003, 0.02, _pink, 0, 0.0075, -0.065);
    },
    small: true,
    tags: const RoomTags(readable: 'note'),
  ),
  // A sign on the wall: a yellow board, an ink border, two lines.
  RoomObjectType(
    'lgSign',
    'Sign',
    'Logic',
    2,
    1,
    1.72,
    (k) {
      k.box(0.7, 0.34, 0.03, _yellow, 0, 1.55, 0.025);
      // (The border and the lines 4 mm into the board, 8 mm proud.)
      for (final y in [1.705, 1.395]) {
        k.box(0.7, 0.03, 0.012, _ink, 0, y, 0.042);
      }
      for (final x in [-0.335, 0.335]) {
        k.box(0.03, 0.28, 0.012, _ink, x, 1.55, 0.042);
      }
      k.box(0.46, 0.04, 0.012, _ink, 0, 1.59, 0.042);
      k.box(0.32, 0.04, 0.012, _ink, 0, 1.51, 0.042);
    },
    mount: RoomMount.wall,
    tags: const RoomTags(readable: 'sign'),
  ),
];
