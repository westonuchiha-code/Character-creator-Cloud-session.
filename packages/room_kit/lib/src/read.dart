/// Reading numbers out of a file that may be damaged.
library;

/// [v] if it is a number a room can use, else null: not a word or a list
/// where a number belongs, nor one past counting (1e999 reads as
/// infinity).
num? numOf(Object? v) => v is num && v.abs() < 1e9 ? v : null;
