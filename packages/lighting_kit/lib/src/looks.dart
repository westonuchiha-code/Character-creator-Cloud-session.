/// The ready-made looks: times, weathers and moods a game, a video or a
/// creator's preview picks from. All of them ship; none is the default
/// of anything (the creators' own light stays as it was: [clearDay] is
/// that light written down as a look).
library;

import 'anim.dart';
import 'look.dart';

/// The creators' own daylight (room_kit's ambient and sun), as a look.
const clearDay = LightingLook(
  id: 'clearDay',
  label: 'Clear day',
  about: 'The creators\' own daylight: even, a little warm.',
  ambient: 0xFF6A6C74,
  sun: FarLight(turn: 149, height: 60, colour: 0xFFE8E2D6),
  shadow: LookShadow(strength: 0.55, soft: 0.4, stretch: 0.3),
);

const goldenHour = LightingLook(
  id: 'goldenHour',
  label: 'Golden hour',
  about: 'A low orange sun, long shadows, cool shade.',
  sky: LookSky(
    top: 0xFF6C9CD8,
    horizon: 0xFFFFD8A0,
    glow: 0xDDFFC070,
    glowTurn: 250,
  ),
  fog: LookFog(0xFFF4CC98),
  ambient: 0xFF66647A,
  sun: FarLight(turn: 250, height: 14, colour: 0xFFFFB25A),
  more: [
    FarLight(
      name: 'skyFill',
      turn: 70,
      height: 40,
      colour: 0xFF5878B0,
      intensity: 0.28,
    ),
  ],
  rim: LookRim(0xFFFFC880, intensity: 0.35, power: 3, turn: 250, height: 14),
  shadow: LookShadow(strength: 0.5, soft: 0.5, stretch: 1),
);

const overcast = LightingLook(
  id: 'overcast',
  label: 'Overcast',
  about: 'A grey lid of cloud: soft light from everywhere, hardly a shadow.',
  sky: LookSky(top: 0xFF98A2AC, horizon: 0xFFC4C8CC),
  fog: LookFog(0xFFC0C4C8),
  ambient: 0xFF8C9096,
  sun: FarLight(turn: 149, height: 72, colour: 0xFF5A5E62),
  shadow: LookShadow(strength: 0.25, soft: 1, stretch: 0),
  grade: LookGrade(saturation: 0.9),
);

const harshNoon = LightingLook(
  id: 'harshNoon',
  label: 'Harsh noon',
  about: 'The sun straight overhead: hard light, dark shade, short shadows.',
  sky: LookSky(top: 0xFF2C7CE8, horizon: 0xFFBCDCF8),
  fog: LookFog(0xFFC4DCF0),
  ambient: 0xFF3E424C,
  sun: FarLight(turn: 149, height: 78, colour: 0xFFFFFBF0, intensity: 1.12),
  more: [
    FarLight(
      name: 'groundBounce',
      turn: 149,
      height: -60,
      colour: 0xFFC8B090,
      intensity: 0.16,
    ),
  ],
  shadow: LookShadow(strength: 0.8, soft: 0.1, stretch: 0.05),
  grade: LookGrade(contrast: 1.1),
);

const moonlight = LightingLook(
  id: 'moonlight',
  label: 'Moonlight',
  about: 'A clear night: blue light from a high moon, the lamps on.',
  sky: LookSky(
    top: 0xFF0C1430,
    horizon: 0xFF1C2848,
    glow: 0x66A0B8FF,
    glowTurn: 120,
    glowHeight: 30,
  ),
  fog: LookFog(0xFF1A2444),
  ambient: 0xFF1C2440,
  sun: FarLight(
    name: 'moon',
    turn: 120,
    height: 50,
    colour: 0xFF7088C8,
    intensity: 0.8,
  ),
  rim: LookRim(0xFF90A8FF, intensity: 0.3, power: 3, turn: 120, height: 50),
  shadow: LookShadow(strength: 0.45, soft: 0.5, stretch: 0.5),
  time: 'night',
  lampsOn: true,
);

