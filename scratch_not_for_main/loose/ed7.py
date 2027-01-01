p='test/door_floor_test.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r("""        final own = d.buildings.first, p = BuildingPlan(own);
        final doors = [
          for (final o in buildingDoors(own))
            // (A stall's is its counter.)
            if (o.floor == 0 && own.ground != GroundFloor.stall) o,
        ];""","""        final own = d.buildings.first;
        final doors = [
          for (final piece in buildingPieces(own))
            if (!piece.onTop)
              for (final o in buildingDoors(piece.body))
                // (A stall's is its counter.)
                if (o.floor == 0 && piece.body.ground != GroundFloor.stall)
                  (piece.body, BuildingPlan(piece.body), o),
        ];""")
r("        for (final o in doors) {","        for (final (body, p, o) in doors) {")
r("""          final spots = [
            for (var k = 1; k < 8; k++)
              for (var z = o.z + 0.3; z > o.z - deep; z -= 0.02)
                (o.x + (k / 8 - 0.5) * o.width, z),
          ];""","""          // (An arch hut's door is 1 m wide in any front but glass.)
          final wide = body.form == BuildingForm.arch ? 1.0 : o.width;
          final spots = [
            for (var k = 1; k < 8; k++)
              for (var z = o.z + 0.3; z > o.z - deep; z -= 0.02)
                (o.x + (k / 8 - 0.5) * wide, z),
          ];""")
r("""              final x = o.x + (k / 8 - 0.5) * o.width;
              (double""","""              // (A shop's shutter, shut, is across its door.)
              if (!open && body.ground == GroundFloor.shop) break;
              final x = o.x + (k / 8 - 0.5) * wide;
              (double""")
s=s.replace("buildingToRoom(d, own, base,","buildingToRoom(d, body, base,").replace("own.form ==","body.form ==")
r("            if (spots.any((q) => _in(s['outline'] as List, q.$1, q.$2))) {","""            final (cx, _, cz) = buildingToRoom(d, body, 0, 0, 0, 0);
            final (ox, _, oz) = buildingToRoom(d, own, 0, 0, 0, 0);
            if (spots.any(
              (q) =>
                  _in(s['outline'] as List, q.$1 + cx - ox, q.$2 + cz - oz),
            )) {""")
open(p,'w').write(s)
