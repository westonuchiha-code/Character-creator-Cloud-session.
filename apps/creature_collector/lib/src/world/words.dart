/// Everything that is said, in the order it comes up. Only words here: to
/// change a line, change it between its quotes. Nothing else depends on how
/// it is worded.
///
/// ALL OF IT IS A PLACEHOLDER, to be rewritten (owner, 2027-01-02: "all the
/// descriptions and dialogue and stuff is pretty bad").
///
/// Before the colon stands who speaks; with nobody there it is the game's own
/// plain description. You never speak. `{you}` and `{rival}` are the names
/// picked, `{mine}` and `{theirs}` the monsters you two picked.
library;

// --- Before you wake up -----------------------------------------------------

const intro = [
  'Professor: Ah, there you are. Good to meet you!',
  'Professor: People around here just call me the Professor.',
  'Professor: Monsters live in every corner of this world.',
  'Professor: To some people they are family. To others they are a sport. '
      "To me they're a life's work.",
  "Professor: But that's enough about me.",
];
const askYou = 'What is your name?';
const introRival = [
  'Professor: So you are {you}!',
  "Professor: And then there's the one who has been trying to beat you at "
      'everything since you were both small.',
];
const askRival = "What is your rival's name?";
const introEnd = [
  "Professor: {rival}, that's it!",
  'Professor: Well, {you}, your own story is about to begin.',
  'Professor: There are monsters to meet and a long way to go. Off you go!',
];
const readyNames = ['Max', 'Cole', 'Ray'];
const readyRivals = ['Vince', 'Dex', 'Troy'];

// --- At home ----------------------------------------------------------------

const clockStopped = [
  'The clock on the wall has stopped. It has to be set first.',
];
const phoneFirst = ['The phone is ringing.'];
const momsCall = [
  "Mom: Hi, honey! It's Mom.",
  'Mom: So today is the day you set out. Everybody does sooner or later.',
  'Mom: The professor from the lab called. You are wanted over there.',
  "Mom: You'll do great, honey.",
];
const wellRested = ['Your monsters are well rested.'];
const potionStored = ['One thing is in storage: a Potion.'];
const potionTaken = ['You took the Potion.'];
const bagFull = ['Your bag is full.'];

// --- The rival's sister -----------------------------------------------------

const sisterBefore = ["{rival}'s sister: Hi, {you}! {rival} is at the lab."];
const sisterAfter = [
  "{rival}'s sister: Hi, {you}! {rival} ran in and right back out again.",
];
// (Once you have the journal.)
const sisterMap = [
  "{rival}'s sister: So the professor has you running errands now?",
  "{rival}'s sister: Then you'll need this.",
];
const gotMap = ['You got the Town Map!'];
const sisterDone = [
  "{rival}'s sister: Not sure where you are? Take a look at the map.",
];

// --- Out of town with no partner --------------------------------------------

const stopThere = [
  'Professor: Hold it! Not that way!',
  'Professor: That grass is full of wild monsters. Nobody should walk '
      'through it without one of their own.',
  'Professor: I have an idea. Follow me.',
];

// --- The lab ----------------------------------------------------------------

const rivalBefore = [
  '{rival}: Hey, {you}. I got here first.',
  '{rival}: The professor has a monster for me.',
];
const offer = [
  "{rival}: Finally! I've been standing here forever.",
  "Professor: {rival}? Oh, that's right, I asked you over. One minute.",
  'Professor: Take a look, {you}. Three monsters.',
  'Professor: I was quite a Warden once. These are the last three I have.',
  'Professor: One of them is for you. Which will it be?',
  "{rival}: And me? Don't I get one?",
  'Professor: You will, {rival}. Wait your turn.',
];
const notYet = ['Professor: Well, {you}? Which one do you want?'];
const notOutYet = ["Professor: Not so fast! You haven't picked one yet."];
const rivalWaits = ["{rival}: I'm in no hurry. You go first."];