const blueHour = LightingLook(
  id: 'blueHour',
  label: 'Blue hour',
  about: 'Just after sunset: everything deep blue, the first lamps on.',
  sky: LookSky(
    top: 0xFF1C2C68,
    horizon: 0xFF7C74B0,
    glow: 0x88F0A0A0,
    glowTurn: 270,
  ),
  fog: LookFog(0xFF5C5C98),
  ambient: 0xFF2E3A64,
  sun: FarLight(
    name: 'sky',
    turn: 270,
    height: 60,
    colour: 0xFF34447C,
    intensity: 0.9,
  ),
  shadow: LookShadow(strength: 0.2, soft: 1, stretch: 0),
  time: 'dusk',
  lampsOn: true,
);

const dawnMist = LightingLook(
  id: 'dawnMist',
  label: 'Dawn mist',
  about: 'A pink sunrise through thin mist.',
  sky: LookSky(
    top: 0xFF6C78B0,
    horizon: 0xFFF0A890,
    glow: 0xCCFFC898,
    glowTurn: 90,
  ),
  fog: LookFog(0xFFE0B0A8, near: 5, far: 55),
  ambient: 0xFF6C6480,
  sun: FarLight(turn: 90, height: 10, colour: 0xFFFFB098, intensity: 0.7),
  shadow: LookShadow(strength: 0.3, soft: 0.8, stretch: 1),
  time: 'dawn',
  weather: 'mist',
);

const neonNight = LightingLook(
  id: 'neonNight',
  label: 'Neon night',
  about: 'A city night lit by signs: magenta one side, cyan the other.',
  sky: LookSky(
    top: 0xFF0A0820,
    horizon: 0xFF3A1450,
    glow: 0x88FF40B0,
    glowTurn: 200,
  ),
  fog: LookFog(0xFF2A1040, near: 8, far: 70),
  ambient: 0xFF241C3C,
  sun: FarLight(name: 'nightSky', turn: 200, height: 70, colour: 0xFF2C3460),
  more: [
    FarLight(
      name: 'signMagenta',
      turn: 110,
      height: 15,
      colour: 0xFFFF2CA0,
      intensity: 0.55,
      anim: LightAnim.flicker(rate: 13, depth: 0.1),
    ),
    FarLight(
      name: 'signCyan',
      turn: 290,
      height: 15,
      colour: 0xFF20D8FF,
      intensity: 0.5,
    ),
  ],
  rim: LookRim(0xFF40E0FF, intensity: 0.45, power: 2.8),
  shadow: LookShadow(strength: 0.35, soft: 0.8, stretch: 0.1),
  time: 'night',
  lampsOn: true,
);

const rain = LightingLook(
  id: 'rain',
  label: 'Rain',
  about: 'A wet grey day: dull light, a close horizon, wet ground.',
  sky: LookSky(top: 0xFF5C6670, horizon: 0xFF8C949C),
  fog: LookFog(0xFF8A929A, near: 6, far: 60),
  ambient: 0xFF6C747C,
  sun: FarLight(turn: 149, height: 65, colour: 0xFF3C444C),
  shadow: LookShadow(strength: 0.15, soft: 1, stretch: 0),
  grade: LookGrade(saturation: 0.8, tint: 0xFFD0E0F0, tintAmount: 0.3),
  wet: true,
  weather: 'rain',
);

const storm = LightingLook(
  id: 'storm',
  label: 'Storm',
  about: 'Near dark under black cloud, lit white by lightning.',
  sky: LookSky(top: 0xFF20242C, horizon: 0xFF3C444C),
  fog: LookFog(0xFF30383F, near: 5, far: 60),
  ambient: 0xFF343C48,
  sun: FarLight(turn: 149, height: 65, colour: 0xFF202830),
  more: [
    FarLight(
      name: 'lightning',
      turn: 40,
      height: 55,
      colour: 0xFFD8E4FF,
      intensity: 1.6,
      anim: LightAnim.strobe(rate: 0.23, duty: 0.06, flashes: 2, phase: 0.93),
    ),
  ],
  shadow: LookShadow(strength: 0.15, soft: 1, stretch: 0),
  grade: LookGrade(saturation: 0.75),
  lampsOn: true,
  wet: true,
  weather: 'rain',
);

