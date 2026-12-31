/// How far the story has come, and what is said on the way. Pure Dart.
library;

class Story {
  /// The clock on the bedroom wall is going.
  bool clockSet = false;

  /// Mom has rung, and has been answered.
  bool momCalled = false;
}

const clockStopped = [
  'The clock on the wall has stopped. Better set it first.',
];
const phoneFirst = ['The phone is ringing. Better answer it first.'];

const momsCall = [
  'You: Hello?',
  "Mom: Hi, honey! It's Mom.",
  "Mom: Today's the day! You start as a Warden.",
  'You: I know. I hardly slept.',
  "Mom: That's just nerves. Everybody has them on a first day.",
  'Mom: Go see the professor and get your partner.',
  "Mom: You'll do great, honey.",
  'You: Thanks, Mom.',
];
