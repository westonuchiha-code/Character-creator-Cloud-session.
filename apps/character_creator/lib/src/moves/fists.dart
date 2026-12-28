import 'moves_cheers.dart' show cheerFists;
import 'moves_goofy.dart' show goofyFists;
import 'moves_kicks.dart' show kickFists;

/// The moves done with both hands closed into fists (a hand that carries
/// something keeps its own).
const fistMoves = {...goofyFists, ...cheerFists, ...kickFists};
