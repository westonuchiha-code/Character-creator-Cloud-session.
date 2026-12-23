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
