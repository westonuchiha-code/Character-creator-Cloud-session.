import 'character_rows.dart';

void main() => walkCharacters(
  (c) => !const {'body', 'face', 'hair', 'clothes', 'outfits'}.contains(c),
);
