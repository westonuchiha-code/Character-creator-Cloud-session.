/// How far the story has come, and what is said on the way. Pure Dart.
/// You never speak: others talk, and the rest is plain description.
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

  /// The professor has given you the journal. (That comes with the parcel from
  /// the second town, which is not there yet.)
  bool journal = false;

  /// Your rival has fought you: whether you won (null: not yet).
  bool? won;
}

const readyNames = ['Max', 'Cole', 'Ray'];
const readyRivals = ['Vince', 'Dex', 'Troy'];

const clockStopped = [
  'The clock on the wall has stopped. It has to be set first.',
];
const phoneFirst = ['The phone is ringing.'];

// (`{you}` and `{rival}` are the names picked.)
const offer = [
  'Professor: Ah, {you}! Right on time.',
  'Professor: Today you start as a Warden, and every Warden needs a partner.',
  'Professor: Here are three. Take a good look and pick one.',
  "{rival}: Hey! What about me?",
  'Professor: You can have one too, {rival}. Be patient.',
];
const notYet = ['Professor: Go on, {you}. Which one will it be?'];
const rivalWaits = ['{rival}: Go ahead and pick. I can wait.'];
const rivalBefore = ['{rival}: The professor called me in too.'];

/// The rival's sister, at home at the table.
const sisterBefore = ["{rival}'s sister: {rival} is out at the lab."];
const sisterAfter = [
  "{rival}'s sister: Hi, {you}. So that's your partner!",
  "{rival}'s sister: Rest it at home when it's tired.",
];

const rivalPicks = ["{rival}: Then I'll take this one."];
const rivalStops = [
  '{rival}: Hold on, {you}!',
  "{rival}: Let's find out who picked the better one. Come on!",
];
const rivalSendsOut = [
  '{rival} wants to fight!',
  '{rival} sends out {theirs}!',
];
const wildComes = ['A wild {wild} appeared!'];
const youSendOut = 'Go, {out}!';
const allDown = ['{you} has no monster left to fight with!'];
const backHome = ['Home again. Your monsters are well rested.'];
const wellRested = ['Your monsters are well rested.'];
const potionStored = ['One thing is in storage: a Potion.'];
const potionTaken = ['You took the Potion.'];
const bagFull = ['Your bag is full.'];
const toStorage = ['Six are with you already. {wild} went to storage.'];
const youWon = ['You beat {rival}!'];
const youLost = ['{rival} won the fight.'];
const rivalLost = ['{rival}: What? No way! I picked the wrong one!'];
const rivalWon = ['{rival}: Yes! I knew I picked the right one!'];
const rivalLeaves = [
  "{rival}: I'm going to make mine even stronger. See you around, {you}!",
];
const gameSaved = ['{you} saved the game.'];
const notSaved = ['The game could not be saved. Your last save is as it was.'];
const saveBroken = ['Your save could not be read. This will be a new game.'];
const goodLuck = ['Professor: Take good care of each other.'];

/// The two on the first road.
const hikerGives = [
  'Hiker: Hi there! Is this your first time up the road?',
  "Hiker: It's a long way, and there is nowhere to heal on it. Take this.",
];
const hikerGave = [
  'You got a Potion!',
  'Hiker: Use it from your bag when your monster is hurt.',
];
const hikerWaits = ["Hiker: Oh, your bag is full. I'll keep it for you."];
const hikerAfter = [
  'Hiker: Wild monsters live in the tall grass. Go around it if yours is '
      'tired.',
];
const jumperSays = [
  "Jumper: See those banks? You can't climb them, but you can jump down.",
  "Jumper: It's the quick way back to town.",
];
const roadClosed = ['The road is closed up ahead.'];

/// The second town's people: what each is called, and what they say. All of it
/// is a placeholder (the words are the first town's and the road's) until the
/// owner has settled what is said there. Nobody in one place shares a name.
const townsfolk = <String, (String, List<String>)>{
  // Outdoors.
  'town2_kin': ('Granddaughter', ['The road is closed up ahead.']),
  'town2_hall': ('Man', ['Go ahead. I can wait.']),
  'town2_pond': (
    'Pond watcher',
    ["See those banks? You can't climb them, but you can jump down."],
  ),
  'town2_far_side': ('Stranger', ['Wild monsters live in the tall grass.']),
  'town2_healer': ('Helper', ["Rest it at home when it's tired."]),
  // The healing house.
  'heal_keeper': ('Attendant', ['Take good care of each other.']),
  'heal_friends': (
    'Helper',
    ['Wild monsters live in the tall grass. Go around it if yours is tired.'],
  ),
  'heal_bench': (
    'Traveler',
    ["It's a long way, and there is nowhere to heal on it."],
  ),
  'heal_visitor': ('Visitor', ["Hi. So that's your partner!"]),
  // The shop.
  'shop_clerk': ('Clerk', ['Hi there! Is this your first time up the road?']),
  'shop_customer': (
    'Customer',
    ['Use it from your bag when your monster is hurt.'],
  ),
  // The two homes.
  'ochre_sitter': ('Neighbor', ['Nervous? Everybody is on a first day.']),
  'ochre_keeper': ('Housemate', ['Mine looks tougher than yours.']),
  'plum_sewer': ('Tailor', ["You'll do great."]),
  'plum_sitter': ('Housemate', ["Today's the day!"]),
};

/// The old man who sleeps across the road north: only looked at.
const sleeping = ['An old man. He is fast asleep.'];

/// At the edge of town with no partner.
const stopThere = [
  "Professor: Wait! Don't go out there!",
  'Professor: Wild monsters live in the tall grass. You need a partner of '
      'your own.',
  'Professor: Come with me.',
];

const momsCall = [
  "Mom: Hi, honey! It's Mom.",
  "Mom: Today's the day! You start as a Warden.",
  "Mom: Nervous? Everybody is on a first day.",
  'Mom: Go see the professor and get your partner.',
  "Mom: You'll do great, honey.",
];