const fog = LightingLook(
  id: 'fog',
  label: 'Fog',
  about: 'Thick pale fog: nothing shows beyond a few steps.',
  sky: LookSky(top: 0xFFB4B8B8, horizon: 0xFFC8CCCA),
  fog: LookFog(0xFFC8CCCA, near: 1.5, far: 28),
  ambient: 0xFF90969A,
  sun: FarLight(turn: 149, height: 60, colour: 0xFF505450),
  shadow: LookShadow(strength: 0.12, soft: 1, stretch: 0),
  grade: LookGrade(saturation: 0.85),
  weather: 'fog',
);

const snowDay = LightingLook(
  id: 'snowDay',
  label: 'Snow day',
  about: 'Bright and cold: a low white sun, light thrown up off the snow.',
  sky: LookSky(top: 0xFFA8C0D8, horizon: 0xFFE8F0F8),
  fog: LookFog(0xFFE4ECF4, near: 10, far: 80),
  ambient: 0xFF98A4B6,
  sun: FarLight(turn: 200, height: 30, colour: 0xFFF0F4FF, intensity: 0.8),
  more: [
    FarLight(
      name: 'snowBounce',
      turn: 200,
      height: -70,
      colour: 0xFFC8D8F0,
      intensity: 0.3,
    ),
  ],
  shadow: LookShadow(strength: 0.35, soft: 0.6, stretch: 0.7),
  weather: 'snow',
);

const desertHeat = LightingLook(
  id: 'desertHeat',
  label: 'Desert heat',
  about: 'Wasteland sun: white-hot light, warm bounce off the sand, far haze.',
  sky: LookSky(top: 0xFF3C8CE0, horizon: 0xFFF8E0A8),
  fog: LookFog(0xFFF0D8A8, near: 30, far: 160),
  ambient: 0xFF78685A,
  sun: FarLight(turn: 200, height: 65, colour: 0xFFFFF0C8, intensity: 1.25),
  more: [
    FarLight(
      name: 'sandBounce',
      turn: 200,
      height: -60,
      colour: 0xFFE8B070,
      intensity: 0.25,
    ),
  ],
  shadow: LookShadow(strength: 0.75, soft: 0.15, stretch: 0.2),
  grade: LookGrade(tint: 0xFFFFE8C0, tintAmount: 0.25, contrast: 1.05),
  weather: 'dust',
);

const sunsetBacklight = LightingLook(
  id: 'sunsetBacklight',
  label: 'Sunset backlight',
  about: 'The sun going down behind everything: orange edges, dusky fronts.',
  sky: LookSky(
    top: 0xFF6C4C98,
    horizon: 0xFFFF9C50,
    glow: 0xFFFFB060,
    glowTurn: 0,
  ),
  fog: LookFog(0xFFE08C58),
  ambient: 0xFF4C3C5C,
  sun: FarLight(turn: 0, height: 8, colour: 0xFFFF8C40),
  more: [
    FarLight(
      name: 'skyFill',
      turn: 180,
      height: 50,
      colour: 0xFF5C5C90,
      intensity: 0.22,
    ),
  ],
  rim: LookRim(0xFFFFA860, intensity: 0.9, power: 2.2, turn: 0, height: 8),
  shadow: LookShadow(strength: 0.5, soft: 0.5, stretch: 1),
  time: 'dusk',
  lampsOn: true,
);

