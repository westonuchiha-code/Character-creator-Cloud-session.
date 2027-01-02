/// Every track of the soundtrack, in order.
library;

import 'songs/first.dart';
import 'track.dart';

final Map<String, Track Function()> allTracks = {
  'town1_day': town1Day,
  'battle_warden': battleWarden,
};
