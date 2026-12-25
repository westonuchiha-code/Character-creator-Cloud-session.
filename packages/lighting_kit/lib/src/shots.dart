/// Shot set-ups: lights set out round the camera for a picture, a cut
/// scene or a title card, wherever the subject stands. They bring no sky
/// and no fog of their own (but the dark ones, which black the place out, and
/// the silhouette, which is a sky), so they
/// go over a place as it is, or over a plain backdrop.
library;

import 'look.dart';

const portrait = LightingLook(
  id: 'portrait',
  label: 'Portrait close-up',
  about: 'A soft warm key by the camera, a cool fill, a light in the hair.',
  group: 'shot',
  frame: LookFrame.camera,
  ambient: 0xFF3C3C44,
  sun: FarLight(
    name: 'key',
    turn: 145,
    height: 30,
    colour: 0xFFFFF0E0,
    intensity: 0.95,
  ),
  more: [
    FarLight(
      name: 'fill',
      turn: 225,
      height: 10,
      colour: 0xFF8898B8,
      intensity: 0.35,
    ),
    FarLight(
      name: 'hair',
      turn: 340,
      height: 50,
      colour: 0xFFFFE8C8,
      intensity: 0.5,
    ),
  ],
  rim: LookRim(0xFFFFF0D8, intensity: 0.25, power: 3, turn: 340, height: 50),
  lights: [
    LightSpec(
      name: 'catch',
      at: (0.1, 0.5, 2.4),
      colour: 0xFFFFFFFF,
      intensity: 0.3,
      range: 4,
    ),
  ],
  shadow: LookShadow(strength: 0.25, soft: 1, stretch: 0.1),
);

const threePoint = LightingLook(
  id: 'threePoint',
  label: 'Three-point rig',
  about: 'Key, fill and back light: the studio standard.',
  group: 'shot',
  frame: LookFrame.camera,
  ambient: 0xFF2C2C34,
  sun: FarLight(
    name: 'key',
    turn: 135,
    height: 35,
    colour: 0xFFFFF4E8,
    intensity: 0.9,
  ),
  more: [
    FarLight(
      name: 'fill',
      turn: 235,
      height: 15,
      colour: 0xFF90A0C0,
      intensity: 0.4,
    ),
    FarLight(
      name: 'back',
      turn: 20,
      height: 30,
      colour: 0xFFFFFFFF,
      intensity: 0.6,
    ),
  ],
  rim: LookRim(0xFFFFFFFF, intensity: 0.5, power: 2.8, turn: 20, height: 30),
  shadow: LookShadow(strength: 0.45, soft: 0.6, stretch: 0.3),
);

const silhouette = LightingLook(
  id: 'silhouette',
  label: 'Silhouette against the sky',
  about: 'A black shape before a burning sky, a thread of light on its edge.',
  group: 'shot',
  frame: LookFrame.camera,
  sky: LookSky(
    top: 0xFF3C2C70,
    horizon: 0xFFFF9848,
    glow: 0xFFFFC060,
    glowTurn: 0,
    fadeHeight: 30,
  ),
  fog: LookFog(0xFFFF9848),
  ambient: 0xFF060408,
  sun: FarLight(
    name: 'lowSun',
    turn: 0,
    height: 8,
    colour: 0xFFFF9848,
    intensity: 0.8,
  ),
  rim: LookRim(0xFFFF9848, intensity: 0.4, power: 4, turn: 0, height: 8),
  shadow: LookShadow.none,
  time: 'dusk',
);

const heroRim = LightingLook(
  id: 'heroRim',
  label: 'Hero rim',
  about: 'Dark front, two coloured lights from behind: a poster shot.',
  group: 'shot',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF08080C, horizon: 0xFF0C0C12),
  fog: LookFog(0xFF0A0A0E),
  ambient: 0xFF14141C,
  sun: FarLight(
    name: 'key',
    turn: 180,
    height: 55,
    colour: 0xFF5C6478,
    intensity: 0.55,
  ),
  more: [
    FarLight(
      name: 'backCool',
      turn: 40,
      height: 12,
      colour: 0xFF30D0FF,
      intensity: 0.9,
    ),
    FarLight(
      name: 'backWarm',
      turn: 320,
      height: 12,
      colour: 0xFFFF8030,
      intensity: 0.9,
    ),
  ],
  rim: LookRim(0xFFFFFFFF, intensity: 0.7, power: 2),
  shadow: LookShadow(strength: 0.4, soft: 0.6, stretch: 0.3),
);

