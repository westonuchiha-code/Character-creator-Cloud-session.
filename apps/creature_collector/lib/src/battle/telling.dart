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
      return [h.status == Status.frozen ? '$who thawed!' : '$who woke up!'];
    case Fainted():
      return ['$who fainted!'];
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
      return [h.item.did(h.monster, h.by, h.rid)];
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
