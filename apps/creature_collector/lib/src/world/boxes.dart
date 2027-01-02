/// What stands in the text box: things said, a choice, the clock being
/// set. Pure Dart.
library;

import '../battle/monsters.dart' show Monster;

sealed class Box {}

/// Pages of words, letter by letter, one after the other.
class Saying extends Box {
  Saying(this.pages, {this.then}) : assert(pages.isNotEmpty);
  final List<String> pages;

  /// What follows (null: the box closes).
  final void Function()? then;

  /// Letters a second.
  static const pace = 45.0;

  int at = 0;
  double _shown = 0;

  String get page => pages[at];
  int get shown => _shown.floor().clamp(0, page.length);
  bool get whole => shown >= page.length;

  void advance(double dt) => _shown += dt * pace;

  /// The button: the whole page at once, or the next. True: said out.
  bool press() {
    if (!whole) {
      _shown = page.length.toDouble();
      return false;
    }
    if (at + 1 == pages.length) return true;
    at++;
    _shown = 0;
    return false;
  }
}

class Choosing extends Box {
  Choosing(
    this.question,
    this.choices,
    this.then, {
    this.chosen = 0,
    this.back,
  });
  final String question;
  final List<String> choices;
  final void Function(int) then;

  /// The button back (null: it has to be answered).
  final void Function()? back;
  int chosen;

  void move(int by) => chosen = (chosen + by) % choices.length;
}

/// One row of a list: what, and how much of it; [dull]: of no use now.
typedef Entry = ({String what, String much, bool dull});

/// A longer list to pick from, and what is told of the row the hand is on.
class Listing extends Choosing {
  Listing(
    this.rows,
    this.tells,
    void Function(int) then, {
    super.chosen,
    super.back,
    this.things = const [],
  }) : super('', [for (final r in rows) r.what], then);
  final List<Entry> rows;
  final String Function(int) tells;

  /// The thing in each row, by its name in the bag, for its picture (none:
  /// no pictures; null: not in that row).
  final List<String?> things;
}

/// Something on a screen of its own: a [kind] of monster, and boxes over and
/// under it.
sealed class Paged extends Box {
  String get kind;

  /// What is drawn of it: its kind, or one of yours in its own colours.
  String get looks => kind;

  /// Lines in the box under it.
  int get under => 3;
}

/// One of yours, looked at: its numbers, then its moves.
class Looking extends Paged {
  Looking(this.monster, this.then);
  final Monster monster;
  final void Function() then;

  /// Whether it is its moves that are shown.
  bool moves = false;
  @override
  String get kind => monster.kindId;
  @override
  String get looks => monster.looks;
  @override
  int get under => 4;
}

/// A page of the journal: one [kind] ([whole]: all that is known of it).
class Reading extends Paged {
  Reading(this.kind, {required this.whole, required this.then});
  @override
  final String kind;
  final bool whole;
  final void Function() then;
}

/// How many: up and down, 1 to [most] and round again.
class Counting extends Box {
  Counting(this.question, this.most, this.then, {this.back});
  final String question;
  final int most;
  final void Function(int) then;
  final void Function()? back;
  int n = 1;

  void move(int by) => n = (n - 1 + by) % most + 1;
}

/// A name put together letter by letter.
class Spelling extends Box {
  Spelling(this.question, this.then);
  final String question;
  final void Function(String) then;

  static const across = 10, longest = 7;
  static const _letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ-'. ";

  /// Under the letters: small or capital ones, one back, done.
  static const shift = 30, erase = 31, finish = 32, count = 33;

  String name = '';
  bool small = false;
  int chosen = 0;

  String letter(int i) => small ? _letters[i].toLowerCase() : _letters[i];

  void move(int right, int down) {
    if (chosen >= shift) {
      if (down < 0) {
        chosen = 20 + const [1, 5, 9][chosen - shift];
      } else if (down > 0) {
        chosen = const [1, 5, 9][chosen - shift];
      } else {
        chosen = shift + (chosen - shift + right) % 3;
      }
      return;
    }
    final col = (chosen % across + right) % across;
    final row = chosen ~/ across + down;
    chosen = row == 3 || row < 0
        ? shift + (col < 3 ? 0 : (col < 7 ? 1 : 2))
        : row * across + col;
  }

  void back() {
    if (name.isNotEmpty) name = name.substring(0, name.length - 1);
    if (name.isEmpty) small = false;
  }

  /// The button. True: the name is done.
  bool press() {
    switch (chosen) {
      case shift:
        small = !small;
      case erase:
        back();
      case finish:
        return name.trim().isNotEmpty;
      default:
        if (name.length == longest) {
          chosen = finish;
          return false;
        }
        name += letter(chosen);
        // (After the first letter small ones, as names are written.)
        if (name.length == 1) small = true;
        if (name.length == longest) chosen = finish;
    }
    return false;
  }
}

/// The hour, then the minutes, up and down.
class SettingClock extends Box {
  SettingClock(this.hour, this.minute, this.then);
  int hour, minute;
  final void Function(int hour, int minute) then;

  /// Whether it is the minutes' turn.
  bool minutes = false;

  void move(int by) {
    if (minutes) {
      minute = (minute + by) % 60;
    } else {
      hour = (hour + by) % 24;
    }
  }
}

/// What the player asks for in one step: pushed to the right and to the
/// front of the picture; [use], [up], [down] and [back] only as they are
/// pressed, [run] while held.
class Wish {
  const Wish({
    this.x = 0,
    this.z = 0,
    this.run = false,
    this.use = false,
    this.back = false,
    this.menu = false,
    this.up = false,
    this.down = false,
    this.left = false,
    this.right = false,
  });
  final double x, z;
  final bool run, use, back, menu, up, down, left, right;
}

/// Whoever asks the player things.
mixin Asks {
  /// What is said or asked now (null: nothing).
  Box? box;

  /// What the player's buttons do to what is asked, [b].
  void answer(Box b, double dt, Wish w) {
    switch (b) {
      case Saying():
        b.advance(dt);
        if ((w.use || w.back) && b.press()) _shut(b, b.then);
      case Choosing():
        if (w.up) b.move(-1);
        if (w.down) b.move(1);
        if (w.use) {
          _shut(b, () => b.then(b.chosen));
        } else if (w.back && b.back != null) {
          _shut(b, b.back);
        }
      case Reading():
        if (w.use || w.back) _shut(b, b.then);
      case Looking():
        if (w.back || w.use && b.moves) {
          _shut(b, b.then);
        } else if (w.use) {
          b.moves = true;
        }
      case Counting():
        if (w.up) b.move(1);
        if (w.down) b.move(-1);
        if (w.use) {
          _shut(b, () => b.then(b.n));
        } else if (w.back) {
          _shut(b, b.back);
        }
      case Spelling():
        if (w.up || w.down) b.move(0, w.down ? 1 : -1);
        if (w.left || w.right) b.move(w.right ? 1 : -1, 0);
        if (w.back) b.back();
        if (w.use && b.press()) _shut(b, () => b.then(b.name.trim()));
      case SettingClock():
        if (w.up) b.move(1);
        if (w.down) b.move(-1);
        if (w.back) {
          b.minutes = false;
        } else if (w.use) {
          if (b.minutes) {
            _shut(b, () => b.then(b.hour, b.minute));
          } else {
            b.minutes = true;
          }
        }
    }
  }

  /// [b] is over: gone, unless what follows puts up another.
  void _shut(Box b, void Function()? then) {
    box = null;
    then?.call();
  }
}
