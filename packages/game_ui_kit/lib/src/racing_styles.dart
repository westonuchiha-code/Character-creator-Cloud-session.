// The racing HUD's styles. A style is a whole visual language (its own
// lettering, line weight, plates or none, glow, glass, dials or bars),
// not a colour theme: two racing games made with different styles look
// like different games. Every style gives the same kinds of pieces with
// the same kind of game data, so a game may also take pieces from
// several styles for one screen.
//
// `retro` is racing_hud.dart's pixel art (pieces `race_<piece>_<theme>`
// in every theme of [racingThemes], drawn for a 240-line screen). The
// others are drawn smooth for a 720-line screen in their own colours
// (pieces `<style>_<kind>`, see hud_smooth.dart).
import 'hud_style_dash.dart';
import 'hud_style_arcade.dart';
import 'hud_style_minimal.dart';
import 'hud_style_glass.dart';
import 'hud_style_lcd.dart';
import 'hud_style_neon.dart';
import 'hud_style_sim.dart';
import 'hud_style_sport.dart';
import 'hud_style_tv.dart';
import 'piece.dart';
import 'racing_hud.dart';
import 'touch_controls.dart';
import 'touch_layout.dart';

/// The kinds of piece every style has, with what each tells the player.
const hudKinds = <String, String>{
  'digits_big': 'Big digits',
  'digits': 'Digits',
  'text': 'Small letters and digits',
  'speedo': 'Speed on a gauge',
  'tacho': 'Revs on a gauge',
  'speed_digital': 'Speed as a number',
  'gear': 'Gear',
  'rev_lights': 'Shift lights',
  'position': 'Race position',
  'ordinal': 'ST, ND, RD, TH',
  'leaderboard_row': 'A row of the running order: place, name, gap',
  'lap': 'Lap counter',
  'time': 'Race, best, lap, last lap, gap and sector times',
  'lap_row': 'A row of a list of lap times',
  'sector': 'Sector marks',
  'stat': 'Progress %, distance, time left, drift score, drift distance',
  'progress': 'Progress through the race as a bar',
  'boost': 'Boost or nitro',
  'fuel': 'Fuel',
  'temp': 'Engine temperature',
  'damage': 'Car damage',
  'map_flat': 'Map from above',
  'map_tilted': 'Tilted map that turns with the car',
  'map_outline': 'The course as an outline',
  'map_line': 'The course as a line',
  'map_player': 'The player on a map',
  'map_rival': 'A rival on a map',
  'map_checkpoint': 'Checkpoints on a map',
  'countdown': '3, 2, 1, GO',
  'start_lights': 'Start lights',
  'wrong_way': 'Wrong way',
  'final_lap': 'Final lap',
  'finish': 'Finish',
  'popup_money': 'Money earned',
  'popup_rep': 'Reputation or heat gained',
  'objective': 'A line of the objectives',
  // On a phone (touch_controls.dart).
  'touch_steer': 'Touch: steering pad',
  'touch_steer_knob': 'Touch: the knob on the steering pad',
  'touch_gas': 'Touch: gas',
  'touch_brake': 'Touch: brake and reverse',
  'touch_drift': 'Touch: drift',
  'touch_boost': 'Touch: boost',
  'touch_reset': 'Touch: back on the road',
  'touch_change_car': 'Touch: change car',
  'touch_pause': 'Touch: pause',
  'touch_stick': 'Touch: thumb stick, its base',
  'touch_stick_knob': 'Touch: thumb stick, its knob',
  'touch_button_big': 'Touch: a blank button, big',
  'touch_button_small': 'Touch: a blank button, small',
  'touch_jump': 'Touch: jump',
  'touch_attack': 'Touch: attack',
  'touch_use': 'Touch: use',
  'touch_talk': 'Touch: talk',
  'touch_cast': 'Touch: cast a spell',
  'touch_shoot': 'Touch: shoot',
  'touch_aim': 'Touch: aim',
  'touch_reload': 'Touch: reload',
  'touch_throw': 'Touch: throw',
  'touch_guard': 'Touch: block, guard',
  'touch_dodge': 'Touch: dodge, roll',
  'touch_item': 'Touch: use an item',
  'touch_swap': 'Touch: swap weapon, spell or character',
  'touch_crouch': 'Touch: crouch, slide',
  'touch_map': 'Touch: map',
};

/// One look of the racing HUD.
abstract class HudStyle {
  String get id;
  String get name;

  /// One line for people.
  String get about;

  /// The height of the screen its pieces are drawn for.
  int get designHeight => 240;

  /// The colour themes it comes in (`own`: its own colours only).
  List<String> get themes;

  /// The id of this style's piece of [kind] (see [hudKinds]).
  String pieceId(String kind);

  /// More pieces that go with [kind] in this style.
  List<String> also(String kind) => const [];

  /// Something a game must know about [kind] in this style.
  String? note(String kind) => null;

  /// The pieces only this style brings (the smooth styles: all of
  /// theirs).
  List<UiPiece> pieces();

  /// Where this style means its pieces to sit on a screen: lines of
  /// `kind`, `id`, `anchor` (the piece's own point put on the screen's
  /// same point: `topLeft`, `top`, `topRight`, `left`, `centre`,
  /// `right`, `bottomLeft`, `bottom`, `bottomRight`), `offset` in dots
  /// of [designHeight], `scale`, `opacity`, `show`, and maybe `frame`
  /// and `rows`. A game may change any of them.
  List<Map<String, Object?>> layout();
}

Map<String, Object?> _at(
  String kind,
  String id,
  String anchor,
  int dx,
  int dy, {
  String? frame,
  int? rows,
}) => {
  'kind': kind,
  'id': id,
  'anchor': anchor,
  'offset': [dx, dy],
  'scale': 1.0,
  'opacity': 1.0,
  'show': true,
  'frame': ?frame,
  'rows': ?rows,
};

