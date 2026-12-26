/// Light fixtures: lights that flicker, pulse, flash or sweep, set down
/// anywhere in a game or a video (a fire in a camp, a television in a
/// room, a police car's bar on its roof, spots over a dance floor).
/// Metres from the fixture's own spot, facing +z. Only light: the thing
/// that gives it (the logs, the set, the bar) is the place's or the
/// car's own model.
library;

import 'anim.dart';
import 'look.dart';

const _club = [0xFFFF30C0, 0xFF30E0FF, 0xFFFFE030, 0xFF9040FF];

const lightFixtures = <LightFixture>[
  LightFixture(
    id: 'candle',
    label: 'Candle',
    about: 'A small steady flame with a slow waver.',
    lights: [
      LightSpec(
        name: 'flame',
        at: (0, 0.12, 0),
        colour: 0xFFFFB050,
        intensity: 0.9,
        range: 2.2,
        anim: LightAnim.flicker(rate: 3, depth: 0.18),
      ),
    ],
  ),
  LightFixture(
    id: 'torch',
    label: 'Torch',
    about: 'A wall or hand torch: warm, restless.',
    lights: [
      LightSpec(
        name: 'flame',
        at: (0, 0.25, 0),
        colour: 0xFFFF9838,
        intensity: 1.6,
        range: 5,
        anim: LightAnim.flicker(rate: 7, depth: 0.35),
      ),
    ],
  ),
  LightFixture(
    id: 'campfire',
    label: 'Camp fire',
    about: 'A fire on the ground: a wide warm pool, embers under it.',
    lights: [
      LightSpec(
        name: 'fire',
        at: (0, 0.5, 0),
        colour: 0xFFFF8428,
        intensity: 2.2,
        range: 7,
        anim: LightAnim.flicker(rate: 8, depth: 0.4),
      ),
      LightSpec(
        name: 'embers',
        at: (0, 0.1, 0),
        colour: 0xFFFF4010,
        intensity: 0.9,
        range: 2.5,
        anim: LightAnim.pulse(rate: 0.5, depth: 0.3),
      ),
    ],
  ),
  LightFixture(
    id: 'fireplace',
    label: 'Fireplace',
    about: 'A fire in a hearth, thrown forward into the room.',
    lights: [
      LightSpec(
        name: 'fire',
        at: (0, 0.35, 0.1),
        aim: (0, 0.3, 2),
        colour: 0xFFFF8C30,
        intensity: 2.4,
        range: 7,
        spot: true,
        inner: 40,
        outer: 70,
        anim: LightAnim.flicker(rate: 6, depth: 0.35),
      ),
    ],
  ),
  LightFixture(
    id: 'tv',
    label: 'Television',
    about: 'A screen\'s light jumping from shot to shot, thrown forward.',
    lights: [
      LightSpec(
        name: 'screen',
        at: (0, 0, 0.1),
        aim: (0, -0.1, 2),
        colour: 0xFF9CB8FF,
        intensity: 1.8,
        range: 5,
        spot: true,
        inner: 45,
        outer: 75,
        anim: LightAnim.steps(
          rate: 3.5,
          depth: 0.55,
          colours: [0xFF9CB8FF, 0xFFC8D0FF, 0xFFFFD8B0, 0xFF80A0E0, 0xFFE0E8FF],
        ),
      ),
    ],
  ),
  LightFixture(
    id: 'arcadeScreen',
    label: 'Arcade screen',
    about: 'A game cabinet\'s screen: bright colours changing.',
    lights: [
      LightSpec(
        name: 'screen',
        at: (0, 0, 0.1),
        aim: (0, -0.1, 2),
        colour: 0xFF50E0FF,
        intensity: 1.4,
        range: 4,
        spot: true,
        inner: 40,
        outer: 70,
        anim: LightAnim.steps(
          rate: 2.5,
          depth: 0.3,
          colours: [0xFF50E0FF, 0xFFFFE050, 0xFFFF60B0, 0xFF70FF90],
        ),
      ),
    ],
  ),
  LightFixture(
    id: 'policeBar',
    label: 'Police light bar',
    about: 'Red and blue double flashes in turn (on a roof: 1.2 m wide).',
    lights: [
      LightSpec(
        name: 'red',
        at: (-0.45, 0.1, 0),
        colour: 0xFFFF2020,
        intensity: 2.4,
        range: 9,
        anim: LightAnim.strobe(rate: 1.6, flashes: 2),
      ),
      LightSpec(
        name: 'blue',
        at: (0.45, 0.1, 0),
        colour: 0xFF2850FF,
        intensity: 2.4,
        range: 9,
        anim: LightAnim.strobe(rate: 1.6, flashes: 2, phase: 0.5),
      ),
    ],
  ),
  LightFixture(
    id: 'beacon',
    label: 'Amber beacon',
    about:
        'A turning warning lamp: a beam sweeping round (tow truck, '
        'road works).',
    lights: [
      LightSpec(
        name: 'beam',
        at: (0, 0.1, 0),
        aim: (1, 0.05, 0),
        colour: 0xFFFFA020,
        intensity: 2.6,
        range: 9,
        spot: true,
        inner: 20,
        outer: 34,
        spin: 1.2,
      ),
      LightSpec(
        name: 'glow',
        at: (0, 0.1, 0),
        colour: 0xFFFFA020,
        intensity: 0.4,
        range: 3,
      ),
    ],
  ),
  LightFixture(
    id: 'alarm',
    label: 'Alarm lamp',
    about: 'A red lamp pulsing once a second.',
    lights: [
      LightSpec(
        name: 'lamp',
        at: (0, 0, 0),
        colour: 0xFFFF2018,
        intensity: 2,
        range: 7,
        anim: LightAnim.pulse(rate: 1, depth: 0.9),
      ),
    ],
  ),
  LightFixture(
    id: 'strobe',
    label: 'Strobe',
    about: 'Six white flashes a second.',
    lights: [
      LightSpec(
        name: 'flash',
        at: (0, 0, 0),
        colour: 0xFFFFFFFF,
        intensity: 2.5,
        range: 9,
        anim: LightAnim.strobe(rate: 6, duty: 0.2),
      ),
    ],
  ),
  LightFixture(
    id: 'clubSpots',
    label: 'Club spots',
    about:
        'Three spots aimed down at a floor, changing colour in turn '
        '(hang them about 3 m up).',
    lights: [
      LightSpec(
        name: 'spot1',
        at: (-1.4, 0, 0.8),
        aim: (-0.5, -3, 0.3),
        colour: 0xFFFF30C0,
        intensity: 2.6,
        range: 9,
        spot: true,
        inner: 16,
        outer: 26,
        anim: LightAnim.cycle(_club, rate: 0.8),
      ),
      LightSpec(
        name: 'spot2',
        at: (1.4, 0, 0.8),
        aim: (0.5, -3, 0.3),
        colour: 0xFF30E0FF,
        intensity: 2.6,
        range: 9,
        spot: true,
        inner: 16,
        outer: 26,
        anim: LightAnim.cycle(_club, rate: 0.8, phase: 1 / 3),
      ),
      LightSpec(
        name: 'spot3',
        at: (0, 0, -1.4),
        aim: (0, -3, -0.4),
        colour: 0xFFFFE030,
        intensity: 2.6,
        range: 9,
        spot: true,
        inner: 16,
        outer: 26,
        anim: LightAnim.cycle(_club, rate: 0.8, phase: 2 / 3),
      ),
    ],
  ),
  LightFixture(
    id: 'mirrorBall',
    label: 'Mirror ball',
    about: 'Two thin beams turning opposite ways, changing colour.',
    lights: [
      LightSpec(
        name: 'beamA',
        at: (0, 0, 0),
        aim: (1, -0.8, 0),
        colour: 0xFFFFFFFF,
        intensity: 2.2,
        range: 9,
        spot: true,
        inner: 8,
        outer: 14,
        spin: 0.25,
        anim: LightAnim.cycle(_club, rate: 0.5),
      ),
      LightSpec(
        name: 'beamB',
        at: (0, 0, 0),
        aim: (-1, -1.2, 0.4),
        colour: 0xFFFFFFFF,
        intensity: 2.2,
        range: 9,
        spot: true,
        inner: 8,
        outer: 14,
        spin: -0.4,
        anim: LightAnim.cycle(_club, rate: 0.5, phase: 0.5),
      ),
    ],
  ),
  LightFixture(
    id: 'neonSign',
    label: 'Neon sign',
    about:
        'A sign\'s coloured glow with a faint buzz (recolour it to the '
        'sign).',
    lights: [
      LightSpec(
        name: 'glow',
        at: (0, 0, 0.15),
        colour: 0xFFFF2CA0,
        intensity: 1.3,
        range: 5,
        anim: LightAnim.flicker(rate: 13, depth: 0.1),
      ),
    ],
  ),
  LightFixture(
    id: 'brokenTube',
    label: 'Broken tube',
    about: 'A failing strip light: stutters, drops out, comes back.',
    lights: [
      LightSpec(
        name: 'tube',
        at: (0, 0, 0),
        colour: 0xFFD0F0E0,
        intensity: 2,
        range: 7,
        anim: LightAnim.steps(rate: 11, depth: 0.9),
      ),
    ],
  ),
  LightFixture(
    id: 'streetLamp',
    label: 'Lamp cone',
    about:
        'A steady cone straight down from a lamp head (stand it at the '
        'head\'s height).',
    lights: [
      LightSpec(
        name: 'cone',
        at: (0, 0, 0),
        aim: (0, -1, 0),
        colour: 0xFFFFD8A0,
        intensity: 2.6,
        range: 10,
        spot: true,
        inner: 30,
        outer: 48,
      ),
    ],
  ),
  LightFixture(
    id: 'searchlight',
    label: 'Searchlight',
    about: 'A narrow white beam sweeping slowly round.',
    lights: [
      LightSpec(
        name: 'beam',
        at: (0, 0, 0),
        aim: (1, -0.35, 0),
        colour: 0xFFF0F8FF,
        intensity: 3.5,
        range: 30,
        spot: true,
        inner: 6,
        outer: 10,
        spin: 0.12,
      ),
    ],
  ),
  LightFixture(
    id: 'lightning',
    label: 'Lightning',
    about:
        'A double white flash every four seconds or so (stand it high '
        'and far off).',
    lights: [
      LightSpec(
        name: 'flash',
        at: (0, 0, 0),
        colour: 0xFFD8E4FF,
        intensity: 4,
        range: 80,
        anim: LightAnim.strobe(rate: 0.23, duty: 0.06, flashes: 2),
      ),
    ],
  ),
  LightFixture(
    id: 'magicOrb',
    label: 'Magic orb',
    about: 'A slow glow drifting through colours: a crystal, a save point.',
    lights: [
      LightSpec(
        name: 'orb',
        at: (0, 0, 0),
        colour: 0xFF60C0FF,
        intensity: 1.6,
        range: 5,
        anim: LightAnim.cycle([0xFF60C0FF, 0xFFB070FF, 0xFF60FFC0], rate: 0.25),
      ),
    ],
  ),
];
