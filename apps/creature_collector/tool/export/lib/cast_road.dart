/// The cast's Wardens of the two roads (see cast.dart).
library;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';

import 'cast.dart';

/// Under every stone on the first road, a jar in the bum bag.
RealisticDesign _ollie() =>
    RealisticDesign.dressed(name: 'Stone Turner Ollie').copyWith(
      face: const RFaceLook(head: 28, age: 0),
      proportions: const Proportions(height: 0.93, build: 0.94, head: 1.04),
      clothes: const {
        'hair': 'low_hair_bowl_pointed',
        'head': 'low_hat_bucket',
        'top': 'low_tee_layered',
        'bottom': 'low_shorts_long',
        'shoes': 'low_boot_work',
        'socks': 'low_sock_crew',
        'waist': 'low_waist_bum_bag',
        'neck': LowWear.bare,
        'wrists': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6A3A1E,
        ColorChannel.hat: 0xFFE8C23A,
        ColorChannel.top: 0xFF2F7F86,
        ColorChannel.accent: 0xFFE8743A,
        ColorChannel.trim: 0xFFF4E6C4,
        ColorChannel.bottom: 0xFF7A4A34,
        ColorChannel.shoe: 0xFF5A4030,
      },
    );

final castRoad = <CastMember>[
  CastMember(
    'ollie',
    _ollie,
    place: CastPlace.road1,
    who: 'Looks under every stone and keeps what crawls out.',
    monsters: ['hoodedRat', 'desertScorpion'],
    stand: 'lookAround',
    talk: 'talkExcited',
    win: 'joyHop',
    lose: 'shrug',
  ),
];
