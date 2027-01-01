/// How far the story has come. (What is said on the way: `words.dart`.) Pure
/// Dart.
library;

class Story {
  /// The clock on the bedroom wall is going.
  bool clockSet = false;

  /// Mom has rung, and has been answered.
  bool momCalled = false;

  /// What you and your rival are called.
  String you = 'You', rival = 'Your rival';

  /// The professor has shown you the three.
  bool offered = false;

  /// The monsters you and your rival took (null: none yet).
  String? partner, rivals;

  /// What was stored in the bedroom computer has been taken out.
  bool potionFound = false;

  /// The hiker on the first road has given you a potion.
  bool gifted = false;

  /// The clerk in the second town has given you the professor's parcel.
  bool parcel = false;

  /// You have brought it back, and been given the journal for it.
  bool journal = false;

  /// Your rival's sister has given you the town map.
  bool map = false;

  /// The healing house you were last in (null: none yet): you wake up there
  /// when all of yours are down.
  String? healedAt;

  /// Your rival has fought you: whether you won (null: not yet).
  bool? won;
}