/// The pixel look: leaning sticker plates and block letters.
class RetroStyle extends HudStyle {
  @override
  String get id => 'retro';
  @override
  String get name => 'Retro Pixel';
  @override
  String get about =>
      'Pixel art: leaning plates with colour tabs, block numerals, '
      'cut-out edges';
  @override
  List<String> get themes => [for (final t in racingThemes) t.id];

  static const _ids = <String, String>{
    'digits_big': 'digits_race_big',
    'digits': 'digits_race',
    'text': 'digits_race_small',
    'speedo': 'race_speedo_dial',
    'tacho': 'race_tacho_dial',
    'gear': 'race_gear_box',
    'lap': 'race_lap_counter',
    'time': 'race_time_plate',
    'boost': 'race_boost_meter',
    'map_flat': 'race_minimap',
    'finish': 'race_finish_banner',
    'ordinal': 'race_position',
    'countdown': 'race_countdown_3',
  };
  static const _more = <String, List<String>>{
    'countdown': ['race_countdown_2', 'race_countdown_1', 'race_countdown_go'],
    'boost': ['race_boost_burn', 'race_boost_ready', 'race_boost_pip'],
    'speedo': ['race_needle', 'race_needle_steps'],
    'tacho': ['race_needle', 'race_needle_steps'],
  };
  @override
  List<String> also(String kind) => _more[kind] ?? const [];
  @override
  String? note(String kind) => switch (kind) {
    'text' =>
      'Digits and signs only: names and words are written with font_kit\'s '
          'pixel fonts (the slot names one).',
    'ordinal' => 'The place and its ending are one picture a place.',
    'popup_money' || 'popup_rep' => 'A frame a kind; the amount in digits.',
    _ => null,
  };

  @override
  String pieceId(String kind) => _ids[kind] ?? 'race_$kind';
  @override
  List<UiPiece> pieces() => const [];
  @override
  List<Map<String, Object?>> layout() => [
    for (final (k, a, x, y, f) in const [
      ('position', 'topLeft', 5, 4, null),
      ('lap', 'topRight', -5, 5, null),
      ('time', 'topRight', -5, 27, 'time'),
      ('lap_row', 'topRight', -5, 51, null),
      ('map_flat', 'bottomLeft', 4, -3, 'round'),
      ('tacho', 'bottomRight', -3, -3, null),
      ('speed_digital', 'bottomRight', -59, -4, 'kmh'),
      ('boost', 'bottomRight', -63, -36, null),
    ])
      _at(k, pieceId(k), a, x, y, frame: f),
  ];
}

/// Every style; a game picks one, or takes pieces from several.
final racingStyles = <HudStyle>[
  SimStyle(),
  DashStyle(),
  NeonStyle(),
  GlassStyle(),
  MinimalStyle(),
  ArcadeStyle(),
  RetroStyle(),
  TvStyle(),
  SportStyle(),
  LcdStyle(),
];

HudStyle racingStyleById(String id) =>
    racingStyles.firstWhere((s) => s.id == id);

List<UiPiece>? _smooth;

/// The pieces of the smooth styles, built once.
List<UiPiece> racingSmoothPieces() =>
    _smooth ??= [for (final s in racingStyles) ...s.pieces()];

/// The index a game reads first: racing_hud.json.
Map<String, Object?> racingHudIndex() => {
  'format': 'racing-hud/2',
  'about':
      'The racing HUD: ten styles, each with the same kinds of piece. '
      'Pick one style, or take pieces from several: every piece has a '
      '<name>.png and a <name>.ui.json that says how a game fills it.',
  'kinds': hudKinds,
  'themes': [
    for (final t in racingThemes) {'id': t.id, 'name': t.name},
  ],
  'placing': {
    'anchor':
        'The named point of the piece is put on the same point of the '
        'screen, then moved by "offset".',
    'units':
        'Offsets and sizes are dots of the style\'s "designHeight". '
        'On another screen multiply both by screen height / '
        'designHeight (whole numbers for the pixel style).',
    'mixing':
        'A piece of another style goes on the same way: its own '
        'designHeight gives its scale.',
    'perPiece':
        'A game may change "offset", "scale", "opacity" (0 to 1) and '
        '"show" of every line of a layout, and leave any piece out.',
    'touch':
        'Lines with "touch" are for a phone and hidden: on a touch screen '
        'show those of the "set" the game needs ("racing" or "action") and '
        'of "any", but the "spare" ones only when the game has a use for '
        'them, and put every line that has "withTouch" there instead, so no '
        'thumb and no car in the middle is covered. On a screen narrower '
        'than $touchScreenWide points for its $touchScreenHigh high (down to '
        '$touchNarrowWide: a handheld, a tablet) use "withTouchNarrow" of '
        'every line, the controls too. "thumb" is the side they lie on '
        '(mirror anchor and offset for a left-handed player).',
  },
  'styles': [
    for (final s in racingStyles)
      {
        'id': s.id,
        'name': s.name,
        'about': s.about,
        'designHeight': s.designHeight,
        'themes': s.themes,
        'file': s.themes.length == 1
            ? '<id>.png'
            : '<id>_<theme>.png, or <id>.png for pieces in their own '
                  'colours (see each .ui.json)',
        'pieces': {
          for (final k in hudKinds.keys)
            k: {
              'id': s.pieceId(k),
              if (s.also(k).isNotEmpty) 'also': s.also(k),
              'note': ?s.note(k),
            },
        },
        'layout': racingLayout(s),
      },
  ],
};
