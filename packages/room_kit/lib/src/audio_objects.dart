/// 1990s and 2000s audio gear for rooms: [audioObjects] (portable CD
/// players, a clear Y2K player, boomboxes, separates hi-fi units and a
/// ready-made stack, a mini system, a remote, a cassette adapter, CD
/// storage), with their colour slots and colourways ([audioSlots],
/// [audioColourways]: colourways.dart reads them).
///
/// Shapes: audio_portable.dart and audio_hifi.dart; pictures:
/// audio_art.dart. Every grey picture is tinted by its part's colour, so
/// a colourway keeps the wear and turns the colour; displays, discs and
/// case spines keep their own.
library;

import 'audio_hifi.dart';
import 'audio_portable.dart';
import 'catalogue.dart';
import 'colourways.dart';

/// The audio gear, small things first.
final audioObjects = <RoomObjectType>[
  for (final (t, _, _, _) in portableAudio) t,
  for (final (t, _) in bigAudio) t,
];

List<ColourSlot> _slotsOf(AgCols c, {AgCols? phones, int? card}) => [
  ColourSlot('body', [c.body]),
  ColourSlot('metal', [c.metal, ?phones?.metal]),
  ColourSlot('trim', [c.trim]),
  ColourSlot('accent', [
    c.accent,
    if (card != null && phones != null) phones.accent,
  ]),
  if (card != null)
    ColourSlot('fabric', [card])
  else if (phones != null)
    ColourSlot('fabric', [phones.accent]),
];

/// The gear's colour slots: shell or chassis (`body`), lids, fronts and
/// headbands (`metal`), keys, bumpers and grilles (`trim`), hubs, rings
/// and big buttons (`accent`), and headphone foam or a blister card
/// (`fabric`).
final audioSlots = <String, List<ColourSlot>>{
  for (final (t, c, phones, card) in portableAudio)
    t.id: _slotsOf(c, phones: phones, card: card),
  for (final (t, c) in bigAudio) t.id: _slotsOf(c),
};

RoomColourway _way(
  String id,
  String label,
  int body,
  int metal,
  int trim,
  int accent,
  int fabric, {
  bool muted = false,
  Set<String> clear = const {},
}) => RoomColourway(
  id,
  label,
  colours: {
    'body': body,
    'metal': metal,
    'trim': trim,
    'accent': accent,
    'fabric': fabric,
  },
  muted: muted,
  clear: clear,
);

/// Disc players and their headphones: Y2K brights, one graphite.
final _players = [
  _way(
    'tealCoral',
    'Teal and coral',
    0xFF1EAEC8,
    0xFFE8ECF0,
    0xFFF0705A,
    0xFFF4D838,
    0xFFE83C8C,
  ),
  _way(
    'grapeLime',
    'Grape and lime',
    0xFF5A3CC0,
    0xFFC8D0DC,
    0xFF9CE03A,
    0xFFF0C828,
    0xFFF08A1E,
  ),
  _way(
    'clearIce',
    'Clear ice, cherry buttons',
    0xFFB8E0F4,
    0xFFD8DCE4,
    0xFF2A2830,
    0xFFE8303A,
    0xFF38B8E8,
    clear: {'body'},
  ),
  _way(
    'graphite',
    'Graphite',
    0xFF4A4C54,
    0xFF9C9EA6,
    0xFF2A2A30,
    0xFFC85A3A,
    0xFF6A6C74,
    muted: true,
  ),
];

/// The sporty one: sports-shoe pairings.
final _sporty = [
  _way(
    'limeBlack',
    'Lime and black',
    0xFF9CD83A,
    0xFF2A2830,
    0xFF34323A,
    0xFFF04C92,
    0xFF38D0E8,
  ),
  _way(
    'orangeSilver',
    'Orange and silver',
    0xFFF06A1E,
    0xFFD0D6DE,
    0xFF2E3A6A,
    0xFF38D0E8,
    0xFF9CD83A,
  ),
  _way(
    'purpleMint',
    'Purple and mint',
    0xFF6A2AA8,
    0xFFC8D0DC,
    0xFF7AE0BC,
    0xFFF4D838,
    0xFFF06A1E,
  ),
  _way(
    'clearTangerine',
    'Clear tangerine, navy bumper',
    0xFFF8B060,
    0xFFD0D6DE,
    0xFF2E3A6A,
    0xFF38D0E8,
    0xFF9CD83A,
    clear: {'body'},
  ),
];

/// The kids' one: primaries and candy.
final _kids = [
  _way(
    'redYellow',
    'Red and yellow',
    0xFFE03A3A,
    0xFF2E6AD8,
    0xFFF4C82C,
    0xFF3AB04A,
    0xFF8C3AC0,
  ),
  _way(
    'candy',
    'Candy',
    0xFFF08CC0,
    0xFF7AE0BC,
    0xFF8C6AE8,
    0xFFF4E040,
    0xFF38B8E8,
  ),
  _way(
    'jungle',
    'Jungle',
    0xFF3AB04A,
    0xFFF08A1E,
    0xFFF4D838,
    0xFF2E6AD8,
    0xFFE03A3A,
  ),
  _way(
    'clearBerry',
    'Clear berry, lemon lid',
    0xFFF098C8,
    0xFF2E6AD8,
    0xFFF4E040,
    0xFF3AB04A,
    0xFF8C3AC0,
    clear: {'body'},
  ),
];

