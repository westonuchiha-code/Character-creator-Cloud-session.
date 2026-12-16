// The kit's themes: one set of colour ramps each, so the same windows,
// arrows and buttons suit very different games.
import 'package:pixel_kit/pixel_kit.dart';

/// Colour ramps of one theme (ARGB). Ramps run dark to light.
class UiTheme {
  const UiTheme({
    required this.id,
    required this.name,
    required this.ink,
    required this.frame,
    required this.panel,
    required this.panelLine,
    required this.accent,
    required this.label,
    required this.grey,
  });

  /// File-name id (`ps1`, `clean`...) and the name people see.
  final String id, name;

  /// The darkest colour: outlines.
  final int ink;

  /// Window borders and button rims: dark, mid, light, highlight.
  final List<int> frame;

  /// Window insides, top to bottom (may be see-through).
  final List<int> panel;

  /// The thin line just inside a window's border.
  final int panelLine;

  /// Cursors, arrows, selections and bar trims: dark, mid, light, highlight.
  final List<int> accent;

  /// Marks drawn on the theme's buttons and keys.
  final int label;

  /// Disabled things: dark, mid, light, highlight.
  final List<int> grey;

  /// Every colour the theme uses (its Pixel Forge palette).
  Palette get palette => Palette(
    'Game UI: $name',
    {ink, ...frame, ...panel, panelLine, ...accent, label, ...grey}.toList(),
  );
}

int _c(int hex) => 0xFF000000 | hex;
int _a(int alpha, int hex) => (alpha << 24) | hex;

/// Every theme, in the order the page shows them.
final uiThemes = <UiTheme>[
  // The classic late-'90s blue window with a silver bevel, gold cursor.
  UiTheme(
    id: 'ps1',
    name: 'PS1 Blue',
    ink: _c(0x080818),
    frame: [_c(0x4C4C66), _c(0x8E8EA8), _c(0xCFCFE0), _c(0xFFFFFF)],
    panel: [_c(0x2C46BE), _c(0x1C2C94), _c(0x0E1864)],
    panelLine: _c(0x08104E),
    accent: [_c(0x8A5600), _c(0xE0A020), _c(0xF8D858), _c(0xFFF8C8)],
    label: _c(0xFFFFFF),
    grey: [_c(0x2E2E36), _c(0x585866), _c(0x8A8A98), _c(0xB8B8C4)],
  ),
  // Modern and flat: smoked glass, a thin pale line, teal.
  UiTheme(
    id: 'clean',
    name: 'Clean Glass',
    ink: _c(0x0A0C10),
    frame: [_c(0x262B33), _c(0x66707C), _c(0xC4CCD6), _c(0xF4F8FC)],
    panel: [_a(0xE6, 0x20252D), _a(0xE6, 0x191D23), _a(0xE6, 0x121519)],
    panelLine: _c(0x38404A),
    accent: [_c(0x0C6A5E), _c(0x1EB8A2), _c(0x5EEAD4), _c(0xCCFFF6)],
    label: _c(0xF4F8FC),
    grey: [_c(0x2A2E34), _c(0x4E545C), _c(0x7A808A), _c(0xA4AAB2)],
  ),
  // Storybook fantasy: parchment in a carved wood frame, crimson.
  UiTheme(
    id: 'parchment',
    name: 'Parchment',
    ink: _c(0x2A1406),
    frame: [_c(0x5A3014), _c(0x8A5226), _c(0xC08040), _c(0xEAB872)],
    panel: [_c(0xF2E2BC), _c(0xE8D2A2), _c(0xD8BC88)],
    panelLine: _c(0xB89866),
    accent: [_c(0x640C18), _c(0xB0283A), _c(0xE0586A), _c(0xFFA6AE)],
    label: _c(0x3A1C0A),
    grey: [_c(0x4A4238), _c(0x7A7064), _c(0xA89E90), _c(0xD0C8BA)],
  ),
  // Arcade night: violet dark, hot magenta rim, a cyan inner line, lime.
  UiTheme(
    id: 'neon',
    name: 'Neon Arcade',
    ink: _c(0x0A0414),
    frame: [_c(0x6A1060), _c(0xD02A9A), _c(0xFF6AD0), _c(0xFFD4F4)],
    panel: [_c(0x26103F), _c(0x1A0A30), _c(0x100620)],
    panelLine: _c(0x2AD8F0),
    accent: [_c(0x2A7410), _c(0x6ADA20), _c(0xB8FF50), _c(0xF0FFC8)],
    label: _c(0xFFFFFF),
    grey: [_c(0x2A2234), _c(0x4E4458), _c(0x7A7086), _c(0xA69CB2)],
  ),
  // Sweet and bright: strawberry milk, mint rim, tangerine, plum ink.
  UiTheme(
    id: 'candy',
    name: 'Candy Pop',
    ink: _c(0x3A1E4A),
    frame: [_c(0x24806E), _c(0x44BE9E), _c(0x8EE8C6), _c(0xE2FFF2)],
    panel: [_c(0xFFF4F8), _c(0xFFE4EF), _c(0xFFD0E4)],
    panelLine: _c(0xF0ACC8),
    accent: [_c(0xA8381A), _c(0xFF7A30), _c(0xFFB070), _c(0xFFEAD0)],
    label: _c(0x3A1E4A),
    grey: [_c(0x5A5060), _c(0x8A8090), _c(0xB4AABA), _c(0xDCD4E0)],
  ),
  // Dark steel plates and glowing embers.
  UiTheme(
    id: 'iron',
    name: 'Iron & Ember',
    ink: _c(0x0C0C0E),
    frame: [_c(0x34383E), _c(0x5E646E), _c(0x9AA2AE), _c(0xD6DCE4)],
    panel: [_c(0x2E3034), _c(0x242629), _c(0x1A1B1E)],
    panelLine: _c(0x101113),
    accent: [_c(0x7A1E04), _c(0xE0501A), _c(0xFF9A3A), _c(0xFFE2A4)],
    label: _c(0xE8ECF0),
    grey: [_c(0x24262A), _c(0x44474C), _c(0x6E7178), _c(0x9A9DA4)],
  ),
];

UiTheme uiThemeById(String id) => uiThemes.firstWhere((t) => t.id == id);
