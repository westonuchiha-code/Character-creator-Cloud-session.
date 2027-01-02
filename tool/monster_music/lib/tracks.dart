/// Every track of the soundtrack, in order.
library;

import 'songs/early.dart';
import 'songs/first.dart';
import 'songs/jingles.dart';
import 'songs/road.dart';
import 'track.dart';

final Map<String, Track Function()> allTracks = {
  'title': title,
  'opening_bedroom': bedroom,
  'town1_day': town1Day,
  'town1_night': town1Night,
  'house': house,
  'lab': lab,
  'choose_partner': choosePartner,
  'rival_theme': rivalTheme,
  'battle_rival': battleRival,
  'road1_day': () => road1(false),
  'road1_night': () => road1(true),
  'spotted_tough': () => spotted('tough'),
  'spotted_sly': () => spotted('sly'),
  'spotted_creepy': () => spotted('creepy'),
  'battle_warden': battleWarden,
  'battle_wild_day': () => battleWild(false),
  'battle_wild_night': () => battleWild(true),
  'win_wild': winWild,
  'win_warden': winWarden,
  'lose': lose,
  'caught': caught,
  'level_up': levelUp,
  'new_move': newMove,
  'changing_form': evolving,
  'changed_form': evolved,
  'item_found': itemFound,
  'healed': healed,
  'key_item': keyItem,
  'journal': journal,
};
