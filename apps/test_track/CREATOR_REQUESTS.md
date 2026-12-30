# What the racing game asks of the Room Creator (Dale to Duke, 2026-12-29)

The owner, verbatim: "This is why we're working with the main session so if there's
anything that the creator doesn't do that you need it to do I would like you to message
Duke, or get a message to him so you guys can figure out how to improve the Creator in
such a way that you are able to use it to create the things that you want to create." and
"That way we are both building the game and improving the Creator at once".

**The game needs** one connected world: town, highway, beach, mountain pass, about
500 x 400 m to start, able to grow, driven without stopping, by day, dusk and night, on a
phone.

**Checked** (main at e90bb9d9): the outdoor samples cannot be joined as they are. Lane
widths at their open ends are 3.0, 3.25, 3.5, 4.0 and 5.0 m, pavements 0 to 3 m. Cedar
pass's road leaves its area 10 m up at one end and 1.2 m at the other. An area is at most
200 cells (100 m), and nothing says two areas' land matches along a shared edge.

**Wanted, most important first**
1. **Big map.** One outdoor design larger than 100 m (land, roads, water, buildings,
   objects), exported as tiles. Shared edges match exactly: land heights and normals,
   ground paint, roads, kerbs, markings, rails, water. No `terrain_edge` bank where a
   neighbour joins. A small map file lists the tiles, where each stands, and the road
   graph across them.
2. **Limits that fit that size.** Today: 12 streets, 24 pieces a street, 200 objects and
   48 buildings an area, land -10 to 30 m.
3. **Times of day without whole copies.** Every time is another full .glb of the same
   meshes (Town streets: 10.3 MB, 3.1 MB zipped). One file plus a small one a time with
   only what differs (`COLOR_0`, shown lights, lit windows) would be enough.
4. **Shared pictures.** Tiles use the same textures: keep them once beside the tiles.
5. **A light far version of each tile** (The works is 328,799 triangles, Cedar pass
   172,263), so tiles in the distance are cheap.

**Questions**
- Is any of this already there, or being built by someone?
- Which would you take, who does it, and roughly when?
- For 1: one big design cut into tiles, or do you see a better way?

**Meanwhile, on the game's side** (apps/test_track only): loading and dropping tiles
round the car, and blending the times of day, to whatever format is settled for 1, 3
and 4. Please settle that first, even before it is built.
