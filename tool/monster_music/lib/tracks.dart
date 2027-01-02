/// Every track of the soundtrack, in order.
library;

import 'songs/early.dart';
import 'songs/extras.dart';
import 'songs/first.dart';
import 'songs/jingles.dart';
import 'songs/later.dart';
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
  'battle_wild_day': () => battleWild('day'),
  'battle_wild_night': () => battleWild('night'),
  'win_wild': winWild,
  'win_warden': () => winWarden(),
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
  'town2_day': () => town2(false),
  'town2_night': () => town2(true),
  'heal_place': healPlace,
  'shop': shop,
  'wood': wood,
  'cave': cave,
  'gym': gym,
  'battle_leader': battleLeader,
  'badge': badge,
  'ending': ending,
  'win_leader': () => winWarden(true),
  'battle_rare': () => battleWild('rare'),
  'professor': professor,
  'naming': naming,
  'rival_appears': rivalAppears,
  'tension': tension,
  'memory': memory,
  'journal_pages': journalPages,
  'errand': errand,
  'spotted_fancy': () => spottedMore('fancy'),
  'spotted_young': () => spottedMore('young'),
  'rest_at_home': restAtHome,
  'phone': phone,
  'road2_day': () => road2(false),
  'road2_night': () => road2(true),
  'town3_day': () => town3(false),
  'town3_night': () => town3(true),
};