// (`{it}`: the one you are looking at.)
const askTake = 'Take the {it}?';
const staysHere = ['The {it}. It stays with the professor.'];
const looksBack = ['A {it}. It looks back at you.'];
const taken = [
  'Professor: Good choice! That one has plenty of spirit.',
  'You got the {it}!',
];
const askName = 'Give the {it} a name?';
const whatName = 'What is its name?';
const rivalPicks = ['{rival}: Then this one is mine.'];
const rivalGot = ['{rival} got the {theirs}!'];
const rivalProud = ['{rival}: No offense, but I got the better one.'];
const letItFight = [
  'Professor: When a wild one comes at you, let yours do the fighting.',
];

const rivalStops = [
  '{rival}: Not so fast, {you}!',
  "{rival}: Let's see what these two can do. You against me!",
];
const rivalSendsOut = [
  '{rival} wants to fight!',
  '{rival} sends out {theirs}!',
];
const youSendOut = 'Go, {out}!';
const youWon = ['You beat {rival}!'];
const youLost = ['{rival} won the fight.'];
const rivalLost = ['{rival}: No way! I should have taken a different one!'];
const rivalWon = ["{rival}: Ha! Did you see that? I'm a natural!"];
const rivalLeaves = [
  '{rival}: All right, mine needs more fights. Then it will get really tough.',
  '{rival}: {you}, Professor... catch you two later!',
];
const keepFighting = [
  'Professor: Yours is still young. Every fight makes it stronger.',
];

// --- Wild ones --------------------------------------------------------------

const wildComes = ['A wild {wild} appeared!'];
const allDown = ['{you} has no monster left to fight with!'];
const backHome = ['Home again. Your monsters are well rested.'];
const backAtHealers = [
  'Back at the healing house. Your monsters are well rested.',
];
const toStorage = ['Six are with you already. {wild} went to storage.'];

const sprayed = ['Weaker wild monsters will keep away for a while.'];
const sprayOn = ['The last one has not worn off yet.'];
const sprayOver = ['The Monster Spray has worn off.'];

// --- The first road ---------------------------------------------------------

const hiker = 'Hiker', jumper = 'Jumper';
const hikerGives = [
  'Hiker: Hello! I help out at the shop in the next town.',
  'Hiker: We have a bit of everything. Stop by when you get there.',
  'Hiker: Tell you what, have one of these. No charge.',
];
const hikerGave = ['You got a Potion!'];
const hikerWaits = ["Hiker: Oh, your bag is full. I'll keep it for you."];
const hikerAfter = ['Hiker: The shop has balls, too, for catching monsters.'];
const jumperSays = [
  "Jumper: I hop off these banks all day. There's no getting back up them.",
  'Jumper: When you head home, it saves you the whole walk around.',
];
const roadClosed = ['The road is closed up ahead.'];

// --- People to talk to, in both towns ---------------------------------------