/// The clear one: tinted plastics.
final _clear = [
  _way(
    'grapeIce',
    'Grape ice',
    0xFFC8A8F0,
    0xFFC4CAD2,
    0xFF6A4AA8,
    0xFFF04C92,
    0xFFF04C92,
  ),
  _way(
    'tangerine',
    'Tangerine',
    0xFFF8C89A,
    0xFFD0D4DA,
    0xFFE86A1E,
    0xFF2E8CE0,
    0xFF2E8CE0,
  ),
  _way(
    'limeFizz',
    'Lime fizz',
    0xFFD0F0A0,
    0xFFC4CAD2,
    0xFF3A9C3A,
    0xFFE83C8C,
    0xFFE83C8C,
  ),
  _way(
    'smoke',
    'Smoke',
    0xFFA8A8B0,
    0xFF8C8E94,
    0xFF4A4C54,
    0xFFC8CCD4,
    0xFFC8CCD4,
    muted: true,
  ),
];

/// Boomboxes and small black gear: '90s mall colours.
final _boom = [
  _way(
    'blackRed',
    'Black and red',
    0xFF1C1A20,
    0xFFC8CCD4,
    0xFF34323A,
    0xFFE8383A,
    0xFFE8383A,
  ),
  _way(
    'limePurple',
    'Lime and purple',
    0xFF8CD83A,
    0xFF6A2AA8,
    0xFF2A2830,
    0xFFF04C92,
    0xFFF04C92,
  ),
  _way(
    'tealOrange',
    'Teal and orange',
    0xFF1E8C9C,
    0xFFE8ECF0,
    0xFF26242C,
    0xFFF08A1E,
    0xFFF08A1E,
  ),
  _way(
    'stone',
    'Stone and charcoal',
    0xFF8C8A86,
    0xFF5A5C62,
    0xFF3A3A40,
    0xFFC0B8A8,
    0xFFC0B8A8,
    muted: true,
  ),
];

/// Hi-fi units: anodised fronts.
final _hifi = [
  _way(
    'blackRed',
    'Black and red',
    0xFF1C1A20,
    0xFF2A2830,
    0xFFD83A3A,
    0xFFF04848,
    0xFFF04848,
  ),
  _way(
    'champagneTeal',
    'Champagne and teal',
    0xFF4A3E34,
    0xFFD8C49A,
    0xFF2A9C9C,
    0xFF38D0C8,
    0xFF38D0C8,
  ),
  _way(
    'cobaltLime',
    'Cobalt and lime',
    0xFF1E2450,
    0xFF2E50C8,
    0xFFA8E040,
    0xFFF0E040,
    0xFFF0E040,
  ),
  _way(
    'graphite',
    'Graphite and copper',
    0xFF2A2A2E,
    0xFF5A5C62,
    0xFF8C8E94,
    0xFFD87A3A,
    0xFFD87A3A,
    muted: true,
  ),
];

/// CD storage: bold plastics (the cabinet's own grey is its faithful
/// look).
final _store = [
  _way(
    'tomato',
    'Tomato and cream',
    0xFFE0483A,
    0xFFF0E4C8,
    0xFF2A2830,
    0xFFF4C82C,
    0xFFF4C82C,
  ),
  _way(
    'cobalt',
    'Cobalt and yellow',
    0xFF2E50C8,
    0xFF5A78E0,
    0xFFF4D838,
    0xFFF4D838,
    0xFFF4D838,
  ),
  _way(
    'mint',
    'Mint and purple',
    0xFF7AE0BC,
    0xFFB8F0DC,
    0xFF6A2AA8,
    0xFFF04C92,
    0xFFF04C92,
  ),
];

List<RoomColourway> _waysFor(String id) {
  if (id == 'agCdSport' || id == 'agCdSportPhones') return _sporty;
  if (id == 'agCdKids') return _kids;
  if (id == 'agCdClear') return _clear;
  if (id.startsWith('agCd') &&
      !id.contains('Tower') &&
      !id.contains('Drawers')) {
    return _players;
  }
  if (id.startsWith('agBoom') ||
      id == 'agRemote' ||
      id == 'agCassetteAdapter') {
    return _boom;
  }
  if (id.startsWith('agHifi')) return _hifi;
  return _store;
}

/// The gear's colourways after each one's own look (its reference's
/// kind of colour: the one faithful colourway).
final audioColourways = <String, List<RoomColourway>>{
  for (final t in audioObjects) t.id: _waysFor(t.id),
};
