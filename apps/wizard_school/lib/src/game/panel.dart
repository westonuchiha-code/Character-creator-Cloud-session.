/// A window with buttons over the place: paused, or the grade. What it
/// says and which button is chosen; drawn by the Hud.
library;

import 'input.dart';

enum PanelKind { paused, graded }

enum Choice { goOn, again }

class Panel {
  Panel.paused()
    : kind = PanelKind.paused,
      choices = const [Choice.goOn, Choice.again];
  Panel.graded() : kind = PanelKind.graded, choices = const [Choice.again];

  final PanelKind kind;
  final List<Choice> choices;
  int chosen = 0;

  /// How long it has been up. It hears nothing at first, so a jump held
  /// or pressed on the way in chooses nothing.
  double age = 0;
  bool get hears => age >= (kind == PanelKind.graded ? 1.4 : 0.1);
  bool _up = true, _down = true, _press = true;

  static const words = {Choice.goOn: 'Go on', Choice.again: 'Start again'};

  /// What is chosen now, or null.
  Choice? advance(double dt, Asked a, void Function(String sound) play) {
    age += dt;
    final up = a.y > 0.5, down = a.y < -0.5, press = a.jump || a.talk;
    final way = (down && !_down ? 1 : 0) - (up && !_up ? 1 : 0);
    final now = press && !_press;
    _up = up;
    _down = down;
    _press = press;
    if (!hears) return null;
    if (way != 0 && choices.length > 1) {
      chosen = (chosen + way) % choices.length;
      play('ui_move');
    }
    if (!now) return null;
    play('ui_confirm');
    return choices[chosen];
  }
}
