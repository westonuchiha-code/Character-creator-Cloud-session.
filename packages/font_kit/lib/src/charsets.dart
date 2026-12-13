/// Character sets the fonts declare (each font's description says which it
/// covers; the tests check the declared sets are complete).
library;

/// Printable ASCII, space to tilde.
final String asciiChars = String.fromCharCodes([
  for (var c = 0x20; c <= 0x7E; c++) c,
]);

/// Latin-1's letters and signs (U+00A1 to U+00FF, without the fractions
/// U+00BC-00BE and the soft hyphen), plus the no-break space.
final String latin1Chars = String.fromCharCodes([
  0xA0,
  for (var c = 0xA1; c <= 0xFF; c++)
    if (c != 0xAD && c != 0xBC && c != 0xBD && c != 0xBE) c,
]);

/// Dashes, quotes and the other general punctuation the Latin fonts draw.
const generalPunctuation = '—–‘’“”‚„‹›…•€';

const hiraganaChars =
    'あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわゐゑをん'
    'がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽゔぁぃぅぇぉっゃゅょゎ';

const katakanaChars =
    'アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヰヱヲン'
    'ガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポヴァィゥェォッャュョヮヵヶー';

const japanesePunctuation = '、。「」『』・～！？';

/// Box drawing: single and double lines, and the mixed corners and crosses.
const boxChars = '─│┌┐└┘├┤┬┴┼═║╔╗╚╝╠╣╦╩╬╒╓╕╖╘╙╛╜╞╟╡╢╤╥╧╨╪╫';

/// Shades and blocks.
const blockChars = '░▒▓█▀▄▌▐■';