/// The towns' people: what each is called, and what they say. (Nobody
/// in one place shares a name.)
const townsfolk = <String, (String, List<String>)>{
  // The lab's two helpers.
  'lab_bench': (
    'Helper',
    [
      "I keep the professor's notes in order. It takes all day.",
      'There is always something new to learn about monsters.',
    ],
  ),
  'lab_tubes': (
    'Assistant',
    [
      'I work for the professor. We both study monsters.',
      'Mostly I count things and write the numbers down.',
    ],
  ),
  // The first town, outdoors.
  'town_fence': (
    'Neighbor',
    [
      "I'm bringing up a monster of my own. It's still little.",
      "One day it'll be the one looking after me.",
    ],
  ),
  'town_lower': (
    'Local',
    [
      'You can keep monsters in a computer now, and get them back whenever '
          'you like.',
      "I don't know how they do it. I can't even set my clock.",
    ],
  ),
  // The second town, outdoors.
  'town2_kin': (
    'Granddaughter',
    [
      "I'm so sorry about Grandpa. He hasn't had his coffee yet.",
      "Until he does, nobody gets him to move.",
    ],
  ),
  'town2_hall': (
    'Man',
    [
      "Locked again. I've never once seen it open.",
      'You have to wonder who runs the place.',
    ],
  ),
  'town2_pond': (
    'Pond watcher',
    [
      'Is that one yours? It walks right along with you!',
      'Having your monster with you wherever you go. That must be something.',
    ],
  ),
  'town2_far_side': (
    'Stranger',
    [
      'Huh? Oh. I must have nodded off in the sun.',
      'I had the strangest dream. Something was eating it.',
    ],
  ),
  // (Asks first: [askWildOnes].)
  'town2_healer': (
    'Helper',
    [
      "The mushrooms are the ones to watch out for. They're poisonous.",
      "The cats aren't.",
    ],
  ),
  // The healing house. (The attendant has lines of their own, below.)
  'heal_keeper': ('Attendant', []),
  'heal_friends': (
    'Helper',
    [
      'This counter is for friends who want to trade, or fight each other.',
      "We're still setting it up. Sorry about that.",
    ],
  ),
  'heal_bench': (
    'Traveler',
    [
      "Every town I've been to has a healing house.",
      'And not one of them has ever asked me for money.',
    ],
  ),
  'heal_visitor': (
    'Visitor',
    [
      'See the computer over there? Anybody can use it.',
      'The attendant told me so. People are nice here.',
    ],
  ),
  // The shop. (The clerk has lines of their own, below.)
  'shop_clerk': ('Clerk', []),
  'shop_customer': (
    'Customer',
    [
      "I came all this way for a potion, and they're sold out!",
      'At least there are plenty of antidotes.',
    ],
  ),
  // The two homes.
  'ochre_sitter': (
    'Neighbor',
    ['Thinking up names for monsters is fun. Good ones are hard, though.'],
  ),
  'ochre_keeper': ('Housemate', ['We both love monsters in this house.']),
  'plum_sewer': (
    'Tailor',
    [
      'Read up on your monsters before you take them out to fight.',
      'Poisoned, asleep, burned... you want to know what to do about it.',
    ],
  ),
  'plum_sitter': (
    'Housemate',
    ["Shh! I'm trying to learn all of my notes by heart."],
  ),
};
const askWildOnes = 'Helper: Do you want to hear about the wild ones here?';
const noWildOnes = ['Helper: Oh. All right, then.'];

/// The old man across the road north: only looked at.
const sleeping = [
  'An old man. He is fast asleep, right across the road.',
  'There is no way past him.',
];

// --- The healing house ------------------------------------------------------

const healWelcome = [
  'Attendant: Welcome! We get tired monsters back on their feet, for free.',
];
const askHeal = 'Attendant: Should we look after yours?';
const healTakes = ['Attendant: All right. Let me have them for a moment.'];
const healDone = ['Attendant: There you are, good as new.'];
const healBye = ['Attendant: Come back any time.'];

const askStorage = 'Your storage.';
const takeOut = 'Take one out', putIn = 'Put one in';
const storageEmpty = ['There are no monsters in storage.'];
const sixAlready = ['Six are with you already.'];
const needsOne = ['You need one with you that can fight.'];

// --- The shop ---------------------------------------------------------------

const clerkCalls = [
  'Clerk: Hey, you there! Are you from the town down the road?',
  'Clerk: Then you must know the professor. I have a package for the lab.',
  'Clerk: Our delivery boy is out sick. Could you take it over?',
];
const gotParcel = ["You got the Professor's Parcel!"];
const clerkWaits = ['Clerk: Thanks a lot! Tell the professor we said hello.'];
const askTrade = 'Clerk: Hi! What can I do for you?';
const buys = 'Buy', sells = 'Sell', leaves = 'Leave';
const howMany = 'How many?';

