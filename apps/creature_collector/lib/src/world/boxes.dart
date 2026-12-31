/// What stands in the text box: things said, a choice, the clock being
/// set. Pure Dart.
library;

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
  Choosing(this.question, this.choices, this.then, {this.chosen = 0});
  final String question;
  final List<String> choices;
  final void Function(int) then;
  int chosen;

  void move(int by) => chosen = (chosen + by) % choices.length;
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
