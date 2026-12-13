import 'dialog/dialog_font.dart';
import 'font.dart';
import 'runes/runes_font.dart';
import 'small/small_font.dart';
import 'terminal/terminal_font.dart';
import 'arcade/arcade_font.dart';
import 'blackletter/blackletter_font.dart';
import 'comic/comic_font.dart';
import 'handwriting/handwriting_font.dart';

/// One of the library's fonts: an [id] for files and settings, its [name],
/// and a builder (building takes a moment, so keep the result).
class FontInfo {
  const FontInfo(this.id, this.name, this.build, {this.hasKana = false});
  final String id, name;
  final PixelFont Function() build;
  final bool hasKana;
}

/// Every font in the library.
final List<FontInfo> allFonts = [
  FontInfo('dialog', 'Dialog', buildDialogFont, hasKana: true),
  FontInfo('small', 'Small', buildSmallFont),
  FontInfo('arcade', 'Arcade', buildArcadeFont, hasKana: true),
  FontInfo('terminal', 'Terminal', buildTerminalFont, hasKana: true),
  FontInfo('blackletter', 'Blackletter', buildBlackletterFont),
  FontInfo('handwriting', 'Handwriting', buildHandwritingFont, hasKana: true),
  FontInfo('comic', 'Comic', buildComicFont, hasKana: true),
  FontInfo('runes', 'Runes', buildRunesFont),
];

FontInfo? fontInfoById(String id) {
  for (final f in allFonts) {
    if (f.id == id) return f;
  }
  return null;
}

/// Builds the font with this [id] (null if there is none).
PixelFont? buildFontById(String id) => fontInfoById(id)?.build();
