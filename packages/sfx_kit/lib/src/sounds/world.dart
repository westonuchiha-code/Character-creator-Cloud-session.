// The world's moving things: doors, chests, switches, lifts, storage
// and the machines of a modern town (vending, arcade, TV, hi-fi).
// Mechanisms are sequences: a latch lets go, a hinge turns, a panel
// lands. Each part is its own small strike or rub, set at its moment.
import 'dart:math' as math;

import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show clack, lean, metalHit, woodHit;
import 'common.dart';
import 'magic.dart' show flutter;

/// A creak: a dry joint sticking and slipping, a slow rough buzz heard
/// through the wood or metal it shakes.
Sig creak(
  Knobs k,
  double sec, {
  double from = 60,
  double to = 110,
  double body = 1200,
  double q = 5,
  double rough = 0.7,
}) {
  final d = k.d(sec);
  final w = wander(k.r, 9, sec: d + 1);
  return swell(
    mix([
      bp(
        voiceSource(
          d,
          (t) => k.f(from + (to - from) * t / d) * (0.75 + 0.5 * w(t)),
          k.r,
          jitter: 0.25,
          breath: 0.05,
          rough: rough,
        ),
        k.f(body),
        q: q,
      ),
      db(
        bp(
          voiceSource(
            d,
            (t) => k.f(from + (to - from) * t / d) * (0.75 + 0.5 * w(t)),
            k.r,
            jitter: 0.25,
            rough: rough,
          ),
          k.f(body * 2.3),
          q: q,
        ),
        -6,
      ),
    ]),
    peakAt: 0.5,
    sharp: 1.1,
  );
}

/// Something sliding on runners or dragged: band noise with a rumble.
Sig slideRub(
  Knobs k,
  double sec, {
  double hz = 900,
  double q = 0.8,
  double rumble = 0.4,
}) {
  final d = k.d(sec);
  return env(
    mix([
      flutter(bp(pink(d, k.r), k.f(hz), q: q), k.r, hz: 25, depth: 0.4),
      gain(hp(lp(brown(d, k.r), k.f(400)), 90), rumble * 0.05),
    ]),
    [0, 0, 0.03, 1, d - 0.04, 0.8, d, 0],
  );
}

/// An electric motor: a buzz with whine above it, run up from rest.
Sig motor(
  Knobs k,
  double sec, {
  double hz = 110,
  double whine = 1700,
  bool steady = false,
}) {
  final d = steady ? sec : k.d(sec);
  final f = steady ? ((_) => k.f(hz)) : glide(k.f(hz * 0.5), k.f(hz), 0.12);
  return mix([
    db(hp(lp(osc(d, f, wave: Wave.saw), k.f(hz * 14)), k.f(hz * 2.5)), -2),
    db(osc(d, (t) => f(t) * whine / hz), -10),
    db(bp(white(d, k.r), k.f(whine * 1.6), q: 2), 2),
  ]);
}

Sig _knock(Knobs k, double hz) => mix([
  woodHit(k, hz: hz, ringSec: 0.07),
  db(thump(k.f(110), t60: 0.06), -8),
]);

