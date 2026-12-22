// The Pose page's poses are in the export's `clipSet.poses`: every pose,
// its clip and its time, and the clip is in the file when the set holds it.
import 'package:character_creator/src/moves/gear_moves.dart' show Loadout;
import 'package:character_creator/src/moves/moves.dart' show moveById;
import 'package:character_creator/src/moves_picker.dart';
import 'package:character_creator/src/pose_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every pose of the Pose page is exported with its clip and time', () {
    for (final all in [false, true]) {
      final poses = glbPoses(all: all, loadout: Loadout.unarmed);
      expect(poses, hasLength(portraitPoses.length));
      for (final (i, p) in portraitPoses.indexed) {
        expect(poses[i]['id'], p.id);
        expect(poses[i]['clip'], p.move);
        expect(poses[i]['at'], p.at);
        expect(moveById(p.move), isNotNull, reason: p.id);
      }
    }
    // The every-move set holds every pose's clip.
    expect(
      glbPoses(
        all: true,
        loadout: Loadout.unarmed,
      ).every((p) => p['inFile'] == true),
      isTrue,
    );
    // The game's set holds the basics.
    final game = {for (final p in glbPoses(all: false)) p['id']: p['inFile']};
    expect(game['stand'], isNotNull);
  });
}
