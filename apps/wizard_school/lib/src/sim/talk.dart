/// Someone talking: lines that appear letter by letter, moved on by a
/// press.
library;

class Line {
  const Line(this.text, {this.move = 'talkCalm'});
  final String text;

  /// What the speaker does while saying it.
  final String move;
}

class Talk {
  Talk(this.lines) : assert(lines.isNotEmpty);
  final List<Line> lines;

  /// Letters a second.
  static const pace = 38.0;

  int at = 0;
  double _shown = 0;
  bool done = false;

  Line get line => lines[at];
  int get shown => _shown.floor().clamp(0, line.text.length);
  bool get whole => shown >= line.text.length;

  /// [dt] seconds on; calls [letter] for each letter to be heard (every
  /// third, spaces and stops left out).
  void advance(double dt, void Function() letter) {
    final from = shown;
    _shown += dt * pace;
    for (var i = from; i < shown; i++) {
      if (i % 3 == 0 && !' .,!?\''.contains(line.text[i])) letter();
    }
  }

  /// The button: the rest of the line at once, or the next one.
  void press() {
    if (!whole) {
      _shown = line.text.length.toDouble();
    } else if (at + 1 < lines.length) {
      at++;
      _shown = 0;
    } else {
      done = true;
    }
  }
}
