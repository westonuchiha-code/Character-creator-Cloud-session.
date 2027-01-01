p='tool/tall_windows_sheet_test.dart'; s=open(p).read()
s=s.replace("void main() {","""/// A narrow passage: the light reaches the far wall.
RoomDesign passage() => repairRoom(
  RoomDesign(
    name: 'Passage',
    width: 24,
    depth: 7,
    height: 6,
    floor: 'dgRuinFlags',
    walls: 'dgRuinCourses',
    openings: [
      for (var i = 0; i < 3; i++)
        _w(
          'p$i',
          'tallPointed',
          RoomWall.back,
          2 + i * 7,
          width: 4,
          tall: 4.4,
          sill: 1.2,
          glass: windowGlass[i + 1].$1,
          tint: windowTints[i + 2].$1,
          light: 0xFF9AB8FF,
        ),
      RoomOpening.of('door', openingStyle('plank'), RoomWall.front, 10),
    ],
  ),
);

void main() {""",1)
s=s.replace("await shot(5, lowRoom(light: null), Vector3(3.2, 2.9, 2.4), 0.95, -0.4);","await shot(5, passage(), Vector3(5, 2.6, -1.1), 2.1, -0.05);")
open(p,'w').write(s)
