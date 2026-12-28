// Menus and dialogue: the sounds a player hears most, so they are
// short, soft at the edges and never harsh. Each is a small click (the
// button), a body (a glass or FM bell, a pluck) and a short room.
import '../dsp.dart';
import '../sound.dart';
import 'common.dart';

const _a = 0; // semitones above A4, for reading the notes below
const _c5 = 3, _d5 = 5, _e5 = 7, _g5 = 10, _a5 = 12;
const _c6 = 15, _d6 = 17, _e6 = 19, _g6 = 22, _a6 = 24, _c7 = 27;

final List<Sfx> uiSounds = [
  Sfx(
    tags: {'set': 'clean', 'event': 'move'},
    'ui_move',
    'Cursor moves one step in a menu: a soft wooden tick.',
    mono((k) {
      final hz = k.f(k.r.jit(1500, 0.03));
      return mix([
        ring(0.08, [
          Mode(hz, 0.045, 1),
          Mode(hz * 2.3, 0.025, 0.5),
          Mode(hz * 3.9, 0.015, 0.25),
        ], k.r),
        db(tick(k.r, hz: k.f(5200), ms: 1.2), -8),
      ]);
    }),
    variations: 3,
    level: -4,
    fits: [
      Fit('ui', 'select_bar'),
      Fit('ui', 'select_frame'),
      Fit('ui', 'dpad'),
    ],
  ),
  Sfx(
    'ui_move_page',
    'Changes page or tab: a quick paper-like flick and a tick.',
    mono(
      (k) => mix([
        db(whoosh(k.d(0.09), k.r, from: k.f(900), to: k.f(4500), q: 0.9), -2),
        at(
          0.05,
          ring(0.07, [Mode(k.f(1900), 0.05, 1), Mode(k.f(4100), 0.02, 0.4)]),
        ),
      ]),
    ),
    variations: 2,
    level: -3,
    fits: [Fit('ui', 'arrow_next'), Fit('ui', 'pill')],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'confirm'},
    'ui_confirm',
    'Confirm / OK: a button click, then two glass notes going up.',
    mono(
      (k) => room(
        mix([
          db(tick(k.r, hz: 3800, ms: 1.5), -6),
          glass(k.f(note(_e6)), k.r, t60: k.d(0.22), bright: 0.5),
          at(0.065, glass(k.f(note(_a6)), k.r, t60: k.d(0.42), bright: 0.6)),
          db(at(0.065, fmBell(k.f(note(_a5)), t60: k.d(0.3), index: 1.2)), -9),
        ]),
        size: 0.25,
        mix: 0.12,
        tail: 0.3,
      ),
    ),
    variations: 1,
    fits: [
      Fit('ui', 'button'),
      Fit('ui', 'button_round'),
      Fit('ui', 'press_blink'),
    ],
  ),
  Sfx(
    'ui_confirm_big',
    'A big yes (start game, accept a quest): a rising swell into a '
        'bright chord.',
    mono(
      (k) => room(
        mix([
          db(whoosh(0.22, k.r, from: 500, to: 7000, peakAt: 0.9, sharp: 3), -6),
          at(0.2, db(thump(k.f(90), t60: 0.18), -3)),
          for (final (i, n) in [_a5, _e6, _a6, _c7 + 1].indexed)
            at(
              0.2 + i * 0.012,
              db(glass(k.f(note(n)), k.r, t60: k.d(0.9)), -3.0 * i),
            ),
          at(0.2, db(fmBell(k.f(note(_a)), t60: k.d(0.7), index: 2), -6)),
          at(0.22, db(sparkle(k.d(0.6), k.r, count: 14), -14)),
        ]),
        size: 0.45,
        mix: 0.18,
        tail: 0.6,
      ),
    ),
    variations: 1,
    level: 2,
    fits: [Fit('ui', 'title_plate'), Fit('ui', 'button')],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'cancel'},
    'ui_cancel',
    'Cancel / back: the confirm turned round, two darker notes going '
        'down, softer.',
    mono(
      (k) => room(
        lp(
          mix([
            db(tick(k.r, hz: 2600, ms: 1.5), -8),
            glass(k.f(note(_e6)), k.r, t60: k.d(0.16), bright: 0.3),
            at(0.06, glass(k.f(note(_a5)), k.r, t60: k.d(0.3), bright: 0.25)),
            db(at(0.06, pluck(k.f(note(_a)), t60: 0.2, open: 5)), -8),
          ]),
          5200,
        ),
        size: 0.25,
        mix: 0.1,
        tail: 0.25,
      ),
    ),
    variations: 1,
    level: -2,
    fits: [Fit('ui', 'button')],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'error'},
    'ui_error',
    'Not allowed (no money, greyed-out choice): two dull low buzzes, '
        'like a hand refused.',
    mono((k) {
      Sig buzz(double sec) => env(
        lp(
          mix([
            osc(sec, k.f(146), wave: Wave.square),
            osc(sec, k.f(153), wave: Wave.saw),
            db(osc(sec, k.f(73)), -6),
          ]),
          2400,
          q: 1.4,
        ),
        [0, 0, 0.004, 1, sec - 0.02, 0.8, sec, 0],
      );
      return drive(
        mix([
          buzz(0.075),
          at(0.11, buzz(0.11)),
          db(thump(k.f(70), t60: 0.08), -4),
        ]),
        0.6,
      );
    }),
    variations: 1,
    level: -1,
    fits: [Fit('ui', 'button')],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'open'},
    'ui_open',
    'A window or menu opens: air rushing up into a small glass ping.',
    mono(
      (k) => room(
        mix([
          db(whoosh(k.d(0.13), k.r, from: 500, to: 5000, peakAt: 0.7), -3),
          at(0.1, glass(k.f(note(_d6)), k.r, t60: k.d(0.25), bright: 0.4)),
        ]),
        size: 0.2,
        mix: 0.1,
        tail: 0.2,
      ),
    ),
    variations: 1,
    level: -3,
    fits: [
      Fit('ui', 'window'),
      Fit('ui', 'window_frame'),
      Fit('ui', 'panel_inset'),
    ],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'close'},
    'ui_close',
    'A window or menu closes: the air falling away and a low tap.',
    mono(
      (k) => mix([
        db(whoosh(k.d(0.12), k.r, from: 4500, to: 450, peakAt: 0.25), -3),
        at(
          0.08,
          db(glass(k.f(note(_d5)), k.r, t60: k.d(0.12), bright: 0.2), -3),
        ),
        at(0.08, db(thump(k.f(140), t60: 0.05), -8)),
      ]),
    ),
    variations: 1,
    level: -4,
    fits: [Fit('ui', 'window'), Fit('ui', 'window_frame')],
  ),
  Sfx(
    'ui_toggle_on',
    'A switch or checkbox turned on: a click and a small note up.',
    mono(
      (k) => mix([
        tick(k.r, hz: 3000, ms: 2),
        db(thump(k.f(300), t60: 0.03, drop: 1.5), -6),
        at(0.03, db(fmBell(k.f(note(_g6)), t60: 0.12, index: 1), -4)),
      ]),
    ),
    variations: 1,
    level: -3,
    fits: [Fit('ui', 'toggle'), Fit('ui', 'checkbox'), Fit('ui', 'radio')],
  ),
  Sfx(
    'ui_toggle_off',
    'A switch or checkbox turned off: the click and a small note down.',
    mono(
      (k) => mix([
        tick(k.r, hz: 2400, ms: 2),
        db(thump(k.f(240), t60: 0.03, drop: 1.5), -6),
        at(0.03, db(fmBell(k.f(note(_c6)), t60: 0.1, index: 0.8), -5)),
      ]),
    ),
    variations: 1,
    level: -4,
    fits: [Fit('ui', 'toggle'), Fit('ui', 'checkbox')],
  ),
  Sfx(
    'ui_slider',
    'A slider or number moving one notch. Raise the pitch knob with '
        'the value for a rising run.',
    mono(
      (k) => mix([
        db(tick(k.r, hz: k.f(4200), ms: 1), -3),
        ring(0.05, [Mode(k.f(k.r.jit(2400, 0.02)), 0.03, 1)]),
      ]),
    ),
    variations: 3,
    level: -7,
    fits: [Fit('ui', 'bar_fill'), Fit('ui', 'bar_frame')],
  ),
  Sfx(
    'ui_target',
    'Picking a target in battle: a sharper, glassier tick than the '
        'menu cursor.',
    mono(
      (k) => mix([
        tick(k.r, hz: k.f(6000), ms: 1.2),
        glass(k.f(k.r.jit(note(_c7), 0.01)), k.r, t60: 0.09, bright: 0.8),
      ]),
    ),
    variations: 2,
    level: -4,
    fits: [
      Fit('ui', 'arrow_target'),
      Fit('ui', 'marker_diamond'),
      Fit('ui', 'select_brackets'),
    ],
  ),
  Sfx(
    'ui_turn_ready',
    "A fighter's turn comes up: one clear ding with an octave above.",
    mono(
      (k) => room(
        mix([
          fmBell(k.f(note(_a6)), t60: k.d(0.5), ratio: 2, index: 1.4),
          db(glass(k.f(note(_a6 + 12)), k.r, t60: k.d(0.3)), -10),
          db(tick(k.r, hz: 5000, ms: 1), -10),
        ]),
        size: 0.3,
        mix: 0.12,
        tail: 0.3,
      ),
    ),
    variations: 1,
    fits: [Fit('ui', 'turn_slot')],
  ),
  for (final (id, hz, what) in [
    ('low', 118.0, 'a deep voice'),
    ('mid', 215.0, 'an everyday voice'),
    ('high', 370.0, 'a child or small creature'),
  ])
    Sfx(
      'ui_text_$id',
      'Dialogue text blip, $what: a tiny spoken vowel a letter. The '
          'takes are different vowels: play them in random order.',
      mono((k) {
        // (first formant, second formant) of a, e, i, o, u.
        final (f1, f2) = k.by(const [
          (800.0, 1250.0),
          (520.0, 1900.0),
          (320.0, 2300.0),
          (480.0, 900.0),
          (340.0, 780.0),
          (650.0, 1600.0),
        ]);
        final p = k.f(hz) * k.r.range(0.94, 1.07);
        final big = (hz < 150 ? 0.85 : (hz > 300 ? 1.18 : 1.0)) * k.sizeF;
        final src = voiceSource(
          0.07,
          line(p * 1.04, p * 0.94, 0.06),
          k.r,
          breath: 0.05,
        );
        return env(
          formants(src, [
            (f1 * big, 6.0, 1.0),
            (f2 * big, 8.0, 0.6),
            (2700.0 * big, 8.0, 0.25),
          ]),
          [0, 0, 0.006, 1, 0.03, 0.8, 0.06, 0],
        );
      }),
      variations: 6,
      tags: {'voice': true},
      level: -4,
      fits: [Fit('move', 'talk'), Fit('ui', 'dialog_tail')],
    ),
  Sfx(
    tags: {'set': 'clean', 'event': 'text'},
    'ui_text_type',
    'Text typed out by a machine or a narrator: a small key tap a '
        'letter.',
    mono(
      (k) => mix([
        tick(k.r, hz: k.f(k.r.jit(2700, 0.12)), ms: 2.2, q: 1),
        db(thump(k.f(k.r.jit(330, 0.1)), t60: 0.03, drop: 1.4), -5),
        db(at(0.012, tick(k.r, hz: k.f(1500), ms: 3)), -9),
      ]),
    ),
    variations: 5,
    level: -6,
    fits: [Fit('ui', 'dialog_tail')],
  ),
  Sfx(
    'ui_text_robot',
    'Text blip for a robot or a computer screen: a short buzzy tone, '
        'the takes on different notes.',
    mono((k) {
      final hz = k.f(note(k.by(const [-5, -2, 0, 3, 5])));
      return env(
        crush(
          bp(osc(0.06, hz, wave: Wave.pulse, width: 0.25), hz * 3, q: 1.5),
          bits: 8,
          hold: 4,
        ),
        [0, 0, 0.003, 1, 0.035, 0.7, 0.05, 0],
      );
    }),
    variations: 5,
    level: -6,
    fits: [Fit('ui', 'dialog_tail')],
  ),
  Sfx(
    'ui_text_next',
    'Dialogue moves on to the next box: a soft pluck.',
    mono(
      (k) => mix([
        pluck(k.f(note(_a5)), t60: 0.16, open: 6),
        db(tick(k.r, hz: 3000, ms: 1.5), -10),
      ]),
    ),
    variations: 1,
    level: -4,
    fits: [Fit('ui', 'arrow_next'), Fit('ui', 'dialog_tail')],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'level_up'},
    'ui_level_up',
    'Level up: bell notes running up into a held bright chord with '
        'sparkle falling off it. A sting, not a tune.',
    mono((k) {
      const run = [_c5, _e5, _g5, _c6, _e6, _g6];
      final step = k.d(0.075);
      final end = run.length * step;
      return room(
        mix([
          for (final (i, n) in run.indexed)
            at(
              i * step,
              mix([
                glass(k.f(note(n)), k.r, t60: 0.35),
                db(fmBell(k.f(note(n - 12)), t60: 0.25, index: 1.5), -8),
              ]),
            ),
          db(
            whoosh(end, k.r, from: 600, to: 8000, peakAt: 0.95, sharp: 2),
            -12,
          ),
          for (final (i, n) in [_c6, _e6, _g6, _c7].indexed)
            at(
              end + i * 0.008,
              db(
                glass(k.f(note(n)), k.r, t60: k.d(1.3), bright: 0.7),
                -2.0 * i,
              ),
            ),
          at(end, db(fmBell(k.f(note(_c5)), t60: k.d(1.0), index: 2.2), -5)),
          at(end, db(thump(k.f(98), t60: 0.2), -6)),
          at(end + 0.03, db(sparkle(k.d(0.9), k.r, count: 26), -13)),
        ]),
        size: 0.5,
        mix: 0.2,
        tail: 0.7,
      );
    }),
    variations: 1,
    level: 2,
    maxSeconds: 3,
    fits: [
      Fit('effect', 'level_up'),
      Fit('effect', 'level_up_column'),
      Fit('move', 'victory'),
    ],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'save'},
    'ui_save',
    'Game saved: three quick data chirps, then a warm two-note chime.',
    mono(
      (k) => room(
        mix([
          for (var i = 0; i < 3; i++)
            at(
              i * 0.055,
              db(
                decay(
                  fm(0.04, k.f(1800.0 + 500 * i), ratio: 1.5, index: 3),
                  0.012,
                ),
                -8.0 - i,
              ),
            ),
          at(0.2, fmBell(k.f(note(_d5)), t60: k.d(0.8), ratio: 2, index: 1.6)),
          at(0.3, fmBell(k.f(note(_a5)), t60: k.d(1.0), ratio: 2, index: 1.4)),
          at(0.3, db(glass(k.f(note(_d6)), k.r, t60: k.d(0.7)), -8)),
        ]),
        size: 0.4,
        mix: 0.18,
        tail: 0.5,
      ),
    ),
    variations: 1,
    fits: [
      Fit('effect', 'save_point_glow'),
      Fit('effect', 'save_crystal_glow'),
    ],
  ),
  Sfx(
    'ui_load',
    'Game loaded / continue: the save chime the other way round, '
        'ending on the higher note.',
    mono(
      (k) => room(
        mix([
          fmBell(k.f(note(_a)), t60: k.d(0.6), ratio: 2, index: 1.6),
          at(0.1, fmBell(k.f(note(_d5)), t60: k.d(0.7), ratio: 2, index: 1.4)),
          at(0.2, fmBell(k.f(note(_a5)), t60: k.d(0.9), ratio: 2, index: 1.2)),
          at(0.2, db(sparkle(0.4, k.r, count: 8), -16)),
        ]),
        size: 0.4,
        mix: 0.18,
        tail: 0.5,
      ),
    ),
    variations: 1,
    fits: [Fit('effect', 'save_point_glow'), Fit('ui', 'loading_spinner')],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'buy'},
    'ui_buy',
    'Bought something: coins poured out, a till drawer and its bell.',
    mono(
      (k) => room(
        mix([
          for (var i = 0; i < 4; i++)
            at(
              i * 0.045 + k.r.u() * 0.01,
              db(coin(k.f(k.r.range(4200, 6400)), k.r, t60: 0.2), -3.0 - i),
            ),
          at(0.2, db(thump(k.f(130), t60: 0.09), -2)),
          at(0.2, db(burst(k.r, 0.05, lo: 300, hi: 2500, tau: 0.012), -6)),
          at(0.23, db(glass(k.f(2640), k.r, t60: k.d(0.8), bright: 0.9), -2)),
        ]),
        size: 0.25,
        mix: 0.1,
        tail: 0.3,
      ),
    ),
    variations: 2,
    fits: [Fit('effect', 'coin_burst'), Fit('ui', 'race_popup_money')],
  ),
  Sfx(
    'ui_sell',
    'Sold something: a handful of coins dropped into a palm.',
    mono(
      (k) => mix([
        for (var i = 0; i < 6; i++)
          at(
            0.02 + i * 0.05 * k.r.range(0.7, 1.2),
            db(
              coin(k.f(k.r.range(3800, 7000)), k.r, t60: k.r.range(0.12, 0.3)),
              -1.5 * i,
            ),
          ),
        at(0.02, db(thump(k.f(180), t60: 0.05), -8)),
      ]),
    ),
    variations: 2,
    fits: [Fit('effect', 'coin_burst'), Fit('item', 'coin')],
  ),
  Sfx(
    'ui_coin',
    'One coin picked up: a single bright ring.',
    mono(
      (k) => mix([
        coin(
          k.f(k.by(const [5200.0, 4700.0, 5600.0, 4350.0])),
          k.r,
          t60: k.d(0.4),
        ),
        at(
          k.by(const [0.035, 0.05, 0.028, 0.06]),
          db(
            coin(
              k.f(k.by(const [6900.0, 7300.0, 6500.0, 7800.0])),
              k.r,
              t60: k.d(0.5),
            ),
            -3,
          ),
        ),
      ]),
    ),
    variations: 4,
    level: -2,
    fits: [
      Fit('effect', 'coin_burst'),
      Fit('item', 'coin'),
      Fit('move', 'pickUp'),
    ],
  ),
  Sfx(
    tags: {'set': 'clean', 'event': 'item'},
    'ui_item_get',
    'Got an item: four glass notes skipping upward and a little '
        'sparkle.',
    mono(
      (k) => room(
        mix([
          for (final (i, n) in [_d6, _e6, _g6, _a6 + 2].indexed)
            at(
              i * 0.04,
              glass(
                k.f(note(n)),
                k.r,
                t60: k.d(i == 3 ? 0.55 : 0.2),
                bright: 0.7,
              ),
            ),
          at(0.12, db(sparkle(k.d(0.4), k.r, count: 10), -12)),
          db(pluck(k.f(note(_d5)), t60: 0.2), -10),
        ]),
        size: 0.3,
        mix: 0.14,
        tail: 0.35,
      ),
    ),
    variations: 1,
    fits: [
      Fit('effect', 'item_pickup'),
      Fit('effect', 'treasure_sparkle'),
      Fit('move', 'pickUp'),
      Fit('move', 'receiveItem'),
    ],
  ),
  Sfx(
    'ui_item_rare',
    'Got something important (a key item, a rare drop): a swell, a '
        'full bright chord and a long shimmer.',
    mono(
      (k) => room(
        mix([
          db(reverse(glass(k.f(note(_e6)), k.r, t60: 0.5, sec: 0.3)), -8),
          db(
            whoosh(0.3, k.r, from: 800, to: 9000, peakAt: 0.95, sharp: 3),
            -10,
          ),
          for (final (i, n) in [_e5, _a5, _c6 + 1, _e6, _a6].indexed)
            at(
              0.3 + i * 0.03,
              db(
                glass(k.f(note(n)), k.r, t60: k.d(1.4), bright: 0.7),
                -1.0 * i,
              ),
            ),
          at(0.3, db(fmBell(k.f(note(_a)), t60: k.d(1.1), index: 2), -6)),
          at(0.35, db(sparkle(k.d(1.1), k.r, count: 30), -12)),
        ]),
        size: 0.5,
        mix: 0.2,
        tail: 0.7,
      ),
    ),
    variations: 1,
    level: 1,
    maxSeconds: 3,
    fits: [
      Fit('effect', 'treasure_sparkle'),
      Fit('effect', 'chest_open_sparkle'),
      Fit('move', 'receiveItem'),
    ],
  ),
  Sfx(
    'ui_equip',
    'Putting gear on: cloth pulled over, then a buckle snapping shut.',
    mono(
      (k) => mix([
        db(
          whoosh(
            k.d(k.by(const [0.14, 0.19])),
            k.r,
            from: k.by(const [700.0, 500.0]),
            to: 2600,
            q: 0.8,
            peakAt: 0.4,
          ),
          0,
        ),
        at(
          0.12,
          ring(0.1, [
            Mode(k.f(k.by(const [2300.0, 1900.0])), 0.07, 1),
            Mode(k.f(3750), 0.05, 0.7),
            Mode(k.f(5300), 0.035, 0.5),
          ], k.r),
        ),
        at(0.12, db(tick(k.r, hz: 4500, ms: 1.5), -3)),
        at(0.12, db(thump(k.f(210), t60: 0.04), -8)),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [Fit('ui', 'button')],
  ),
  Sfx(
    'ui_unequip',
    'Taking gear off: the buckle let go, then cloth sliding away.',
    mono(
      (k) => mix([
        ring(0.08, [
          Mode(k.f(2000), 0.05, 1),
          Mode(k.f(3300), 0.035, 0.6),
        ], k.r),
        db(tick(k.r, hz: 3600, ms: 1.5), -4),
        at(
          0.04,
          db(
            whoosh(k.d(0.16), k.r, from: 2400, to: 600, q: 0.8, peakAt: 0.3),
            0,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -3,
    fits: [Fit('ui', 'button')],
  ),
  Sfx(
    'ui_notify',
    'Something new to look at (a quest, a message): two soft bells '
        'with one echo.',
    mono(
      (k) => fx(
        mix([
          fmBell(k.f(note(_e6)), t60: k.d(0.4), ratio: 2, index: 1.2),
          at(
            0.11,
            fmBell(k.f(note(_a6 - 1)), t60: k.d(0.5), ratio: 2, index: 1.0),
          ),
        ]),
        [
          echoSpec(ms: 190, feedback: 0.2, mix: 0.2),
          reverbSpec(size: 0.3, mix: 0.1),
        ],
        tail: 0.5,
      ),
    ),
    variations: 1,
    level: -1,
    fits: [Fit('effect', 'quest_marker_bounce'), Fit('ui', 'burst')],
  ),
  Sfx(
    'ui_quest_done',
    'A quest or goal finished: three notes up to a chord, with '
        'sparkle. Shorter than the level up.',
    mono(
      (k) => room(
        mix([
          for (final (i, n) in [_d5, _g5, _d6].indexed)
            at(
              i * 0.09,
              mix([
                glass(k.f(note(n)), k.r, t60: 0.4),
                db(pluck(k.f(note(n - 12)), t60: 0.25), -7),
              ]),
            ),
          for (final (i, n) in [_g5 + 1 - 1, _d6 - 3, _d6, _g6].indexed)
            at(0.27, db(glass(k.f(note(n)), k.r, t60: k.d(0.9)), -3.0 - i)),
          at(0.3, db(sparkle(k.d(0.5), k.r, count: 14), -13)),
        ]),
        size: 0.4,
        mix: 0.18,
        tail: 0.5,
      ),
    ),
    variations: 1,
    level: 1,
    fits: [Fit('effect', 'quest_marker_bounce'), Fit('ui', 'race_objective')],
  ),
  Sfx(
    'ui_pause',
    'Game paused: a soft low note dipping down, as if the sound were '
        'held under a hand.',
    mono(
      (k) => lp(
        mix([
          decay(
            osc(
              0.2,
              glide(k.f(note(_a5)), k.f(note(_e5)), 0.04),
              wave: Wave.tri,
            ),
            0.06,
          ),
          db(tick(k.r, hz: 2000, ms: 2), -8),
        ]),
        glide(6000, 900, 0.06),
      ),
    ),
    variations: 1,
    level: -3,
    fits: [Fit('ui', 'window')],
  ),
  Sfx(
    'ui_unpause',
    'Game goes on: the same note opening back up.',
    mono(
      (k) => lp(
        mix([
          decay(
            osc(
              0.2,
              glide(k.f(note(_e5)), k.f(note(_a5)), 0.04),
              wave: Wave.tri,
            ),
            0.06,
          ),
          db(tick(k.r, hz: 2600, ms: 2), -8),
        ]),
        glide(900, 6000, 0.05),
      ),
    ),
    variations: 1,
    level: -3,
    fits: [Fit('ui', 'window')],
  ),
  Sfx(
    'ui_encounter',
    'A battle begins: air sucked in fast, a slam, and steel shimmer '
        'ringing off it.',
    mono(
      (k) => room(
        mix([
          whoosh(k.d(0.42), k.r, from: 250, to: 7000, peakAt: 0.93, sharp: 3),
          db(reverse(glass(k.f(note(_a5)), k.r, t60: 0.6, sec: 0.42)), -8),
          at(
            k.d(0.42),
            mix([
              thump(k.f(62), t60: 0.3, drop: 3),
              db(burst(k.r, 0.12, lo: 800, hi: 9000, tau: 0.03), -2),
              db(
                ring(
                  0.9,
                  plateModes(k.f(900), k.f(7000), k.d(0.8), k.r, count: 16),
                ),
                -9,
              ),
            ]),
          ),
        ]),
        size: 0.45,
        mix: 0.16,
        tail: 0.5,
      ),
    ),
    variations: 2,
    level: 4,
    fits: [Fit('move', 'battleEnter')],
  ),
  Sfx(
    'ui_count_beep',
    'A countdown light: one plain beep (3, 2, 1) with the relay click '
        'of the lamp.',
    mono(
      (k) => mix([
        env(lp(osc(0.2, k.f(880), wave: Wave.tri), 4000), [
          0,
          0,
          0.004,
          1,
          0.14,
          0.9,
          0.19,
          0,
        ]),
        db(tick(k.r, hz: 2200, ms: 2), -6),
      ]),
    ),
    variations: 1,
    fits: [Fit('ui', 'race_start_lights')],
  ),
  Sfx(
    'ui_count_go',
    'The countdown ends (GO): the beep an octave up, held longer, '
        'with a ring.',
    mono(
      (k) => room(
        mix([
          env(lp(osc(0.55, k.f(1760), wave: Wave.tri), 6000), [
            0,
            0,
            0.004,
            1,
            0.4,
            0.8,
            0.54,
            0,
          ]),
          db(glass(k.f(1760), k.r, t60: 0.6), -6),
          db(tick(k.r, hz: 3000, ms: 2), -6),
        ]),
        size: 0.3,
        mix: 0.1,
        tail: 0.3,
      ),
    ),
    variations: 1,
    level: 1,
    fits: [Fit('ui', 'race_start_lights')],
  ),
  Sfx(
    'ui_tally',
    'Numbers counting up (experience, money, score): one small tick; '
        'the takes step upward so a run of them climbs.',
    mono((k) {
      final hz = k.f(note(_c6 + k.variation * 2));
      return mix([
        ring(0.05, [Mode(hz, 0.035, 1), Mode(hz * 2.0, 0.02, 0.4)]),
        db(tick(k.r, hz: 5000, ms: 1), -8),
      ]);
    }),
    variations: 6,
    level: -6,
    fits: [Fit('ui', 'bar_fill'), Fit('ui', 'race_popup_rep')],
  ),
  // Chip versions, for games that want menus and pick-ups to sound
  // like an older console. Real chip voices from chip_synth.
  Sfx(
    'ui_move_chip',
    'Cursor move on a Game Boy pulse channel.',
    mono(
      (k) => chip(
        'gb',
        'pulse',
        chipNote(k.f(note(_a5)), 2, from: 0.7, to: 0.3, timbre: 0.25),
      ),
    ),
    variations: 1,
    level: -5,
    tags: {'chip': 'gb'},
    fits: [Fit('ui', 'select_bar')],
  ),
  Sfx(
    'ui_confirm_chip',
    'Confirm on a Game Boy pulse channel: two notes up.',
    mono(
      (k) => chip('gb', 'pulse', [
        ...chipNote(k.f(note(_e6)), 3, from: 0.9, to: 0.7),
        ...chipNote(k.f(note(_a6)), 9, from: 0.9, to: 0.1),
      ]),
    ),
    variations: 1,
    level: -2,
    tags: {'chip': 'gb'},
    fits: [Fit('ui', 'button')],
  ),
  Sfx(
    'ui_cancel_chip',
    'Cancel on a Game Boy pulse channel: two notes down.',
    mono(
      (k) => chip('gb', 'pulse', [
        ...chipNote(k.f(note(_e6)), 3, from: 0.8, to: 0.6, timbre: 0.25),
        ...chipNote(k.f(note(_a5)), 7, from: 0.8, to: 0.1, timbre: 0.25),
      ]),
    ),
    variations: 1,
    level: -3,
    tags: {'chip': 'gb'},
    fits: [Fit('ui', 'button')],
  ),
  Sfx(
    'ui_error_chip',
    'Not allowed, on an NES pulse channel: two low buzzes.',
    mono(
      (k) => chip('nes', 'pulse', [
        ...chipNote(k.f(note(_a - 24)), 4, from: 0.9, to: 0.8, timbre: 0.5),
        (k.f(note(_a - 24)), 0.0, 0.5),
        (k.f(note(_a - 24)), 0.0, 0.5),
        ...chipNote(k.f(note(_a - 24)), 7, from: 0.9, to: 0.5, timbre: 0.5),
      ]),
    ),
    variations: 1,
    level: -2,
    tags: {'chip': 'nes'},
    fits: [Fit('ui', 'button')],
  ),
  Sfx(
    'ui_coin_chip',
    'A coin on a Game Boy pulse channel: three quick notes climbing.',
    mono(
      (k) => chip('gb', 'pulse', [
        ...chipNote(k.f(note(_a5)), 2, from: 0.9, to: 0.9),
        ...chipNote(k.f(note(_d6)), 2, from: 0.9, to: 0.9),
        ...chipNote(k.f(note(_a6)), 14, from: 0.9, to: 0.05),
      ]),
    ),
    variations: 1,
    level: -2,
    tags: {'chip': 'gb'},
    fits: [Fit('effect', 'coin_burst'), Fit('item', 'coin')],
  ),
  Sfx(
    'ui_item_get_chip',
    'Item got, on an NES pulse channel: a fast run up five notes.',
    mono(
      (k) => chip('nes', 'pulse', [
        for (final n in [_d5, _g5, _a5 + 2, _d6, _g6])
          ...chipNote(
            k.f(note(n)),
            n == _g6 ? 14 : 3,
            from: 0.9,
            to: n == _g6 ? 0.05 : 0.7,
            timbre: 0.25,
          ),
      ]),
    ),
    variations: 1,
    level: -2,
    tags: {'chip': 'nes'},
    fits: [Fit('effect', 'item_pickup')],
  ),
  Sfx(
    'ui_level_up_chip',
    'Level up on an NES pulse channel: a run up two octaves and a '
        'held trill.',
    mono(
      (k) => chip('nes', 'pulse', [
        for (final n in [_c5, _e5, _g5, _c6, _e6, _g6])
          ...chipNote(k.f(note(n)), 4, from: 0.9, to: 0.7),
        for (var i = 0; i < 30; i++)
          (k.f(note(i.isEven ? _c7 : _g6)), 0.9 * (1 - i / 30), 0.5),
      ]),
    ),
    variations: 1,
    tags: {'chip': 'nes'},
    fits: [Fit('effect', 'level_up')],
  ),
  Sfx(
    'ui_text_chip',
    'Dialogue text blip on the Game Boy wave channel; the takes are '
        'on different notes.',
    mono(
      (k) => chip(
        'gb',
        'wave',
        chipNote(
          k.f(note(k.by(const [_c5, _d5, _e5, _g5]))),
          3,
          from: 0.8,
          to: 0.3,
        ),
      ),
    ),
    variations: 4,
    level: -6,
    tags: {'chip': 'gb'},
    fits: [Fit('move', 'talk')],
  ),
];