final List<Sfx> worldSounds = [
  // --- Doors ---------------------------------------------------------------------
  Sfx(
    'world_door_open',
    'A wooden door opening: the latch, the hinges turning and the '
        'door swinging on the air.',
    mono(
      (k) => mix([
        clack(k, k.by(const [1500.0, 1300.0, 1700.0]), t60: 0.04, low: 0.5),
        at(
          0.06,
          db(
            creak(
              k,
              k.by(const [0.4, 0.55, 0.3]),
              from: 55,
              to: k.by(const [120.0, 90.0, 140.0]),
              body: 1100,
            ),
            k.by(const [0.0, 3.0, -6.0]),
          ),
        ),
        at(
          0.08,
          db(swell(bp(pink(k.d(0.4), k.r), k.f(500), q: 0.6), peakAt: 0.4), 0),
        ),
      ]),
    ),
    variations: 3,
    fits: [
      Fit('roomState', 'open'),
      Fit('move', 'doorOpen'),
      Fit('move', 'doorPull'),
      Fit('effect', 'door_dust'),
    ],
  ),
  Sfx(
    'world_door_close',
    'A wooden door shutting: the swing, the thud into its frame and '
        'the latch dropping.',
    mono(
      (k) => lean(
        mix([
          db(swell(bp(pink(k.d(0.2), k.r), k.f(450), q: 0.6), peakAt: 0.8), 0),
          at(
            k.d(0.18),
            mix([
              thump(
                k.f(k.by(const [85.0, 75.0, 95.0])),
                t60: k.d(0.14),
                drop: 1.8,
              ),
              woodHit(k, hz: k.by(const [170.0, 150.0, 195.0]), ringSec: 0.1),
              db(burst(k.r, 0.03, lo: k.f(600), hi: k.f(3500), tau: 0.008), -4),
            ]),
          ),
          at(k.d(0.18) + 0.03, db(clack(k, 1600, t60: 0.035), -4)),
        ]),
        -6,
      ),
    ),
    variations: 3,
    level: 1,
    fits: [Fit('roomState', 'closed'), Fit('effect', 'door_dust')],
  ),
  Sfx(
    'world_door_locked',
    'Trying a locked door: the handle worked twice against the bolt.',
    mono(
      (k) => mix([
        for (final t in k.by(const [
          [0.0, 0.16],
          [0.0, 0.13, 0.27],
        ]))
          at(
            t,
            mix([
              clack(k, k.r.jit(1300, 0.08), t60: 0.04, low: 0.8),
              at(
                0.035,
                db(clack(k, k.r.jit(900, 0.08), t60: 0.05, low: 1), -3),
              ),
            ]),
          ),
      ]),
    ),
    variations: 2,
    fits: [Fit('roomState', 'locked'), Fit('move', 'doorOpen')],
  ),
  Sfx(
    'world_door_unlock',
    'Unlocking: the key pushed in, turned, and the bolt drawn back.',
    mono(
      (k) => mix([
        db(
          scatter(
            0.12,
            5,
            k.r,
            (r, t) => tick(r, hz: k.f(r.range(3500, 6500)), ms: 1.2),
          ),
          -4,
        ),
        at(
          k.d(0.2),
          db(
            decay(
              bp(white(0.1, k.r), slide(k.f(2500), k.f(1500), 0.08), q: 3),
              0.03,
              attack: 0.01,
            ),
            -2,
          ),
        ),
        at(
          k.d(k.by(const [0.3, 0.36])),
          mix([
            clack(k, k.by(const [1100.0, 950.0]), t60: 0.06, low: 1.2),
            db(thump(k.f(140), t60: 0.06), -4),
          ]),
        ),
      ]),
    ),
    variations: 2,
    fits: [
      Fit('roomState', 'locked'),
      Fit('item', 'padlock'),
      Fit('item', 'keyhole'),
    ],
  ),
  Sfx(
    'world_door_metal_open',
    'A heavy steel door opening: the bar thrown, then the door '
        'groaning round on dry hinges.',
    mono(
      (k) => room(
        mix([
          mix([
            clack(k, 800, t60: 0.08, low: 1.2),
            db(metalHit(k, lo: 300, hi: 4000, t60: 0.3, count: 12), -6),
          ]),
          at(
            0.12,
            creak(
              k,
              k.by(const [0.7, 0.9]),
              from: 40,
              to: k.by(const [75.0, 60.0]),
              body: k.by(const [1700.0, 1400.0]),
              q: 9,
              rough: 0.5,
            ),
          ),
          at(0.12, db(slideRub(k, 0.7, hz: 350, rumble: 1), -6)),
        ]),
        size: 0.4,
        mix: 0.14,
        tail: 0.3,
      ),
    ),
    variations: 2,
    level: 1,
    fits: [
      Fit('roomState', 'open'),
      Fit('roomObject', 'steel'),
      Fit('roomObject', 'factory'),
      Fit('roomObject', 'gate'),
    ],
  ),
  Sfx(
    'world_door_metal_close',
    'A heavy steel door slammed: a boom that rings through the frame.',
    mono(
      (k) => lean(
        room(
          mix([
            thump(k.f(k.by(const [62.0, 54.0])), t60: k.d(0.3), drop: 2.2),
            metalHit(
              k,
              lo: k.by(const [180.0, 150.0]),
              hi: 3800,
              t60: k.by(const [0.9, 1.2]),
              count: 20,
            ),
            db(burst(k.r, 0.05, lo: k.f(500), hi: k.f(5000), tau: 0.012), -3),
            at(0.06, db(clack(k, 900, t60: 0.07, low: 1), -6)),
          ]),
          size: 0.5,
          mix: 0.18,
          tail: 0.5,
        ),
        -6,
      ),
    ),
    variations: 2,
    level: 3,
    fits: [
      Fit('roomState', 'closed'),
      Fit('roomObject', 'steel'),
      Fit('roomObject', 'factory'),
    ],
  ),
  Sfx(
    'world_door_slide',
    'A sliding door: rollers running along the rail and a soft bump '
        'at the end.',
    mono((k) {
      final sec = k.by(const [0.45, 0.55, 0.38]);
      return mix([
        slideRub(
          k,
          sec,
          hz: k.by(const [1100.0, 900.0, 1300.0]),
          q: 1.2,
          rumble: 0.8,
        ),
        db(
          env(
            tremolo(
              bp(white(k.d(sec), k.r), k.f(2400), q: 4),
              k.by(const [38.0, 31.0, 45.0]),
              0.8,
            ),
            [0, 0, 0.03, 1, k.d(sec), 0.6],
          ),
          -6,
        ),
        at(
          k.d(sec),
          mix([
            db(thump(k.f(120), t60: 0.07), -2),
            db(woodHit(k, hz: 260, ringSec: 0.04), -4),
          ]),
        ),
      ]);
    }),
    variations: 3,
    level: -1,
    fits: [
      Fit('roomObject', 'slider'),
      Fit('roomState', 'open'),
      Fit('roomState', 'closed'),
    ],
  ),
  Sfx(
    'world_door_auto',
    'An automatic shop door: a puff of air and the panels gliding '
        'apart on a small motor.',
    mono(
      (k) => mix([
        decay(hp(white(0.15, k.r), k.f(3000)), 0.03, attack: 0.008),
        at(
          0.04,
          db(
            env(
              motor(
                k,
                k.by(const [0.5, 0.6]),
                hz: k.by(const [150.0, 130.0]),
                whine: 2100,
              ),
              [0, 0, 0.05, 1, 0.4, 0.8, 0.5, 0],
            ),
            -6,
          ),
        ),
        at(0.04, db(slideRub(k, 0.5, hz: 1500, q: 1.5, rumble: 0.2), 3)),
        at(k.d(0.54), db(thump(k.f(150), t60: 0.05), -6)),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [
      Fit('roomObject', 'glassdoor'),
      Fit('roomObject', 'slider'),
      Fit('roomState', 'open'),
    ],
  ),
  Sfx(
    'world_shutter',
    'A roll-up shutter run up or down: slats rattling over the '
        'rollers, and the stop at the end.',
    mono((k) {
      final sec = k.d(k.by(const [1.1, 1.4]));
      final rate = k.by(const [22.0, 18.0]);
      return room(
        mix([
          env(
            scatter(
              sec,
              (sec * rate).round(),
              k.r,
              (r, t) => gain(
                ring(0.12, [
                  Mode(k.f(r.range(700, 1400)), 0.06, 1),
                  Mode(k.f(r.range(1800, 3600)), 0.04, 0.7),
                  Mode(k.f(r.range(4200, 6500)), 0.025, 0.4),
                ], r),
                r.range(0.4, 1),
              ),
            ),
            [0, 0.6, 0.1, 1, sec, 1],
          ),
          db(
            env(slideRub(k, sec / k.d(1), hz: 500, rumble: 1), [
              0,
              0,
              0.05,
              1,
              sec,
              1,
            ]),
            -3,
          ),
          at(
            sec,
            mix([
              metalHit(k, lo: 260, hi: 3500, t60: 0.5, count: 16),
              db(thump(k.f(80), t60: 0.15), -2),
            ]),
          ),
        ]),
        size: 0.35,
        mix: 0.12,
        tail: 0.3,
      );
    }),
    variations: 2,
    level: 1,
    maxSeconds: 3,
    fits: [
      Fit('roomObject', 'shutter'),
      Fit('roomState', 'half'),
      Fit('roomState', 'open'),
      Fit('roomState', 'closed'),
    ],
  ),
  Sfx(
    'world_gate',
    'An iron gate swung: a long squeal of the hinge and the clang as '
        'it meets its post.',
    mono(
      (k) => room(
        mix([
          db(
            creak(
              k,
              k.by(const [0.8, 1.0]),
              from: 110,
              to: k.by(const [190.0, 150.0]),
              body: k.by(const [2300.0, 1900.0]),
              q: 12,
              rough: 0.4,
            ),
            9,
          ),
          at(
            k.d(k.by(const [0.8, 1.0])),
            mix([
              ring(
                k.d(1.0),
                barModes(
                  k.f(k.by(const [420.0, 360.0])),
                  k.d(0.9),
                  count: 7,
                  bright: 0.75,
                  r: k.r,
                ),
                k.r,
              ),
              db(tick(k.r, hz: k.f(4000), ms: 1.5), -3),
              db(thump(k.f(110), t60: 0.08), -6),
            ]),
          ),
        ]),
        size: 0.35,
        mix: 0.12,
        tail: 0.4,
      ),
    ),
    variations: 2,
    maxSeconds: 3,
    fits: [
      Fit('roomObject', 'gate'),
      Fit('roomState', 'open'),
      Fit('roomState', 'closed'),
    ],
  ),
  Sfx(
    'world_knock',
    'Knocking on a door: three raps of knuckles on wood.',
    mono(
      (k) => room(
        mix([
          for (final (i, t) in k.by(const [
            [0.0, 0.17, 0.34],
            [0.0, 0.14, 0.4],
            [0.0, 0.2, 0.33],
          ]).indexed)
            at(
              t,
              db(
                _knock(k, k.r.jit(k.by(const [230.0, 200.0, 260.0]), 0.04)),
                i == 0 ? 0 : -1.5,
              ),
            ),
        ]),
        size: 0.25,
        mix: 0.12,
        tail: 0.2,
      ),
    ),
    variations: 3,
    fits: [Fit('roomState', 'closed'), Fit('move', 'doorOpen')],
  ),
  // --- Chests, crates and things that break ----------------------------------------
  Sfx(
    'world_chest_open',
    'A treasure chest opened: the catch, the lid creaking back and '
        'coming to rest.',
    mono(
      (k) => mix([
        clack(k, k.by(const [1900.0, 1650.0]), t60: 0.05, low: 0.6),
        at(
          0.08,
          creak(
            k,
            k.by(const [0.45, 0.55]),
            from: 70,
            to: k.by(const [150.0, 120.0]),
            body: 900,
            q: 4,
          ),
        ),
        at(
          k.d(k.by(const [0.5, 0.6])) + 0.08,
          mix([
            woodHit(k, hz: 180, ringSec: 0.09),
            db(thump(k.f(100), t60: 0.08), -14),
            db(clack(k, 2400, t60: 0.03), -8),
          ]),
        ),
      ]),
    ),
    variations: 2,
    fits: [
      Fit('move', 'openChest'),
      Fit('item', 'treasure'),
      Fit('item', 'trunk'),
      Fit('item', 'coffer'),
      Fit('effect', 'chest_open_sparkle'),
    ],
  ),
  Sfx(
    'world_chest_close',
    'A chest lid dropped shut: a hollow wooden thump and the catch.',
    mono(
      (k) => lean(
        mix([
          woodHit(k, hz: k.by(const [140.0, 165.0]), ringSec: 0.14),
          thump(k.f(k.by(const [80.0, 92.0])), t60: k.d(0.14)),
          db(burst(k.r, 0.03, lo: k.f(700), hi: k.f(4000), tau: 0.007), -5),
          at(0.04, db(clack(k, 2000, t60: 0.04), -6)),
        ]),
        -7,
      ),
    ),
    variations: 2,
    fits: [
      Fit('item', 'treasure'),
      Fit('item', 'trunk'),
      Fit('roomState', 'closed'),
    ],
  ),
  Sfx(
    'world_chest_locked',
    'A locked chest or padlock tried: the lid lifts a finger and '
        'drops, the lock rattling.',
    mono(
      (k) => mix([
        db(woodHit(k, hz: 190, ringSec: 0.06), -2),
        for (final t in k.by(const [
          [0.03, 0.09, 0.14],
          [0.03, 0.1],
        ]))
          at(t, db(clack(k, k.r.jit(2600, 0.1), t60: 0.05), -2)),
        at(0.17, db(woodHit(k, hz: 160, ringSec: 0.08), 0)),
      ]),
    ),
    variations: 2,
    fits: [
      Fit('item', 'padlock'),
      Fit('roomState', 'locked'),
      Fit('move', 'openChest'),
    ],
  ),
  Sfx(
    'world_crate_break',
    'A wooden crate or barrel smashed: boards cracking apart and '
        'pieces clattering down.',
    mono(
      (k) => lean(
        mix([
          burst(k.r, 0.05, lo: k.f(700), hi: k.f(7000), tau: 0.01),
          thump(k.f(90), t60: 0.12),
          scatter(
            k.d(k.by(const [0.5, 0.65, 0.42])),
            k.by(const [12, 15, 10]),
            k.r,
            (r, t) => gain(
              woodHit(k, hz: r.range(160, 520), ringSec: r.range(0.03, 0.08)),
              math.exp(-t * 5) * r.range(0.3, 1),
            ),
          ),
        ]),
        -6,
      ),
    ),
    variations: 3,
    level: 3,
    fits: [
      Fit('item', 'crate'),
      Fit('item', 'barrel'),
      Fit('roomObject', 'crate'),
      Fit('roomObject', 'fence'),
    ],
  ),
  Sfx(
    'world_pot_break',
    'A clay pot or a plate smashed: a sharp crack and shards '
        'skittering.',
    mono(
      (k) => mix([
        burst(k.r, 0.03, lo: k.f(1500), hi: k.f(10000), tau: 0.005),
        db(thump(k.f(200), t60: 0.05), -6),
        scatter(
          k.d(k.by(const [0.4, 0.5, 0.33])),
          k.by(const [14, 18, 11]),
          k.r,
          (r, t) => gain(
            ring(0.1, [
              Mode(k.f(r.range(1400, 3800)), r.range(0.02, 0.06), 1),
              Mode(k.f(r.range(3900, 7500)), r.range(0.015, 0.04), 0.6),
            ]),
            math.exp(-t * 6) * r.range(0.3, 1),
          ),
        ),
      ]),
    ),
    variations: 3,
    level: 2,
    fits: [Fit('roomObject', 'crate'), Fit('effect', 'debris_sparks')],
  ),
  Sfx(
    'world_glass_break',
    'A window or bottle smashed: the pane cracking through and glass '
        'raining down.',
    mono(
      (k) => mix([
        burst(k.r, 0.04, lo: k.f(2000), hi: k.f(14000), tau: 0.006),
        db(
          ring(0.3, plateModes(k.f(1800), k.f(9000), k.d(0.2), k.r, count: 14)),
          -4,
        ),
        at(
          0.03,
          scatter(
            k.d(k.by(const [0.7, 0.9, 0.55])),
            k.by(const [30, 38, 24]),
            k.r,
            (r, t) => gain(
              ring(0.15, [
                Mode(k.f(r.range(2500, 7000)), r.range(0.03, 0.12), 1),
                Mode(k.f(r.range(5000, 12000)), r.range(0.02, 0.07), 0.7),
              ]),
              math.exp(-t * 4) * r.range(0.25, 1),
            ),
          ),
        ),
      ]),
    ),
    variations: 3,
    level: 3,
    fits: [
      Fit('roomObject', 'window'),
      Fit('roomObject', 'glass'),
      Fit('roomState', 'broken'),
      Fit('car', 'window'),
    ],
  ),
  Sfx(
    'world_wall_break',
    'A wall or a fence broken through: a crash, then blocks and dust '
        'coming down.',
    mono((k) {
      final sec = k.d(k.by(const [0.9, 1.1]));
      return lean(
        drive(
          mix([
            thump(k.f(60), t60: k.d(0.3), drop: 2.5),
            burst(k.r, 0.12, lo: k.f(400), hi: k.f(6500), tau: 0.03),
            scatter(
              sec,
              k.by(const [26, 32]),
              k.r,
              (r, t) => gain(
                mix([
                  thump(k.f(r.range(110, 320)), t60: 0.05),
                  tick(r, hz: k.f(r.range(900, 4500)), ms: r.range(1.5, 4)),
                ]),
                math.exp(-t * 3) * r.range(0.3, 1),
              ),
            ),
            db(
              decay(
                bp(pink(sec, k.r), k.f(2500), q: 0.5),
                sec * 0.3,
                attack: 0.05,
              ),
              0,
            ),
          ]),
          0.7,
        ),
        -7,
      );
    }),
    variations: 2,
    level: 5,
    fits: [Fit('roomObject', 'fence'), Fit('effect', 'debris_sparks')],
  ),
  // --- Switches, levers, lifts --------------------------------------------------------
  Sfx(
    'world_switch',
    'A wall switch flicked: a small plastic snap. Take 1 is on, take '
        '2 is off (a touch lower).',
    mono(
      (k) => mix([
        clack(k, k.by(const [2600.0, 2200.0]), t60: 0.025, low: 0.4),
        at(
          0.012,
          db(tick(k.r, hz: k.f(k.by(const [4200.0, 3400.0])), ms: 1.5), -4),
        ),
      ]),
    ),
    variations: 2,
    level: -3,
    fits: [Fit('roomState', 'on'), Fit('roomState', 'off')],
  ),
  Sfx(
    'world_lever',
    'A big lever thrown: the grip let go, the arm ratcheting over and '
        'a heavy clunk home.',
    mono(
      (k) => mix([
        for (var i = 0; i < k.by(const [4, 5]); i++)
          at(
            0.05 + i * k.d(k.by(const [0.045, 0.038])),
            db(clack(k, 1700.0 + 90 * i, t60: 0.03), -5),
          ),
        db(creak(k, 0.25, from: 90, to: 140, body: 1500, q: 6), -8),
        at(
          k.d(0.3),
          lean(
            mix([
              clack(k, 700, t60: 0.1, low: 1.5),
              db(metalHit(k, lo: 260, hi: 3200, t60: 0.35, count: 12), -4),
              thump(k.f(85), t60: 0.12),
            ]),
            -5,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: 1,
    fits: [
      Fit('roomObject', 'lever'),
      Fit('roomState', 'on'),
      Fit('roomState', 'off'),
    ],
  ),
  Sfx(
    'world_button_floor',
    'A floor plate stepped on: stone sinking with a grind and '
        'settling with a knock.',
    mono(
      (k) => lean(
        mix([
          slideRub(
            k,
            k.by(const [0.25, 0.32]),
            hz: k.by(const [700.0, 560.0]),
            rumble: 1.2,
          ),
          at(
            k.d(k.by(const [0.25, 0.32])),
            mix([
              thump(k.f(75), t60: 0.14),
              burst(k.r, 0.05, lo: k.f(500), hi: k.f(3500), tau: 0.012),
              db(tick(k.r, hz: k.f(2500), ms: 2), -3),
            ]),
          ),
        ]),
        -12,
      ),
    ),
    variations: 2,
    level: 1,
    fits: [Fit('roomState', 'down'), Fit('roomState', 'up')],
  ),
  Sfx(
    'world_button_press',
    'A machine button pressed: plastic travel and its click.',
    mono(
      (k) => mix([
        db(
          thump(k.f(k.by(const [320.0, 280.0, 360.0])), t60: 0.03, drop: 1.3),
          -3,
        ),
        tick(k.r, hz: k.f(k.by(const [3100.0, 2700.0, 3500.0])), ms: 1.5, q: 2),
        at(
          k.by(const [0.05, 0.065, 0.045]),
          db(tick(k.r, hz: k.f(2300), ms: 1.5), -6),
        ),
      ]),
    ),
    variations: 3,
    level: -4,
    fits: [
      Fit('roomSound', 'remote'),
      Fit('roomSound', 'arcade'),
      Fit('roomState', 'on'),
    ],
  ),
  Sfx(
    'world_lift_start',
    'A lift setting off: the brake letting go and the motor winding '
        'up.',
    mono(
      (k) => mix([
        mix([
          clack(k, 900, t60: 0.07, low: 1),
          db(thump(k.f(95), t60: 0.1), -4),
        ]),
        at(
          0.08,
          env(
            motor(
              k,
              k.by(const [0.9, 1.1]),
              hz: k.by(const [95.0, 82.0]),
              whine: 1300,
            ),
            [0, 0, 0.1, 1, 2, 1],
          ),
        ),
      ]),
    ),
    variations: 2,
    fits: [Fit('roomObject', 'lift')],
  ),
  Sfx(
    'world_lift_loop',
    'A lift moving (loop): the motor droning and the car humming on '
        'its rails.',
    mono((k) {
      const len = 2.0, xf = 0.25;
      final hz = (k.f(95) * len).round() / len;
      final kk = Knobs(r: k.r, pitch: hz / 95);
      return seamless(
        mix([
          motor(kk, len + xf, hz: 95, whine: 1300, steady: true),
          db(
            flutter(
              bp(pink(len + xf, k.r), k.f(500), q: 0.6),
              k.r,
              hz: 6,
              depth: 0.3,
            ),
            4,
          ),
        ]),
        xf,
      );
    }),
    variations: 1,
    loop: true,
    level: -3,
    fits: [Fit('roomObject', 'lift')],
  ),
  Sfx(
    'world_lift_stop',
    'A lift arriving: the motor winding down, the car settling and a '
        'bell.',
    mono(
      (k) => mix([
        env(
          motor(
            Knobs(r: k.r, pitch: k.pitch, size: k.size),
            0.5,
            hz: 95,
            whine: 1300,
            steady: true,
          ),
          [0, 1, 0.45, 0],
        ),
        at(
          0.4,
          lean(
            mix([
              thump(k.f(80), t60: 0.14),
              db(clack(k, 800, t60: 0.08, low: 1), -3),
            ]),
            -6,
          ),
        ),
        at(
          k.d(0.62),
          room(
            mix([
              glass(
                k.f(k.by(const [1568.0, 1760.0])),
                k.r,
                t60: k.d(0.9),
                bright: 0.7,
              ),
              db(tick(k.r, hz: 4000, ms: 1.5), -6),
            ]),
            size: 0.3,
            mix: 0.12,
            tail: 0.3,
          ),
        ),
      ]),
    ),
    variations: 2,
    fits: [Fit('roomObject', 'lift')],
  ),
  // --- Storage ---------------------------------------------------------------------------
  Sfx(
    'world_drawer_open',
    'A drawer pulled out: wood sliding on wood and things shifting '
        'inside.',
    mono(
      (k) => mix([
        slideRub(
          k,
          k.by(const [0.28, 0.35, 0.22]),
          hz: k.by(const [1400.0, 1150.0, 1650.0]),
          q: 1.2,
          rumble: 0.6,
        ),
        at(
          k.d(k.by(const [0.28, 0.35, 0.22])),
          db(woodHit(k, hz: 280, ringSec: 0.04), -3),
        ),
        at(
          k.d(0.2),
          db(
            scatter(
              0.12,
              3,
              k.r,
              (r, t) => clack(k, r.range(1800, 3200), t60: 0.03),
            ),
            -10,
          ),
        ),
      ]),
    ),
    variations: 3,
    level: -2,
    fits: [Fit('roomObject', 'drawer'), Fit('roomState', 'open')],
  ),
  Sfx(
    'world_drawer_close',
    'A drawer pushed shut: the slide and a wooden bump.',
    mono(
      (k) => mix([
        slideRub(
          k,
          k.by(const [0.2, 0.26, 0.16]),
          hz: k.by(const [1300.0, 1050.0, 1500.0]),
          q: 1.2,
          rumble: 0.6,
        ),
        at(
          k.d(k.by(const [0.2, 0.26, 0.16])),
          lean(
            mix([
              woodHit(k, hz: 210, ringSec: 0.07),
              thump(k.f(110), t60: 0.07),
            ]),
            -6,
          ),
        ),
      ]),
    ),
    variations: 3,
    level: -1,
    fits: [Fit('roomObject', 'drawer'), Fit('roomState', 'closed')],
  ),
  Sfx(
    'world_cupboard',
    'A wardrobe or cupboard door: the catch popping and a short '
        'creak.',
    mono(
      (k) => mix([
        mix([
          tick(k.r, hz: k.f(2200), ms: 2),
          db(thump(k.f(260), t60: 0.03), -4),
        ]),
        at(
          0.04,
          db(
            creak(
              k,
              k.by(const [0.22, 0.3]),
              from: 90,
              to: k.by(const [170.0, 140.0]),
              body: 1500,
              q: 5,
            ),
            -2,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -3,
    fits: [Fit('roomObject', 'wardrobe'), Fit('roomState', 'open')],
  ),
  Sfx(
    'world_locker',
    'A metal locker door: thin steel banging and buzzing in its '
        'frame.',
    mono(
      (k) => mix([
        clack(k, 1400, t60: 0.04, low: 0.6),
        at(
          0.03,
          metalHit(
            k,
            lo: k.by(const [240.0, 290.0, 200.0]),
            hi: 5000,
            t60: k.by(const [0.45, 0.35, 0.55]),
            count: 18,
          ),
        ),
        at(
          0.03,
          db(
            tremolo(
              ring(0.4, [
                Mode(k.f(k.by(const [330.0, 390.0, 280.0])), k.d(0.3), 1),
              ]),
              48,
              0.9,
              wave: Wave.square,
            ),
            -6,
          ),
        ),
      ]),
    ),
    variations: 3,
    fits: [
      Fit('roomObject', 'lockers'),
      Fit('roomState', 'open'),
      Fit('roomState', 'closed'),
    ],
  ),
  Sfx(
    'world_fridge',
    'A fridge opened: the seal peeling off with a soft suck, bottles '
        'chinking in the door.',
    mono(
      (k) => mix([
        decay(
          lp(white(0.12, k.r), glide(k.f(300), k.f(2200), 0.05), q: 3),
          0.03,
          attack: 0.02,
        ),
        db(thump(k.f(130), t60: 0.06), -4),
        at(
          0.12,
          db(
            scatter(
              k.d(0.25),
              k.by(const [3, 4]),
              k.r,
              (r, t) =>
                  glass(k.f(r.range(2200, 3600)), r, t60: 0.15, bright: 0.8),
            ),
            -8,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [Fit('roomObject', 'kt_fridge_main'), Fit('roomState', 'open')],
  ),
  // --- Machines of a modern town -----------------------------------------------------------
  Sfx(
    'world_vending',
    'A vending machine used: the coin dropping through, a button, a '
        'whirr and the can landing in the tray.',
    mono(
      (k) => mix([
        for (final (i, t) in const [0.0, 0.07, 0.12].indexed)
          at(t, db(coin(k.f(4600.0 + 500 * i), k.r, t60: 0.1), -6.0 - 2 * i)),
        at(
          0.3,
          db(
            mix([tick(k.r, hz: k.f(2800), ms: 2), thump(k.f(300), t60: 0.03)]),
            -4,
          ),
        ),
        at(
          0.4,
          db(
            env(motor(k, 0.4, hz: 130, whine: 1900), [
              0,
              0,
              0.05,
              1,
              0.35,
              1,
              0.4,
              0,
            ]),
            -10,
          ),
        ),
        at(
          k.d(k.by(const [0.85, 0.95])),
          lean(
            mix([
              thump(k.f(100), t60: 0.1),
              db(metalHit(k, lo: 500, hi: 4500, t60: 0.15, count: 10), -4),
              ring(0.2, [
                Mode(k.f(k.by(const [1150.0, 1000.0])), 0.1, 1),
                Mode(k.f(2650), 0.07, 0.6),
              ], k.r),
            ]),
            -6,
          ),
        ),
      ]),
    ),
    variations: 2,
    fits: [Fit('roomObject', 'gr_vend_window'), Fit('roomSound', 'arcade')],
  ),
  Sfx(
    'world_arcade_coin',
    'A coin into an arcade cabinet: down the chute, and the machine '
        'chirping its credit.',
    mono(
      (k) => mix([
        db(coin(k.f(5000), k.r, t60: 0.12), -4),
        at(0.06, db(coin(k.f(4300), k.r, t60: 0.1), -8)),
        at(
          0.13,
          db(mix([thump(k.f(220), t60: 0.04), clack(k, 1500, t60: 0.04)]), -6),
        ),
        at(
          0.25,
          db(
            chip('nes', 'pulse', [
              for (final n in k.by(const [
                [7, 12, 19],
                [5, 12, 17],
              ]))
                ...chipNote(k.f(note(n)), 4, from: 0.9, to: 0.7, timbre: 0.25),
              ...chipNote(k.f(note(24)), 10, from: 0.9, to: 0.05, timbre: 0.25),
            ]),
            -6,
          ),
        ),
      ]),
    ),
    variations: 2,
    tags: {'chip': 'nes'},
    fits: [Fit('roomSound', 'arcade'), Fit('roomObject', 'claw')],
  ),
  Sfx(
    'world_arcade_blips',
    'An arcade cabinet playing to itself: a burst of chip blips, '
        'zaps and a little run of notes. The takes are different '
        'machines.',
    mono((k) {
      final r = k.r;
      final scale = k.by(const [
        [0, 3, 7, 10, 12],
        [0, 4, 7, 9, 12],
        [0, 2, 7, 12, 14],
        [0, 5, 7, 10, 15],
      ]);
      final speed = k.by(const [3, 4, 2, 5]);
      return mix([
        chip(k.by(const ['nes', 'gb', 'nes', 'gb']), 'pulse', [
          for (var i = 0; i < 10; i++)
            ...chipNote(
              k.f(note(scale[r.i(scale.length)] + 12 * r.i(2))),
              speed,
              from: 0.8,
              to: 0.5,
              timbre: r.u() < 0.5 ? 0.25 : 0.5,
            ),
        ]),
        at(
          k.by(const [0.5, 0.75, 0.3, 0.9]),
          db(
            chip('nes', 'pulse', [
              for (var i = 0; i < 14; i++)
                (k.f(1800.0 * math.pow(0.84, i)), 0.8 * (1 - i / 14), 0.125),
            ]),
            -3,
          ),
        ),
        at(
          k.by(const [0.2, 0.05, 0.55, 0.4]),
          db(
            chip('nes', 'noise', chipNote(k.f(900), 6, from: 0.7, to: 0.05)),
            -6,
          ),
        ),
      ]);
    }),
    variations: 4,
    level: -2,
    tags: {'chip': 'nes+gb'},
    fits: [Fit('roomSound', 'arcade')],
  ),
  Sfx(
    'world_claw',
    'A claw machine working: the gantry motor whirring and the claw '
        'snapping shut.',
    mono(
      (k) => mix([
        db(
          env(
            motor(
              k,
              k.by(const [0.7, 0.9]),
              hz: k.by(const [170.0, 150.0]),
              whine: 2400,
            ),
            [0, 0, 0.05, 1, k.d(0.65), 1, k.d(0.7), 0],
          ),
          -4,
        ),
        at(
          k.d(k.by(const [0.8, 1.0])),
          mix([
            clack(k, 2000, t60: 0.04, low: 0.5),
            at(0.02, db(clack(k, 2700, t60: 0.03), -3)),
          ]),
        ),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [Fit('roomObject', 'claw'), Fit('roomSound', 'arcade')],
  ),
  Sfx(
    'world_tv_on',
    'An old tube TV switched on: the button, a thump of the tube '
        'charging and static rushing up.',
    mono(
      (k) => mix([
        mix([
          tick(k.r, hz: k.f(2500), ms: 2),
          db(thump(k.f(280), t60: 0.03), -3),
        ]),
        at(
          0.05,
          db(thump(k.f(k.by(const [95.0, 82.0])), t60: 0.25, drop: 1.4), -10),
        ),
        at(
          0.05,
          db(
            env(lp(hp(white(k.d(0.5), k.r), k.f(800)), k.f(4500)), [
              0,
              0,
              0.03,
              1,
              0.12,
              0.35,
              k.d(0.5),
              0,
            ]),
            -3,
          ),
        ),
        at(
          0.08,
          db(
            swell(
              osc(
                k.d(0.4),
                slide(k.f(3000), k.f(k.by(const [9000.0, 8000.0])), k.d(0.3)),
              ),
              peakAt: 0.3,
            ),
            -20,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [
      Fit('roomObject', 'tv'),
      Fit('roomObject', 'crt'),
      Fit('roomState', 'on'),
    ],
  ),
  Sfx(
    'world_tv_off',
    'A tube TV switched off: the button and the picture collapsing '
        'with a falling whine and a pop.',
    mono(
      (k) => mix([
        mix([
          tick(k.r, hz: k.f(2300), ms: 2),
          db(thump(k.f(260), t60: 0.03), -3),
        ]),
        at(
          0.03,
          db(
            decay(
              osc(
                0.3,
                slide(k.f(k.by(const [7000.0, 6000.0])), k.f(300), k.d(0.2)),
              ),
              0.07,
            ),
            -8,
          ),
        ),
        at(0.04, db(decay(hp(white(0.08, k.r), k.f(3000)), 0.015), -8)),
        at(0.06, db(thump(k.f(110), t60: 0.1), -6)),
      ]),
    ),
    variations: 2,
    level: -3,
    fits: [
      Fit('roomObject', 'tv'),
      Fit('roomObject', 'crt'),
      Fit('roomState', 'off'),
    ],
  ),
  Sfx(
    'world_tv_static_loop',
    'A TV on a dead channel (loop): hiss with the low buzz of the '
        'set under it.',
    mono((k) {
      const len = 1.5, xf = 0.2;
      final hz = (k.f(60) * len).round() / len;
      return seamless(
        mix([
          flutter(
            lp(hp(white(len + xf, k.r), k.f(700)), k.f(6500)),
            k.r,
            hz: 30,
            depth: 0.25,
          ),
          db(lp(osc(len + xf, hz, wave: Wave.saw), k.f(900)), -10),
        ]),
        xf,
      );
    }),
    variations: 1,
    loop: true,
    level: -4,
    fits: [Fit('roomState', 'static'), Fit('roomObject', 'tv')],
  ),
  Sfx(
    'world_tape',
    'A cassette deck: the door pushed shut on the tape and the play '
        'key going down.',
    mono(
      (k) => mix([
        mix([
          clack(k, k.by(const [1700.0, 1500.0]), t60: 0.04, low: 0.6),
          db(ring(0.08, [Mode(k.f(2900), 0.04, 1)]), -8),
        ]),
        at(
          k.d(k.by(const [0.3, 0.36])),
          mix([
            clack(k, 1100, t60: 0.05, low: 1),
            at(0.02, db(clack(k, 2300, t60: 0.03), -4)),
          ]),
        ),
        at(
          k.d(0.36),
          db(
            env(
              mix([
                hp(white(0.4, k.r), k.f(4000)),
                db(motor(k, 0.4, hz: 100, whine: 800), -6),
              ]),
              [0, 0, 0.08, 1, 0.3, 0.7, 0.4, 0],
            ),
            -16,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [Fit('roomSound', 'tape'), Fit('roomSound', 'boombox')],
  ),
  Sfx(
    'world_cd',
    'A CD player: the lid clicking shut and the disc spinning up to '
        'speed.',
    mono(
      (k) => mix([
        mix([
          clack(k, k.by(const [2300.0, 2000.0]), t60: 0.03, low: 0.4),
        ]),
        at(
          0.15,
          db(
            env(
              mix([
                bp(
                  white(k.d(0.8), k.r),
                  slide(k.f(900), k.f(k.by(const [4200.0, 3600.0])), k.d(0.6)),
                  q: 5,
                ),
                db(
                  osc(
                    k.d(0.8),
                    slide(k.f(60), k.f(360), k.d(0.6)),
                    wave: Wave.tri,
                  ),
                  -18,
                ),
              ]),
              [0, 0, 0.1, 1, k.d(0.6), 0.8, k.d(0.8), 0],
            ),
            -6,
          ),
        ),
        at(
          0.15 + k.d(0.3),
          db(
            scatter(
              0.3,
              5,
              k.r,
              (r, t) => tick(r, hz: k.f(r.range(4000, 7000)), ms: 0.8),
            ),
            -10,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -4,
    fits: [Fit('roomSound', 'cdplayer'), Fit('roomSound', 'hifi')],
  ),
  Sfx(
    'world_hifi_on',
    'A hi-fi or boombox switched on: the power button, a relay and '
        'the speakers thumping awake.',
    mono(
      (k) => mix([
        mix([clack(k, 1800, t60: 0.03, low: 0.5)]),
        at(k.by(const [0.18, 0.24]), db(tick(k.r, hz: k.f(3200), ms: 1.5), -4)),
        at(
          k.by(const [0.2, 0.26]),
          lean(
            mix([
              thump(k.f(k.by(const [70.0, 60.0])), t60: 0.2, drop: 1.5),
              db(decay(lp(pink(0.3, k.r), k.f(1200)), 0.08), 16),
            ]),
            -10,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [
      Fit('roomSound', 'hifi'),
      Fit('roomSound', 'boombox'),
      Fit('roomState', 'on'),
    ],
  ),
  // --- Moving and handling things ------------------------------------------------------------
  Sfx(
    'world_push_loop',
    'A heavy block or crate pushed along the floor (loop): a steady '
        'grinding scrape.',
    mono((k) {
      const len = 1.6, xf = 0.25;
      return seamless(
        mix([
          flutter(
            bp(pink(len + xf, k.r), k.f(700), q: 0.7),
            k.r,
            hz: 14,
            depth: 0.5,
          ),
          db(
            flutter(lp(brown(len + xf, k.r), k.f(300)), k.r, hz: 9, depth: 0.4),
            -20,
          ),
          db(
            scatter(
              len + xf,
              40,
              k.r,
              (r, t) =>
                  tick(r, hz: k.f(r.range(1200, 4000)), ms: r.range(1, 3)),
            ),
            -8,
          ),
        ]),
        xf,
      );
    }),
    variations: 1,
    loop: true,
    fits: [
      Fit('move', 'push'),
      Fit('move', 'pull'),
      Fit('roomObject', 'crate'),
    ],
  ),
  Sfx(
    'world_keys',
    'A key or a bunch of keys picked up or handled: small bright '
        'metal chinking.',
    mono(
      (k) => scatter(
        k.d(k.by(const [0.25, 0.32, 0.2])),
        k.by(const [5, 7, 4]),
        k.r,
        (r, t) => gain(
          ring(0.45, [
            Mode(k.f(r.range(2600, 4200)), r.range(0.18, 0.4), 1),
            Mode(k.f(r.range(5000, 7500)), r.range(0.05, 0.12), 0.7),
            Mode(k.f(r.range(8000, 11000)), 0.04, 0.4),
          ], r),
          r.range(0.3, 1),
        ),
      ),
    ),
    variations: 3,
    level: -3,
    fits: [
      Fit('item', 'key'),
      Fit('move', 'pickUp'),
      Fit('move', 'receiveItem'),
    ],
  ),
  Sfx(
    'world_paper',
    'A note, a letter or a page turned: paper rasping and snapping '
        'flat.',
    mono(
      (k) => mix([
        swell(
          bp(
            white(k.d(k.by(const [0.22, 0.28, 0.18])), k.r),
            slide(k.f(2200), k.f(k.by(const [5200.0, 4400.0, 6000.0])), 0.2),
            q: 0.8,
          ),
          peakAt: 0.6,
          sharp: 1.3,
        ),
        db(
          scatter(
            k.d(0.2),
            10,
            k.r,
            (r, t) => tick(r, hz: k.f(r.range(2500, 7000)), ms: 0.8),
          ),
          -8,
        ),
        at(
          k.d(k.by(const [0.2, 0.26, 0.16])),
          db(decay(bp(white(0.04, k.r), k.f(1800), q: 0.8), 0.006), -2),
        ),
      ]),
    ),
    variations: 3,
    level: -5,
    fits: [Fit('move', 'inspect'), Fit('item', 'book')],
  ),
];
