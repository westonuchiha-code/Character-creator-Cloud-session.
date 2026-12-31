// A ready-made cast of non-anime people: townsfolk, trainers, passers-by
// for any game. Each is a whole design, by its file's name; the same are
// written as the creator's own files in
// `apps/character_creator/exports/cast_people` (its
// test/cast_people_test.dart).
import '../parts.dart' show ColorChannel;
import '../design.dart' show Proportions;
import 'body_spec.dart';
import 'face_look.dart';
import 'low_parts.dart' show LowWear;

/// The people, in the order they were made.
final castPeople = <String, RealisticDesign Function()>{'nell': _nell};

/// Young and level-eyed: loose brown waves, a diamond cardigan over a
/// tee, roomy khakis and canvas shoes.
RealisticDesign _nell() =>
    RealisticDesign.dressed(name: 'Nell', sex: RealisticSex.female).copyWith(
      face: const RFaceLook(head: 16, age: 0),
      proportions: const Proportions(
        height: 0.98,
        shoulders: 0.95,
        build: 0.95,
      ),
      clothes: const {
        'hair': 'low_hair_big_waves',
        'top': 'low_cardigan_diamond',
        'bottom': 'low_khakis_loose',
        'shoes': 'low_shoe_canvas',
        'wrists': LowWear.bare,
        'waist': LowWear.bare,
      },
      colors: const {
        ColorChannel.hair: 0xFF6E4426,
        ColorChannel.hairLight: 0xFF9A6C3E,
        ColorChannel.top: 0xFF2F8A7C,
        ColorChannel.accent: 0xFF2F8A7C,
        ColorChannel.trim: 0xFF2F8A7C,
        ColorChannel.outer: 0xFF2F8A7C,
        ColorChannel.under: 0xFF5A2E55,
        ColorChannel.bottom: 0xFFB88A4A,
        ColorChannel.bottomMetal: 0xFF4A3420,
        ColorChannel.shoe: 0xFFD0563C,
      },
    );
