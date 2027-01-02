/// A fight in words, one line for each thing that happened. Pure Dart.
library;

import 'battle.dart';
import 'moves.dart';

/// How the text box names [side]'s monster.
String nameOf(Battle b, Side side) => side == Side.mine
    ? b.monster(side).name
    : '${b.wild ? 'The wild' : 'The other'} ${b.monster(side).name}';

/// What the text box says of [h], line by line (empty: it shows by itself).
List<String> told(Battle b, Happening h) {
  final who = nameOf(b, h.side);
  switch (h) {
    case Used():
      return ['$who used ${h.move.name}!'];
    case Missed():
      return ['But it missed!'];
    case NoUse():
      return [
        h.wrongType ? "It doesn't affect ${_mid(who)}..." : 'Nothing happened.',
      ];
    case Hurt():
      if (h.recoil) return ['$who was hurt by it too!'];
      if (h.from case final Status s?) {
        return [
          s == Status.burned
              ? '$who is hurt by its burn!'
              : '$who is hurt by the poison!',
        ];
      }
      if (h.cause case final c?) {
        return switch (c) {
          Cause.confusion => ['It hurt itself in its confusion!'],
          Cause.seeds => ['The seed feeds on ${_mid(who)}!'],
          Cause.bound => ['$who is still held tight!'],
          Cause.sand => ['The grit cuts into ${_mid(who)}!'],
          Cause.thorns => ['$who stepped on the thorns!'],
          Cause.crash => ['$who kept going and crashed!'],
          Cause.given => const [],
        };
      }
      return [
        if (h.critical) 'A critical hit!',
        if (h.strength > 1) "It's super effective!",
        if (h.strength < 1) "It's not very effective...",
      ];
    case Healed():
      return ['$who got some of its strength back!'];
    case Shifted():
      final far = h.by.abs() > 1 ? ' a lot' : '';
      return ["$who's ${h.stat.label} ${h.by > 0 ? 'rose' : 'fell'}$far!"];
    case Caught():
      return [
        switch (h.status) {
          Status.poisoned => '$who was poisoned!',
          Status.burned => '$who was burned!',
          Status.paralysed => "$who is paralyzed! It may not be able to move!",
          Status.asleep => '$who fell asleep!',
          Status.frozen => '$who was frozen solid!',
        },
      ];
    case Held():
      return [
        switch (h.status) {
          Status.asleep => '$who is fast asleep.',
          Status.frozen => '$who is frozen solid!',
          _ => "$who can't move!",
        },
      ];
    case Freed():
      return [
        switch (h.status) {
          Status.frozen => '$who thawed!',
          Status.asleep => '$who woke up!',
          final s => '$who is no longer ${s.label}.',
        },
      ];
    case Fainted():
      return ['$who fainted!'];
    case Fled() when h.side == Side.theirs:
      return ['$who ran off!'];
    case Fled():
      return [h.away ? 'Got away safely!' : "Can't get away!"];
    case Thrown():
      return [
        if (h.kept)
          'Got it! ${b.monster(h.side).name} was caught!'
        else
          switch (h.shakes) {
            0 => 'The ball missed it!',
            1 => 'It broke right out!',
            2 => 'It looked caught, and then it broke out!',
            _ => 'So close! It broke out!',
          },
      ];
    case Given():
      return ['Used the ${h.item.name}.'];
    case Treated():
      return [h.said];
    case Sent(dragged: true):
      return ['${h.out.name} was dragged out!'];
    case Sent() when h.side == Side.theirs:
      return ['${b.against} sends out ${h.out.name}!'];
    case Sent():
      return [
        if (h.back.up) 'Come back, ${h.back.name}!',
        'Go, ${h.out.name}!',
      ];
    case Learnt():
      return ['${h.monster.name} gained ${h.by} experience!'];
    case Rose():
      return ['${h.monster.name} grew to level ${h.level}!'];
    case Notes():
      return [_note(h, who)];
    case Knows():
      return [
        if (h.instead case final Move old?)
          '${h.monster.name} forgot ${old.name}...',
        '${h.monster.name} learned ${h.move.name}!',
      ];
  }
}

/// In the middle of a line.
String _mid(String who) =>
    who.startsWith('The ') ? 't${who.substring(1)}' : who;

String _note(Notes h, String who) {
  final it = _mid(who), move = h.move?.name, item = h.item?.name;
  final side = h.side == Side.mine ? 'your' : 'the other';
  return switch (h.what) {
    Note.confused => '$who is confused!',
    Note.stillConfused => '$who is confused...',
    Note.clear => '$who came to its senses!',
    Note.seeded => 'Something took root in $it!',
    Note.bound => '$who was caught in $move!',
    Note.letGo => '$who got out of $move!',
    Note.startled => '$who was startled!',
    Note.readies => '$who ${h.move!.charges}',
    Note.rests => '$who has to rest!',
    Note.guards => '$who braced itself!',
    Note.guarded => 'Nothing got through to $it!',
    Note.walls => 'A glass wall stands on $side side!',
    Note.veils => 'A veil of light hangs on $side side!',
    Note.wallGone => 'The glass wall on $side side is gone.',
    Note.veilGone => 'The veil of light on $side side is gone.',
    Note.sun => 'The sun came down hard!',
    Note.rain => 'It began to rain!',
    Note.sand => 'The air filled with grit!',
    Note.sunGoesOn => 'The sun beats down.',
    Note.rainGoesOn => 'The rain goes on.',
    Note.sandGoesOn => 'The grit goes on flying.',
    Note.weatherGone => 'The sky is as it was.',
    Note.aims => '$who took aim!',
    Note.clears => 'Every number is back to where it was!',
    Note.again => '$who has to do it again!',
    Note.againOver => '$who can do as it likes again.',
    Note.forbidden => "$who can't use $move!",
    Note.allowed => '$who remembers its move again.',
    Note.charmed => '$who is in love!',
    Note.charmHolds => '$who does not have the heart!',
    Note.double => '$who made a double of itself!',
    Note.doubleTook => 'The double took it for $it!',
    Note.doubleGone =>
      "${who.endsWith('s') ? "$who'" : "$who's"} double is gone!",
    Note.thorns => 'Thorns lie on $side side!',
    Note.pinned => "$who can't leave now!",
    Note.cures => 'A clear sound! Nothing ails them now.',
    Note.allIn => '$who gave half its health to be as strong as can be!',
    Note.sleeps => '$who lay down to sleep it off!',
    Note.hits => 'Hit ${h.n} times!',
    Note.clings => '$who held on, thanks to its $item!',
    Note.hurries => '$who went first, thanks to its $item!',
    Note.ate => '$who used up its $item!',
    Note.mends => '$who feels better for its $item.',
    Note.badly => 'It is a bad poison!',
    Note.noEscape => "It won't let you go!",
  };
}