const torchlight = LightingLook(
  id: 'torchlight',
  label: 'Dungeon torchlight',
  about: 'Underground dark, a carried torch\'s warm restless light.',
  sky: LookSky(top: 0xFF06060A, horizon: 0xFF0C0A0C),
  fog: LookFog(0xFF080608, near: 3, far: 22),
  ambient: 0xFF1A1418,
  sun: FarLight(name: 'dark', turn: 149, height: 80, colour: 0xFF0C0C14),
  lights: [
    LightSpec(
      name: 'torch',
      at: (0.9, 0.5, 0.7),
      colour: 0xFFFF9838,
      intensity: 1.7,
      range: 6,
      anim: LightAnim.flicker(rate: 7, depth: 0.35),
    ),
    LightSpec(
      name: 'farTorch',
      at: (-1.4, 0.6, -1.2),
      colour: 0xFFFF7020,
      intensity: 0.9,
      range: 5,
      anim: LightAnim.flicker(rate: 6, depth: 0.4, phase: 0.4),
    ),
  ],
  shadow: LookShadow(strength: 0.5, soft: 0.6, stretch: 0.2),
  time: 'night',
  lampsOn: true,
  lampAnim: LightAnim.flicker(rate: 7, depth: 0.35),
);

const campfire = LightingLook(
  id: 'campfire',
  label: 'Campfire',
  about: 'Night outdoors by a fire: warm from low in front, cool moon behind.',
  sky: LookSky(top: 0xFF080C1C, horizon: 0xFF141828),
  fog: LookFog(0xFF10141F),
  ambient: 0xFF141824,
  sun: FarLight(name: 'moon', turn: 330, height: 45, colour: 0xFF28345C),
  rim: LookRim(0xFF6078C0, intensity: 0.25, power: 3, turn: 330, height: 45),
  lights: [
    LightSpec(
      name: 'fire',
      at: (0.2, -0.7, 1.4),
      colour: 0xFFFF8428,
      intensity: 2,
      range: 5,
      anim: LightAnim.flicker(rate: 8, depth: 0.4),
    ),
  ],
  shadow: LookShadow(strength: 0.4, soft: 0.7, stretch: 0.3),
  time: 'night',
  lampsOn: true,
  lampAnim: LightAnim.flicker(rate: 8, depth: 0.3),
);

const spookyGreen = LightingLook(
  id: 'spookyGreen',
  label: 'Spooky green',
  about: 'A sick green night: light from under, a glowing mist.',
  sky: LookSky(
    top: 0xFF060C0A,
    horizon: 0xFF10301C,
    glow: 0x6640FF80,
    glowTurn: 200,
  ),
  fog: LookFog(0xFF103020, near: 2, far: 30),
  ambient: 0xFF14281C,
  sun: FarLight(name: 'moon', turn: 200, height: 35, colour: 0xFF3C7C50),
  more: [
    FarLight(
      name: 'underGlow',
      turn: 180,
      height: -50,
      colour: 0xFF50FF70,
      intensity: 0.35,
      anim: LightAnim.pulse(rate: 0.3, depth: 0.35),
    ),
  ],
  rim: LookRim(0xFF70FF90, intensity: 0.45, power: 2.6),
  shadow: LookShadow(strength: 0.4, soft: 0.8, stretch: 0.2),
  time: 'night',
  weather: 'mist',
);

const bloodMoon = LightingLook(
  id: 'bloodMoon',
  label: 'Blood moon',
  about: 'A red moon over a black land: the boss is near.',
  sky: LookSky(
    top: 0xFF18060C,
    horizon: 0xFF501010,
    glow: 0xAAFF3020,
    glowTurn: 30,
    glowHeight: 25,
  ),
  fog: LookFog(0xFF3C1014, near: 4, far: 50),
  ambient: 0xFF3C1C20,
  sun: FarLight(name: 'moon', turn: 30, height: 30, colour: 0xFFC83828),
  rim: LookRim(0xFFFF4030, intensity: 0.4, power: 2.6, turn: 30, height: 30),
  shadow: LookShadow(strength: 0.45, soft: 0.5, stretch: 0.6),
  time: 'night',
);

