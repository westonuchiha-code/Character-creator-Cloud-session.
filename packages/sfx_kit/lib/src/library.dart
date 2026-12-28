// Every sound in the library, in the order the groups were made.
import 'sound.dart';
import 'sounds/battle.dart';
import 'sounds/board.dart';
import 'sounds/car.dart';
import 'sounds/creature.dart';
import 'sounds/designs.dart';
import 'sounds/kits.dart';
import 'sounds/magic.dart';
import 'sounds/areas.dart';
import 'sounds/place.dart';
import 'sounds/steps.dart';
import 'sounds/scrap.dart';
import 'sounds/things.dart';
import 'sounds/ui.dart';
import 'sounds/ui_sets.dart';
import 'sounds/voice.dart';
import 'sounds/world.dart';

final List<Sfx> allSfx = [
  ...uiSounds,
  ...uiSetSounds,
  ...battleSounds,
  ...magicSounds,
  ...stepSounds,
  ...bodySounds,
  ...worldSounds,
  ...creatureSounds,
  ...placeSounds,
  ...areaSounds,
  ...boardSounds,
  ...carSounds,
  ...kitSounds,
  ...designSounds,
  ...voiceSounds,
  ...thingSounds,
  ...scrapSounds,
];

Sfx? sfxByName(String name) {
  for (final s in allSfx) {
    if (s.name == name) return s;
  }
  return null;
}

/// What each group is, for the manifest and the manual.
const groupAbout = <String, String>{
  'ui': 'Menus and dialogue',
  'battle': 'Battle: swings, hits, guards, guns, explosions',
  'magic': 'Magic by element, healing, buffs and status',
  'step': 'Footsteps by floor',
  'body': 'Body sounds: jumps, landings, rolls, cloth',
  'world': 'Doors, chests, switches and machines',
  'creature': 'Monsters and animals',
  'place': 'Weather and place loops',
  'board': 'Skateboards and snowboards',
  'car': 'Cars',
  'thing': 'Things: phones, taps, tools, food, paint and extra car parts',
  'scrap': 'Monsters made of junkyard parts: creaks, steps, engine growls, parts coming off, falling apart',
  'voice': 'People: laughs, sighs, gasps and shouts without words',
  'kit': 'Game kits: a fight, magic, a door, a chest and a monster on one old machine',
};
