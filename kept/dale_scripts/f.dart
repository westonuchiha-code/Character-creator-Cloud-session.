import 'package:font_kit/font_kit.dart';
void main(){ for (final i in allFonts){ final f=i.build(); print('${i.id} cell ${f.cellHeight} ascent ${f.ascent}'); } }