const underwater = LightingLook(
  id: 'underwater',
  label: 'Underwater',
  about: 'Blue-green depths: light wavering down from the surface.',
  sky: LookSky(top: 0xFF0C5C8C, horizon: 0xFF084060),
  fog: LookFog(0xFF0A4868, near: 1, far: 26),
  ambient: 0xFF1C5C7C,
  sun: FarLight(
    name: 'surface',
    turn: 149,
    height: 80,
    colour: 0xFF78D0D8,
    intensity: 0.9,
    anim: LightAnim.pulse(rate: 0.45, depth: 0.2),
  ),
  rim: LookRim(0xFF60E0E0, intensity: 0.25, power: 2.5),
  lights: [
    LightSpec(
      name: 'shimmerA',
      at: (0.7, 2, 0.3),
      colour: 0xFF90F0E8,
      intensity: 0.6,
      range: 5,
      anim: LightAnim.pulse(rate: 0.6, depth: 0.6),
    ),
    LightSpec(
      name: 'shimmerB',
      at: (-0.8, 2, -0.5),
      colour: 0xFF70D8F0,
      intensity: 0.6,
      range: 5,
      anim: LightAnim.pulse(rate: 0.43, depth: 0.6, phase: 0.5),
    ),
  ],
  shadow: LookShadow(strength: 0.2, soft: 1, stretch: 0),
  grade: LookGrade(tint: 0xFF60C8E0, tintAmount: 0.25),
  weather: 'bubbles',
);

const forgeGlow = LightingLook(
  id: 'forgeGlow',
  label: 'Forge glow',
  about: 'Lava or a furnace below: red light from under, black above.',
  sky: LookSky(
    top: 0xFF0C0604,
    horizon: 0xFF401408,
    glow: 0x88FF5010,
    glowTurn: 0,
    glowHeight: 2,
  ),
  fog: LookFog(0xFF30100A, near: 4, far: 40),
  ambient: 0xFF40201A,
  sun: FarLight(name: 'dark', turn: 149, height: 80, colour: 0xFF140C0C),
  more: [
    FarLight(
      name: 'lava',
      turn: 0,
      height: -65,
      colour: 0xFFFF5C1C,
      intensity: 0.85,
      anim: LightAnim.pulse(rate: 0.35, depth: 0.25),
    ),
  ],
  rim: LookRim(0xFFFF7030, intensity: 0.4, power: 2.4),
  shadow: LookShadow(strength: 0.2, soft: 1, stretch: 0),
  time: 'night',
);

const stageSpotlight = LightingLook(
  id: 'stageSpotlight',
  label: 'Stage spotlight',
  about: 'A dark stage, one white spot from above, a blue one from behind.',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF040408, horizon: 0xFF040408),
  fog: LookFog(0xFF040408),
  ambient: 0xFF0C0C14,
  sun: FarLight(name: 'dark', turn: 180, height: 80, colour: 0xFF000000),
  rim: LookRim(0xFF8098FF, intensity: 0.4, power: 2.6, turn: 340, height: 40),
  lights: [
    LightSpec(
      name: 'spot',
      at: (0.5, 3.4, 1.8),
      colour: 0xFFFFF4E0,
      intensity: 3.4,
      range: 14,
      spot: true,
      inner: 16,
      outer: 22,
    ),
    LightSpec(
      name: 'backSpot',
      at: (-1.6, 2.8, -2.2),
      colour: 0xFF6080FF,
      intensity: 1.8,
      range: 12,
      spot: true,
      inner: 22,
      outer: 32,
    ),
  ],
  shadow: LookShadow(strength: 0.75, soft: 0.15, stretch: 0.1),
  time: 'night',
);

const sideLight = LightingLook(
  id: 'sideLight',
  label: 'Dramatic side light',
  about: 'One hard light from the side: half lit, half black.',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF0A0A0E, horizon: 0xFF0A0A0E),
  fog: LookFog(0xFF0A0A0E),
  ambient: 0xFF0E0E14,
  sun: FarLight(
    name: 'key',
    turn: 118,
    height: 12,
    colour: 0xFFFFE8D0,
    intensity: 1.1,
  ),
  shadow: LookShadow(strength: 0.6, soft: 0.3, stretch: 1),
  time: 'night',
);

