# What the exports lack or get wrong (for the creator session)

Found by the racing game while reading the exports. The game never edits the
creators: these are fixed at the root there. Newest first.

## 2026-12-23
1. **Every car has the same engine.** `gameData.engine` is `powerClass: economy`,
   `powerKw: 37` in all 9 stock cars, so power tells no car apart. Kei Truck / Kei Van
   and Roadster / Gullwing Coupe drive nearly alike because of it.
2. **Bridge parapets have no collision line.** `extras.roads[].bridges[]` gives
   `deck.parapet: 0.9` but no points and no deck width (guardrails and track barriers
   have `points`). Example: `interchange.glb`, road `cross`, bridge `cross_0`. The game
   reads the concrete mesh instead.
3. **The road is cut away under painted lines, and EXPORTS.md "Streets" does not say
   so.** Example: `town_streets.glb`, street `north`, x 0.19 to 0.31 along its middle
   line. A reader that takes only `street: surface` nodes as road gets holes.
4. **A lane's first and last points lie on the area's edge and count as `full`.**
   Example: `town_streets.glb`, lane `south_b0`, first point z = 49.75: a car put there
   hangs off the area.
5. **Street meshes are heavy.** `road_network.glb` `street_ground_phAsphaltGrey` has
   50,794 triangles; `interchange.glb`'s has 44,892, about 13,000 of them with no area.
   Areas are 10-12 MB, about 1.6 MB of it pictures.
6. **Buildings and solid objects have no simple collision shape** (one `rect` a
   building). The game takes walls from the meshes: 4,292 pieces in Town streets.
7. **A lit brake lamp hardly looks brighter than an unlit one.** The lit nodes work and
   are shown (`light.tail.right` hidden, `light.tail.right.lit` shown), but in the
   material `car lit`'s picture the red only turns to a paler pink, so from behind the
   car braking is hard to see. All 9 cars; example `car_keiVan.glb`. Reverse lamps
   (`light.tail.*.rev.lit`) read well.
8. **Two streets of different asphalt meet in a stepped, patchwork edge.** Example:
   `interchange.glb`, nodes `street_ground_phAsphalt` and `street_ground_phAsphaltGrey`,
   where the slip roads (`nb_off`, `nb_on`, `sb_off`, `sb_on`) join `cross`, about
   x = -21 and 21, z = -3 to 3: the border goes in half-metre squares.
9. **Track guardrails: gaps at the joints on curves.** `track_circuit.glb`, node
   `track_circuit_barriers_tex_worn`: each length of rail is set out square to its own
   direction, so on a curve neighbours do not share corners (2 to 5 mm apart, e.g. at
   x 25.172, z 25.794 / 25.798) and what is behind shows through as thin lines, the red
   kerb for one.
10. **Large L-shaped flecks on the backs of guardrails.** The picture `tex:worn` is 32 px
    and is drawn big on the flat back of the rail, so its few specks read as repeated
    L shapes. Same file and node.
11. **Track chevron boards point away from the curve.** `track_circuit.glb`, in node
    `track_circuit_barriers_tex_worn`: from the start the track runs to -Z and turns
    right (toward +X), and the boards on its outside point left. By `_chevron` in
    room_kit's `track_build.dart` it is so on every curve: it takes the driver's right to
    be the board's left side, but its `across` already points to the driver's right.
12. **A fifth to a third of the triangles have no area,** in the street and terrain
    meshes: Town streets 16,417 of 97,277, Interchange 32,951 of 101,176, Road network
    23,964 of 116,587. The game drops them when it loads; the files carry them.
13. **The Kei Truck's bed is close over its rear tyres.** `car_keiTruck.glb`: a rear wheel
    rising more than about 11 cm comes through the bed's floor. The game draws no wheel
    higher than 10.5 cm for that.
14. **`trail_smoke.png` is one row 4,608 pixels wide** (32 frames of 144). Graphics chips
    are only sure to take pictures up to 4,096; most phones take 8,192 or more, an old one
    may not show it. Two rows (the sidecar has `rows`) would do. The other tyre smoke
    sheets are 3,072 or less.
15. **Soft pictures come out grey on see-through surfaces** (engine3d, not an export):
    `Clear` multiplies a texture's colour by its alpha again, though decoded pictures are
    already so, and thin white smoke draws dark. The game gives the smoke its colours
    undimmed (`lib/src/scene/tyre_smoke.dart`, `_straight`).
16. **A stick's dead zone on the PC is a quarter of its way** (pad_input, not an export):
    `PadAxes.stick` drops the first 24% and cannot be told otherwise, so half a stick
    arrives as a third. On Android the game reads the stick itself, with 13%.
