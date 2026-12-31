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
