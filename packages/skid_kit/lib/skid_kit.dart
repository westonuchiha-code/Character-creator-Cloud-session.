/// Tyre treads and the marks they leave on the ground.
///
/// [treadPatterns]: every tread the Car and Vehicle Creators' tyres have,
/// each a small map (treads.dart). [skidSets]: the kinds of mark a ground
/// takes (rubber on hard ground, torn turf, mud, sand, wet sand, gravel,
/// snow, slush), each with the mark types that make sense on it, drawn
/// from every tread as strips that tile along a track with a piece to
/// start and one to end it ([paintSkidAtlas], marks.dart). The Room
/// Creator says which set each ground takes and writes the pictures and
/// their layout with its exports (EXPORTS.md, "Skid marks").
library;

export 'src/marks.dart';
export 'src/treads.dart';
