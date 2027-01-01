# Model rules (engine3d)

engine3d has **no depth buffer**: it sorts triangles and paints them far to
near. Two layers lying close (a screen in its frame, a door on its cabinet,
glass in a window, a decal on a face) can show the farther one over the
nearer one, often as a triangle that comes and goes as the view turns.
Every model we make follows these rules.

## 1. Draw in a sort group

Give every node of a model a `sortGroup` (and a `sortSlack` when its layers
are a few mm apart). Inside a group, every pair of triangles that overlaps
on screen is drawn nearest-last, measured where they overlap, so the order
is right from every angle.

| What | Group | Slack |
|---|---|---|
| Characters (`instantiateFacet`) | `facetSortGroup` (1) | default 4 mm |
| Weapons, shields, vapes (`instantiateWeapon`) | `facetSortGroup` (with whoever holds it) | `weaponSortSlack` 0.5 mm |
| Rides (`instantiateRide`) | `facetSortGroup` (with whoever rides it) | `rideSortSlack` 0.5 mm |
| Room walls, doors, windows, objects, decks, stairs and ramps (`instantiateRoom`, `objectNode`) | `roomSortGroup` (2); rugs `roomCoverSortGroup` (3); the floor none (layer -2) | `roomSortSlack` 0.5 mm |

A new kind of model gets its own group, or joins the group of what it
touches.

## 2. No coplanar layers

No two surfaces of a model may lie in one plane and overlap, facing the same
way (or either way when double-sided). No order of two coplanar layers is
right from both sides, and a depth buffer would flicker too.

- A layer on a surface stands **at least 2 mm** off it (more than the
  group's slack). Room objects get this for free: `_merge` moves a face
  lying on a bigger block's face out to `flushGap` (2 mm) in front of it.
- Glass is a sheet with two faces apart (`paneGap`, 6 mm), never two faces
  in one plane.
- Things resting on things (a TV on its stand, a leaf on the soil, a door
  above the floor) sit on or above the surface, never into it.

## 3. Nothing cuts through anything

No draw order can show two surfaces that cut through each other. Blocks
pushed into each other leave out what is inside the other (room objects:
`_carved` cuts each box face where another box of the object, or a moving
part where it is, covers it). Parts set close to each other (plant leaves,
a lamp's pole) are placed so they touch at most, never cross.

The realistic room objects (`RealKit`) do this for any shape: when a thing is
done, the smaller of two solid pieces that run into each other is cut where it
goes into the bigger one and what is inside is left out (`real_carve.dart`).
A hollow thing is built as one piece (`solid`) or left open in front, so what
is in it stays. A piece built inside out is refused.

## 4. Hidden backs are culled

Faces wind counter-clockwise seen from outside; only see-through materials
are double-sided. A face hidden inside another block is left out.

## 5. Pass the flush-surface check

`package:engine3d/flush_check.dart` draws a model from 16 turns at 3 heights
and compares the engine's picture with a depth-buffered drawing of the same
triangles (`flushCheck`), and finds flat layers (`coplanarLayers`). The
tests run it on everything, and a new model is in them by itself:

- `packages/room_kit/test/flush_test.dart`: every catalogue object, shut and
  open; shells with each kind of opening and every finish, an L-shaped
  shell, a fenced yard and a deck with stairs and a ramp; the samples.
- `packages/character_kit/test/weapon_flush_test.dart`: every weapon,
  shield and vape design.
- `packages/ride_kit/test/flush_test.dart`: every ride preset.

A new model must stay under the default limit (room objects and shells 5
wrong pixels per 10000, full rooms 25, weapons and rides 15) with **no
coplanar area**. Older models have their measured limits listed in the
tests; a limit only goes down. `packages/room_kit/tool/flush_measure_test.dart`
prints the numbers for rooms; `tool/flush_sheet_test.dart` draws pictures.
To find what to fix, `flushCheck`'s `blame` is told each wrong pixel's shown
and nearest triangle: `packages/character_kit/tool/weapon_flush_blame_test.dart`
lists a weapon's wrong pixels by piece pair, the pieces that cut through each
other (and where) and its flat layers; `packages/ride_kit/tool/flush_blame_test.dart`
does the same by node for rides, and `tool/flush_gear_sheet_test.dart` draws
gear before and after.
