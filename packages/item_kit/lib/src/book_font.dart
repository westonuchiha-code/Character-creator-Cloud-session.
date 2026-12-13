/// The pixel fonts a book's lettering may use (font_kit's), by id. A
/// font is added by listing it in [bookFonts]; designs keep its id in the
/// `bookFont` slot, whose options follow this list.
library;

import 'package:font_kit/font_kit.dart';

/// One font a book may be lettered in.
class BookFont {
  const BookFont(this.id, this.label, this.build);
  final String id, label;

  /// Makes the font (called once; the result is kept).
  final PixelFont Function() build;
}

/// The fonts, the first being the default: every font of font_kit's
/// library (`allFonts`, Dialog first).
final bookFonts = <BookFont>[
  for (final f in allFonts) BookFont(f.id, f.name, f.build),
];

final _built = <String, PixelFont>{};

/// The font [id] (the first font if there is none by that id).
PixelFont bookFontOf(String id) {
  final f = bookFonts.firstWhere(
    (b) => b.id == id,
    orElse: () => bookFonts.first,
  );
  return _built.putIfAbsent(f.id, f.build);
}