const flashback = LightingLook(
  id: 'flashback',
  label: 'Flashback',
  about: 'A memory: washed out, sepia, glowing at the edges.',
  sky: LookSky(top: 0xFFE8DCC0, horizon: 0xFFFFF4E0),
  fog: LookFog(0xFFFFF4E0, near: 4, far: 50),
  ambient: 0xFFA09480,
  sun: FarLight(turn: 149, height: 45, colour: 0xFFFFF0D0),
  rim: LookRim(0xFFFFFFFF, intensity: 0.35, power: 2),
  shadow: LookShadow(strength: 0.3, soft: 1, stretch: 0.2),
  grade: LookGrade(
    saturation: 0.25,
    contrast: 0.9,
    brightness: 1.08,
    tint: 0xFFE8C898,
    tintAmount: 0.55,
    vignette: 0.5,
  ),
);

const dream = LightingLook(
  id: 'dream',
  label: 'Dream',
  about: 'Bright and soft all over: a dream, a heaven, a title screen.',
  sky: LookSky(top: 0xFFF0E8FF, horizon: 0xFFFFFFFF),
  fog: LookFog(0xFFFFFFFF, near: 3, far: 40),
  ambient: 0xFFB8B4C8,
  sun: FarLight(turn: 149, height: 50, colour: 0xFFFFF8F0),
  rim: LookRim(0xFFFFFFFF, intensity: 0.6, power: 2),
  shadow: LookShadow(strength: 0.12, soft: 1, stretch: 0),
  grade: LookGrade(
    saturation: 0.85,
    brightness: 1.08,
    tint: 0xFFFFE8F4,
    tintAmount: 0.3,
  ),
);

const cosyLamp = LightingLook(
  id: 'cosyLamp',
  label: 'Cosy lamp',
  about: 'Indoors in the evening: one warm lamp, blue from the window.',
  frame: LookFrame.camera,
  ambient: 0xFF4C3C34,
  sun: FarLight(
    name: 'window',
    turn: 300,
    height: 30,
    colour: 0xFF304878,
    intensity: 0.5,
  ),
  lights: [
    LightSpec(
      name: 'lamp',
      at: (-1.0, 0.5, 0.8),
      colour: 0xFFFFC070,
      intensity: 1.5,
      range: 6,
    ),
  ],
  shadow: LookShadow(strength: 0.4, soft: 0.8, stretch: 0.2),
  time: 'dusk',
  lampsOn: true,
);

const fluorescent = LightingLook(
  id: 'fluorescent',
  label: 'Fluorescent',
  about: 'Shop, office and mall light: flat, cold, a little green.',
  ambient: 0xFF8C9894,
  sun: FarLight(
    name: 'tubes',
    turn: 149,
    height: 88,
    colour: 0xFFD8F0E4,
    intensity: 0.55,
  ),
  shadow: LookShadow(strength: 0.3, soft: 0.9, stretch: 0),
  grade: LookGrade(tint: 0xFFE8FFF0, tintAmount: 0.3),
  lampsOn: true,
);

const brokenTube = LightingLook(
  id: 'brokenTube',
  label: 'Broken tube',
  about: 'A dark corridor under one failing tube.',
  sky: LookSky(top: 0xFF06080A, horizon: 0xFF06080A),
  fog: LookFog(0xFF06080A),
  ambient: 0xFF1C2424,
  sun: FarLight(name: 'dark', turn: 149, height: 80, colour: 0xFF0C1010),
  lights: [
    LightSpec(
      name: 'tube',
      at: (0.1, 2.3, 0.3),
      colour: 0xFFD0F0E0,
      intensity: 2,
      range: 7,
      anim: LightAnim.steps(rate: 11, depth: 0.9),
    ),
  ],
  shadow: LookShadow(strength: 0.5, soft: 0.5, stretch: 0),
  time: 'night',
  lampsOn: true,
  lampAnim: LightAnim.steps(rate: 11, depth: 0.9),
);