// (`{much}`: the money.)
const askBuy = 'Clerk: That will be {much}. All right?';
const askSell = 'Clerk: I can give you {much}. All right?';
const bought = ['Clerk: Here you are. Thank you!'];
const sold = ["Clerk: It's a deal."];
const soldOut = ["Clerk: Sorry, we're all out of those."];
const tooDear = ["Clerk: You don't have the money for that."];
const noRoom = ["Clerk: You can't carry any more of those."];
const nothingToSell = ["Clerk: You don't have anything I could buy."];
const clerkBye = ['Clerk: Thank you! Come again.'];

// --- The parcel, back at the lab --------------------------------------------

const parcelAsks = [
  'Professor: {you}! How are you two getting along?',
  'Professor: Would you look at that. It likes you already. You have a way '
      'with them.',
  'Professor: Is that for me?',
];
const parcelGiven = ["You handed over the Professor's Parcel."];
const parcelThanks = [
  'Professor: My special ball! I have waited weeks for this. Thank you!',
];
const rivalComes = ['{rival}: Professor!'];
const rivalAsks = ['{rival}: What did you want me for?'];
const journalGives = [
  'Professor: Ah, good, now I have you both. I need a favor.',
  'Professor: This is the Journal. I built it myself.',
  'Professor: Every monster you see or catch is written down in it, all by '
      'itself.',
  'Professor: Seeing one only gets you a little. You have to catch it for '
      'the rest.',
  'Professor: Here. One for each of you.',
];
const gotJournal = ['You got the Journal!'];
const journalWhy = [
  'Professor: I always wanted one with every last monster in it.',
  "Professor: But I'm too old to chase after them. So I'm asking you two.",
  'Professor: Nobody has ever done it before. Now get going!',
];
const rivalBoasts = [
  '{rival}: Easy! Leave the whole thing to me, Professor.',
  "{rival}: Sorry, {you}, but I won't need you for this.",
  "{rival}: I'm getting a map from my sister. And I'll tell her not to give "
      'you one. Ha!',
];
const outThere = [
  'Professor: The monsters of the whole world are out there, {you}!',
];

// --- The bag, and saving ----------------------------------------------------

const notToOpen = ['That is not yours to open.'];
const notToToss = ['You had better hold on to that.'];
const mapSays = ['Town Map: the first town, the first road, the second town.'];

// (`{where}`: one of these.)
const mapHere = 'You are {where}.';
const inFirst = 'in the first town',
    onRoad = 'on the first road',
    inSecond = 'in the second town';

const gameSaved = ['{you} saved the game.'];
const notSaved = ['The game could not be saved. Your last save is as it was.'];
const saveBroken = ['Your save could not be read. This will be a new game.'];

// --- The Wardens beside the first road --------------------------------------

/// What each is called, and says when they have seen you, when they are
/// beaten, and from then on.
const wardenWords =
    <
      String,
      ({String name, List<String> before, String beaten, List<String> after})
    >{
      'road_warden_1': (
        name: 'Stone Turner Ollie',
        before: ['Wait! Look what I found under that rock!'],
        beaten: 'Well, it was asleep a minute ago.',
        after: ['If you hold still, they come out by themselves.'],
      ),
      'road_warden_2': (
        name: 'Runner Bea',
        before: ['You have one too! Quick, before it gets dark!'],
        beaten: 'Ugh! Again!',
        after: ['Mine only listens when I run.'],
      ),
      'road_warden_3': (
        name: 'Reader Tobias',
        before: ['I have read everything there is about this. Allow me.'],
        beaten: 'That was not in the book.',
        after: ['Some of them only come out at night. That part is true.'],
      ),
      'road_warden_4': (
        name: 'Old Hand Marge',
        before: ["Forty years I've stood here. Nobody walks by for free."],
        beaten: 'Good. Good! Off you go, then.',
        after: ['Give yours something to hold. It makes all the difference.'],
      ),
      'road_warden_5': (
        name: 'Show-off Lex',
        before: ["You won't get to the next town. Not past me."],
        beaten: 'I was not even trying.',
        after: ['The next town is right up there. Enjoy it, I guess.'],
      ),
    };
