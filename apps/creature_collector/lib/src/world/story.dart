/// How far the story has come, and what is said on the way. Pure Dart.
/// You never speak: others talk, and the rest is plain description.
library;

class Story {
  /// The clock on the bedroom wall is going.
  bool clockSet = false;

  /// Mom has rung, and has been answered.
  bool momCalled = false;
}

const clockStopped = [
  'The clock on the wall has stopped. It has to be set first.',
];
const phoneFirst = ['The phone is ringing.'];

const momsCall = [
  "Mom: Hi, honey! It's Mom.",
  "Mom: Today's the day! You start as a Warden.",
  "Mom: Nervous? Everybody is on a first day.",
  'Mom: Go see the professor and get your partner.',
  "Mom: You'll do great, honey.",
];