const tvRoom = LightingLook(
  id: 'tvRoom',
  label: 'TV in the dark',
  about: 'A dark room lit only by a television\'s jumping light.',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF05060A, horizon: 0xFF05060A),
  fog: LookFog(0xFF05060A),
  ambient: 0xFF10121C,
  sun: FarLight(name: 'dark', turn: 180, height: 80, colour: 0xFF06080C),
  lights: [
    LightSpec(
      name: 'tv',
      at: (0.3, -0.1, 1.5),
      colour: 0xFF9CB8FF,
      intensity: 1.6,
      range: 5,
      anim: LightAnim.steps(
        rate: 3.5,
        depth: 0.55,
        colours: [0xFF9CB8FF, 0xFFC8D0FF, 0xFFFFD8B0, 0xFF80A0E0, 0xFFE0E8FF],
      ),
    ),
  ],
  shadow: LookShadow(strength: 0.3, soft: 0.8, stretch: 0.3),
  time: 'night',
);

const arcadeGlow = LightingLook(
  id: 'arcadeGlow',
  label: 'Arcade glow',
  about: 'A dim arcade: screens and signs in every colour.',
  frame: LookFrame.camera,
  ambient: 0xFF1C1430,
  sun: FarLight(name: 'ceiling', turn: 180, height: 80, colour: 0xFF241C38),
  rim: LookRim(0xFFFF50C0, intensity: 0.3, power: 2.6),
  lights: [
    LightSpec(
      name: 'screen',
      at: (0.2, 0, 1.4),
      colour: 0xFF50E0FF,
      intensity: 1.3,
      range: 5,
      anim: LightAnim.steps(
        rate: 2.5,
        depth: 0.3,
        colours: [0xFF50E0FF, 0xFFFFE050, 0xFFFF60B0, 0xFF70FF90],
      ),
    ),
    LightSpec(
      name: 'signSide',
      at: (-1.6, 0.8, -0.2),
      colour: 0xFFFF40B0,
      intensity: 1.1,
      range: 6,
      anim: LightAnim.pulse(rate: 0.5, depth: 0.3),
    ),
    LightSpec(
      name: 'cabinetSide',
      at: (1.6, 0.4, -0.6),
      colour: 0xFF8050FF,
      intensity: 0.9,
      range: 6,
    ),
  ],
  shadow: LookShadow(strength: 0.35, soft: 0.8, stretch: 0.1),
  time: 'night',
  lampsOn: true,
);

const policeLights = LightingLook(
  id: 'policeLights',
  label: 'Police lights',
  about: 'Night, red and blue flashing in turn from two sides.',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF0A0E1C, horizon: 0xFF161C30),
  fog: LookFog(0xFF121828),
  ambient: 0xFF181C2C,
  sun: FarLight(name: 'moon', turn: 300, height: 50, colour: 0xFF34406C),
  lights: [
    LightSpec(
      name: 'red',
      at: (-1.7, 0.4, 1.3),
      colour: 0xFFFF2020,
      intensity: 2.2,
      range: 7,
      anim: LightAnim.strobe(rate: 1.6, flashes: 2),
    ),
    LightSpec(
      name: 'blue',
      at: (1.7, 0.4, 1.3),
      colour: 0xFF2850FF,
      intensity: 2.2,
      range: 7,
      anim: LightAnim.strobe(rate: 1.6, flashes: 2, phase: 0.5),
    ),
  ],
  shadow: LookShadow(strength: 0.35, soft: 0.7, stretch: 0.2),
  time: 'night',
  lampsOn: true,
);

const _clubColours = [0xFFFF30C0, 0xFF30E0FF, 0xFFFFE030, 0xFF9040FF];