const topLight = LightingLook(
  id: 'topLight',
  label: 'Top light',
  about: 'One lamp straight overhead in the dark: an interrogation.',
  group: 'shot',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF08080C, horizon: 0xFF0C0C12),
  fog: LookFog(0xFF0A0A0E),
  ambient: 0xFF08080C,
  sun: FarLight(name: 'dark', turn: 180, height: 80, colour: 0xFF000000),
  lights: [
    LightSpec(
      name: 'lamp',
      at: (0, 2.7, 0.25),
      colour: 0xFFFFE8C0,
      intensity: 3.2,
      range: 10,
      spot: true,
      inner: 20,
      outer: 32,
    ),
  ],
  shadow: LookShadow(strength: 0.7, soft: 0.2, stretch: 0),
);

const underLight = LightingLook(
  id: 'underLight',
  label: 'Under light',
  about: 'Lit from below, as by a torch held under the chin: a scare.',
  group: 'shot',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF08080C, horizon: 0xFF0C0C12),
  fog: LookFog(0xFF0A0A0E),
  ambient: 0xFF0A0A10,
  sun: FarLight(name: 'dark', turn: 180, height: 80, colour: 0xFF000000),
  lights: [
    LightSpec(
      name: 'torch',
      at: (0, -0.95, 0.95),
      colour: 0xFFFFD890,
      intensity: 2,
      range: 5,
    ),
  ],
  shadow: LookShadow(strength: 0.2, soft: 1, stretch: 0),
);

const butterfly = LightingLook(
  id: 'butterfly',
  label: 'Beauty light',
  about: 'The key high over the camera, a glow from below: flattering.',
  group: 'shot',
  frame: LookFrame.camera,
  ambient: 0xFF44424C,
  sun: FarLight(name: 'key', turn: 180, height: 55, colour: 0xFFFFF6EC),
  more: [
    FarLight(
      name: 'bounce',
      turn: 180,
      height: -30,
      colour: 0xFFFFE8D8,
      intensity: 0.3,
    ),
  ],
  rim: LookRim(0xFFFFFFFF, intensity: 0.2, power: 3),
  shadow: LookShadow(strength: 0.3, soft: 0.9, stretch: 0),
);

const splitColour = LightingLook(
  id: 'splitColour',
  label: 'Two-colour split',
  about: 'Warm from one side, cold from the other: a face-off, a choice.',
  group: 'shot',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF08080C, horizon: 0xFF0C0C12),
  fog: LookFog(0xFF0A0A0E),
  ambient: 0xFF101018,
  sun: FarLight(name: 'warm', turn: 95, height: 10, colour: 0xFFFF9040),
  more: [
    FarLight(
      name: 'cold',
      turn: 265,
      height: 10,
      colour: 0xFF3078FF,
      intensity: 0.9,
    ),
  ],
  shadow: LookShadow(strength: 0.45, soft: 0.5, stretch: 0.4),
);

const showroom = LightingLook(
  id: 'showroom',
  label: 'Showroom',
  about: 'Even light all round with soft edges: a car, an item, a turntable.',
  group: 'shot',
  frame: LookFrame.camera,
  ambient: 0xFF74767C,
  sun: FarLight(
    name: 'top',
    turn: 160,
    height: 72,
    colour: 0xFFFFFFFF,
    intensity: 0.7,
  ),
  more: [
    FarLight(
      name: 'left',
      turn: 250,
      height: 20,
      colour: 0xFFE8F0FF,
      intensity: 0.3,
    ),
    FarLight(
      name: 'right',
      turn: 110,
      height: 20,
      colour: 0xFFFFF4E8,
      intensity: 0.3,
    ),
  ],
  rim: LookRim(0xFFFFFFFF, intensity: 0.3, power: 3),
  shadow: LookShadow(strength: 0.5, soft: 0.9, stretch: 0),
);

/// Every shot set-up.
const lightingShots = <LightingLook>[
  portrait,
  threePoint,
  butterfly,
  heroRim,
  splitColour,
  silhouette,
  topLight,
  underLight,
  showroom,
];