const clubLights = LightingLook(
  id: 'clubLights',
  label: 'Club lights',
  about: 'A dance floor: coloured spots changing overhead, a strobe.',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF08060E, horizon: 0xFF08060E),
  fog: LookFog(0xFF140C24, near: 2, far: 30),
  ambient: 0xFF100C1C,
  sun: FarLight(name: 'dark', turn: 180, height: 80, colour: 0xFF0C0814),
  rim: LookRim(0xFFFF40C0, intensity: 0.3, power: 2.6),
  lights: [
    LightSpec(
      name: 'spot1',
      at: (-1.4, 3.0, 1.2),
      colour: 0xFFFF30C0,
      intensity: 2.6,
      range: 12,
      spot: true,
      inner: 16,
      outer: 26,
      anim: LightAnim.cycle(_clubColours, rate: 0.8, phase: 0),
    ),
    LightSpec(
      name: 'spot2',
      at: (1.4, 3.0, 1.0),
      colour: 0xFFFF30C0,
      intensity: 2.6,
      range: 12,
      spot: true,
      inner: 16,
      outer: 26,
      anim: LightAnim.cycle(_clubColours, rate: 0.8, phase: 1 / 3),
    ),
    LightSpec(
      name: 'spot3',
      at: (0.0, 3.0, -1.8),
      colour: 0xFFFF30C0,
      intensity: 2.6,
      range: 12,
      spot: true,
      inner: 16,
      outer: 26,
      anim: LightAnim.cycle(_clubColours, rate: 0.8, phase: 2 / 3),
    ),
    LightSpec(
      name: 'strobe',
      at: (0, 2.6, 0.6),
      colour: 0xFFFFFFFF,
      intensity: 0.9,
      range: 8,
      anim: LightAnim.strobe(rate: 6, duty: 0.2),
    ),
  ],
  shadow: LookShadow(strength: 0.4, soft: 0.6, stretch: 0),
  time: 'night',
);

const redAlert = LightingLook(
  id: 'redAlert',
  label: 'Red alert',
  about: 'Alarm: everything pulsing red, a beacon sweeping round.',
  sky: LookSky(top: 0xFF100404, horizon: 0xFF100404),
  fog: LookFog(0xFF180606),
  ambient: 0xFF2C0C0C,
  sun: FarLight(
    name: 'alarm',
    turn: 149,
    height: 75,
    colour: 0xFFFF2018,
    intensity: 0.7,
    anim: LightAnim.pulse(rate: 1, depth: 0.8),
  ),
  lights: [
    LightSpec(
      name: 'beacon',
      at: (0, 2.2, 0),
      aim: (1, 0.4, 0),
      colour: 0xFFFF6020,
      intensity: 2.4,
      range: 9,
      spot: true,
      inner: 22,
      outer: 36,
      spin: 0.8,
    ),
  ],
  shadow: LookShadow(strength: 0.3, soft: 0.8, stretch: 0),
  time: 'night',
);

const sciFiBlue = LightingLook(
  id: 'sciFiBlue',
  label: 'Ship interior',
  about:
      'A spaceship or a lab: cold blue from above, floor strips, one '
      'warm console.',
  frame: LookFrame.camera,
  sky: LookSky(top: 0xFF060C18, horizon: 0xFF0C1828),
  fog: LookFog(0xFF0C1828),
  ambient: 0xFF18283C,
  sun: FarLight(
    name: 'ceiling',
    turn: 180,
    height: 80,
    colour: 0xFF5C90C8,
    intensity: 0.6,
  ),
  more: [
    FarLight(
      name: 'floorStrips',
      turn: 180,
      height: -70,
      colour: 0xFF30D0E0,
      intensity: 0.3,
    ),
  ],
  rim: LookRim(0xFF40C8FF, intensity: 0.5, power: 2.6),
  lights: [
    LightSpec(
      name: 'console',
      at: (1.3, 0, 0.9),
      colour: 0xFFFF9030,
      intensity: 0.8,
      range: 5,
      anim: LightAnim.pulse(rate: 0.4, depth: 0.3),
    ),
  ],
  shadow: LookShadow(strength: 0.35, soft: 0.8, stretch: 0),
  time: 'night',
  lampsOn: true,
);

/// Every ready-made look, in the order the creators list them.
const lightingLooks = <LightingLook>[
  clearDay,
  goldenHour,
  harshNoon,
  overcast,
  rain,
  storm,
  fog,
  snowDay,
  desertHeat,
  dawnMist,
  sunsetBacklight,
  blueHour,
  moonlight,
  neonNight,
  bloodMoon,
  spookyGreen,
  campfire,
  torchlight,
  forgeGlow,
  underwater,
  cosyLamp,
  fluorescent,
  brokenTube,
  tvRoom,
  arcadeGlow,
  sciFiBlue,
  redAlert,
  policeLights,
  clubLights,
  stageSpotlight,
  sideLight,
  flashback,
  dream,
];
