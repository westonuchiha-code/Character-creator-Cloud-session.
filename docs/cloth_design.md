# Cloth: hidden cloth bones, one solver for the stage and the export

MASTER_LIST step 3a. Replaces the per-point drape (`facet/drape.dart`,
`FacetSkin._hang`) and the stage-only knee bend (`FacetSkin._bend`), and
writes both into the `.glb` (export gaps 2, 3 and 11).

## Garments

What hangs from the hips (everything else follows its joints as before):

| Garment | Where it is built | Panel | Grid |
|---|---|---|---|
| Skirts (mini, denim, skater, long flowy) | `legwear.dart buildSkirt` | `skirt`, a closed loop | 16 columns, a chain on every other one (8 chains); 2 mesh rings per bone, a bone per ~15 cm of length (1 to 5) |
| Tassets (plates, mail, leather), glass tassets | `armour_bottoms.dart` (buildSkirt; glass plates from it) | `skirt` | 8 chains of 3 bones, stiffer |
| The shade under a skirt's hem | `buildSkirt` | `skirt` | now a dark lining a few mm inside the skirt, no flat plate across the hem |
| Long coat's skirt, open or buttoned | `coat_long.dart _skirt` | `coat`, open at the front (the split) | 17 columns (right front edge, round the back, left front edge), a chain on every other one (9 chains); 2 rings per bone, a bone per ~15 cm |
| A top's tail below the hips (long tees, shirts) | `body.dart` tail tube | `tail`, a closed loop | the torso's 8 sides; its rings |
| A shirt tail's hinged front flap | `body.dart TailHinge` | the `tailHinge` joint | one stiff flap, swung up by a lifted thigh |
| Trousers (jeans incl. baggy, track pants...) and bare legs | `body`, `hem` parts | knee and hip helper joints | see Legs |

Not in the wardrobe today: capes, robes. Hoods lie down on the shoulders and
move with the chest (they do not hang). Any garment built later on a panel
gets cloth bones the same way.

## Bones

* **Cloth bones.** A chain on every other column of a panel, a bone per two
  mesh rings: `cloth_<panel>_<chain>_<k>` (k = 0 a child of `hips`, k + 1 a
  child of k). Each bone sits on one point of the chain grid and turns only
  as the hips do (no chain of turns down the cloth), so a long lever never
  swings the cloth past its length, while the cloth round each point faces
  the way the body does (turning round, lying down). Every
  corner is shared by the up to four grid points around it (by how near it
  is across and down; the top row of points is the `hips` joint), so plain
  linear skinning gives what the stage shows and the cloth stays a smooth
  sheet between the bones. Coarser than a bone per mesh ring to keep the
  skin game-friendly: the worst outfit (a long coat over a long skirt, a
  long tee's tail under them, a high ponytail) is 88 to 122 joints by
  figure, under 128.
* **Leg helpers.** Each leg joint pair (hips-thigh, thigh-shin, shin-foot,
  both sides) gets three helper joints at the child joint, children of the
  parent, turned 1/4, 1/2 and 3/4 of the child's turn:
  `bend_<child>_25|50|75`. Points between the two joints are weighted on
  them by how far along the blend they are, so a deep knee stays round
  (no pinched slab knee) with plain skinning.
* **`tailHinge`**: a real joint, child of `hips`.

## Solver (`facet/cloth.dart`)

A pose-only solve: the same pose gives the same cloth, every time, at any
frame rate (no history), so the stage and the export agree. They reach
the pose by different sums (the file in single precision), a hair apart,
so every step moves the cloth smoothly with the pose: nothing flips at an
edge, and a hair's difference in the pose is a hair's difference in the
cloth (checked: under half a millimetre for a pose nudged a thousandth of
a millimetre; see Weak spots for the few moments over it).

1. Each chain point starts where the garment's own skin weights carry it.
2. Each chain is walked down from the hips: each link keeps its length,
   leans toward straight down the further the body carries it off it, is
   pushed out of the collision shapes and keeps to the side of each leg it
   was on standing (a raised knee lifts the cloth in front of it instead
   of passing through it); on the floor or a seat it lies down along it,
   turned away from the figure (forward on a seat) the deeper it would
   have gone, so a link just touching stays where it was.
   **Legs under the cloth (2026-12-19).** The side a point keeps to is
   carried as the hips turn, then swung as the leg swings from there
   (`_Shapes.turned`): a thigh's twist about its own length does not wind
   the cloth round it. Cloth whose side of a leg now faces up (a knee
   raised, thighs spread in a squat) and that comes from on or near that
   leg runs along it, out over the knee, and falls from there
   (`_Shapes.lead`; the waist up to half a thigh above the hip joint
   counts), and so does cloth lying on top of a leg (`_Shapes.ride`).
   Such a point is held by the leg: in the next step the cloth either
   side is drawn to it rather than it to them, and it does not sag off
   it, except that it slips along a thigh whose knee is straight or a
   shin (a hem on a leg kicked high slides back down it); over a bent
   knee it hooks. A side that only tilts a little standing (under 0.15
   up) leads nothing, so the rest pose is exactly as built. Under a leg
   that lies too near the floor for cloth to be under it, cloth is not
   held there.
3. Relaxation passes (16): each point sags a little (gravity: a fifth of
   its link), then neighbouring chains are pulled together (across never
   more than 12 % past its rest length), links kept within their length
   and the points, the links between them and the middle of each cell of
   four points pushed out of the shapes (a link inside a leg goes out to
   the side it keeps to, never round the other side; a cell's middle
   keeps as much room as it had standing). Thighs, shins and the waist
   keep sides, feet only push straight out.
   What nothing holds up hangs: a hem off a raised knee falls beside the
   leg instead of standing out level with it. A link with one end held is
   only nudged near that end, never thrown. Each pass moves the cloth
   less than the one before (the last a sixteenth), so it settles instead
   of see-sawing between the legs.
   **A leg raised high over one that hangs (2026-12-24).** A skirt or a
   long coat (`ClothCut.tents`; not plates or a shirt's tail) has only so
   much cloth: with one thigh raised higher than a run's knee (from about
   68 degrees, fully from 80) and the other thigh upright, drawing every
   row together dragged the whole ring to the raised thigh and left the
   standing leg bare to the hip. Then, by how much that is so ("shared";
   nothing below it, so runs, walks, sits and squats are as before):
   the rows tented over the raised leg give sideways (up to 3x); cloth
   round the standing leg is heavy and takes a tenth of any lift; cloth
   led out past the raised knee goes only as far as the cloth hanging on
   the far side lets it (a second walk of the chains it lies on; on the
   thigh it always reaches the knee); cloth beside a level leg is held at
   the leg's widest so the fold from its top to its side wraps it
   (`_Shapes.shelf`); the cloth sags three times as much; and in the last
   passes links across are pushed back out of the legs, so the stretched
   fold goes round the standing shin, not through it, and cloth a leg
   holds settles to within 2.5 cm of it.
4. Last passes: pulled together again (a leg holding cloth holds it a
   little less here, so the cloth either side is drawn back to it and no
   edge is torn across a raised knee), then down each chain no link
   longer than its own length (cloth may bunch, it doesn't stretch), out
   of the shapes, the floor and a seat.
5. Each bone goes to its point; a bone any of whose corners would go under
   the floor is lifted that much. The side pushes fade in smoothly, so a
   pose a hair different (float rounding in a file) gives cloth a hair
   different, never a jump.

**Which side of a leg (2026-12-26).** Cloth keeps to its own side of a leg.
In a deep squat every fold of cloth has a leg on both sides of it, and that
was settled where it touched the leg's skin: on the wrong side the way
straight out and the way round pulled against each other, and a hair's
difference in the pose decided which won (a jump of up to 27 cm). With both
knees folded right up (`_Shapes.bent`: from `_bentFrom` to `_bentTo`, eased
in) a link on the wrong side, in the leg or just beside it, is first brought
most of the way level with the leg's middle and pushed out from there
(`_Shapes.pushSegment`), and where two ways are about equally good the
solver goes between them (`_sureWay`, `_middle`, `_foldsAt`, `_touch`,
`_heldGive`). In every other pose (standing, walking, climbing, sitting)
`bent` is nought and none of it acts: the cloth is as it was.

**Kneeling sat back on the legs (2026-12-26, `facet/cloth_fold.dart`).** The
steps above hang each chain from the hips and mend it from there; with both
legs folded under the figure the back chains then stand on the shins and the
passes collapse them, some against the thighs, some out behind. So there the
whole sheet is solved together instead (`ClothFold`): it is laid out round
the hips over the legs, as wide as it goes, and let fall onto the thighs,
shins, feet and floor, gathered in to its own width as it comes down. A
chain over each thigh and shin (and the middle of the front) is held on its
line; what lies on a leg does not slide on it; samples between the points
keep the legs from coming through the middle of a cell; the last passes take
out what is still stretched. Each kind of cloth (a long coat, a long skirt,
plates) has its own numbers (`FoldCloth`). Only the back and the sides take
it (`_laid`, fading out round to the front): the front chains keep the steps
above, which hold them over the thighs and knees. Where the two meet, the
garment's own corners are then moved out of the legs (`_clearLaid`). A skirt
that ends above the knee is not laid at all. How much of it is
used (`ClothRig._kneeling`) goes by the legs' own angles: both knees folded
hard, the shins level or knee down, the knees not over the hips, the legs
down on the floor. So it starts at the same moment on short legs as on long
ones and fades in on the way down; squats, chairs, upright kneels, lying
down and a coat's tails keep the steps above. Pose-only like the rest: no
history, the same in the file.

Collision shapes, from the figure's own rings (trousers and all): both
thighs and shins (round, tapering), both feet (a capsule fitted round
the shoe's own corners, heel to toe), and the floor: y = 0, or the
cabin floor when seated (`setClothFloor`, and the seated clips'
`clothFloor`). Sitting (thighs about level, feet down) adds a seat at the
underside of the seat, from behind to just behind the knees: cloth there is
sat on and drawn forward under the thighs (a chair, a bench, a car seat).
Squatting (the hips below the knees) has no seat: there is nothing under
it. A long skirt's lining is a mid shade of its own colour
(`skirtLiningLight`, 0.6), so its underside under a raised hem reads as
cloth, not a black wedge, on the stage and in the file alike.

## The stage and the export share it

* `ClothRig.of(model)`: the panels, grid, bones, weights and collision
  shapes, made once per model.
* The stage: `instantiateFacet` gives the parts a `FacetSkin` whose extra
  joints are the helpers, the hinge and the cloth bones; one solve per frame
  per character, shared by every part.
* The export: the glTF writer (`gltf_export.dart`) runs the same solve
  for every key of every clip it writes, so every exporter gets it, and keys every helper, `tailHinge` and cloth bone (rotation and translation; a cloth bone's rotation is the hips')
  in every clip, the car seats' clips too
  (their floor: the cabin's). Cloth channels are thinned where a straight
  line between keys gives the same thing (well under a millimetre).
* The `.glb` extras get `cloth`: per panel its chains (joint names), rest
  lengths, stiffness, damping, gravity, drag, and the collision capsules
  (joint, from, to, radii) and floor, so a game can run live physics on the
  same bones; `legBends` says how the helpers follow (slerp fraction).

## Checks

* `apps/character_creator/test/cloth_moves_test.dart`, every move on every
  base in a long coat (buttoned and open), a long skirt, tassets and
  baggy jeans: the read-back `.glb`'s cloth bones where the stage has
  them (within 4 mm; today at most about 2.5 mm), none under the floor
  or cabin floor (beyond where the body itself is sunk into it), and
  guards on cloth in the legs and stretched edges (see Weak spots).
* `apps/character_creator/test/hem_shade_view_test.dart`: no dark inside
  of a hem shows from any side while standing, walking or turning.
* `packages/character_kit/test/cloth_rig_test.dart`: the panels, the rest
  pose exactly as built, and under 128 joints a skin.
* `apps/character_creator/test/cloth_smooth_test.dart`: poses where the
  solver once jumped, nudged; `cloth_kneel_file_test.dart`: the three
  kneels read back from an exported `.glb` on every base, in a long coat
  (buttoned and open), a long skirt and tassets: nothing stands off.
* `packages/car_kit/test/seated_cloth_test.dart`: seated in every car,
  the cloth on the cabin floor.
* `apps/character_creator/test/skirt_legs_test.dart`: on every base, a long
  skirt, a long coat and tassets in the moves that lift or bend a leg most
  (kicks, jumps, runs, sit, crouch, squat, climbs, ledge): no leg point
  outside a piece of cloth that lies between it and its own bone, and the
  knees and mid-thighs within reach of the cloth inside it (by most level
  ways out, through the cloth or the hem's opening filled in: since
  2026-12-24, so a hem lifted in front does not count a leg the cloth
  still hangs round as out) or come out under the hem (the opening lies
  between the hip and that point). Its limits were lowered that day to
  what the solver reaches. See Weak spots for what it allows.
* `apps/character_creator/test/manners_moves_test.dart`'s "cloth stands
  off": measured to the nearest thing under the cloth that could hold it,
  including cloth spanning a gap between two supports (two thighs, two
  heels: the higher of the two lowest solid surfaces a few cm either way,
  four ways round); cloth with nothing on either side still fails.
* `apps/character_creator/test/cloth_markers_test.dart`: the cloth
  markers (below) on every base in a long skirt, a long coat and
  tassets, and read back from an exported `.glb`. The two measures above
  live in `apps/character_creator/lib/src/cloth_markers.dart`
  (`ClothCheck`); the tests and the export use the same code.

## Cloth markers (2026-12-24)

What the solver does not reach is marked, not hidden (the owner's "mark
what works"): the character's `.glb` lists, per move, a leg through the
cloth (`legThroughCloth`: yellow over 1 cm, red over 5 cm, by size) and,
on its knees, cloth resting off the floor (`clothOffFloor`: yellow over
`manners_moves_test`'s own limit). 12 moments of every exported move
(about 270), measured on the export's skinned rig, shared over the
export's background isolates (about a minute of one core's work).
EXPORTS.md, Cloth markers.

Kneeling, since 2026-12-26: the cloth lies on the folded legs and the
floor (Solver, above), so the kneels no longer carry `clothOffFloor` for a
flare; the measure is unchanged.

## Weak spots (2026-12-18, legs 2026-12-19)

Measured on every base, every move (in mm at Juno's size):

* **Cloth in a leg.** Bones sit on every other column of a panel (to keep
  under 128 joints), and the cloth between two chains is straight: a knee
  or shin narrower than the gap between them can push through it. Up to
  about 60-120 mm deep on the Small and Large frames in kneeling, seiza,
  dogeza, climbs and squats; 120-190 on the Mini frame; up to about 250
  on the shortest sliders (where lie and push-ups also sink the body into
  the floor). Cloth pressed under a leg lying on the floor, or in a
  folded knee, is not counted. The cure is a chain on every column for
  the front of a coat and skirt, if the joint budget allows.
* **Legs under the cloth (2026-12-19).** `skirt_legs_test`, worst base,
  cm (before this fix -> now; median over the 11 bases in brackets):
  long skirt kick 49 -> 24 (29 -> 1), run 40 -> 5 (22 -> 2), sit 50 -> 6
  (26 -> 4), squat 45 -> 13 (24 -> 8), wall climb 52 -> 27 (32 -> 7);
  long coat kick 46 -> 31 (28 -> 12), sit 53 -> 14 (32 -> 7), squat
  45 -> 16 (29 -> 12), wall climb 51 -> 16 (32 -> 12); tassets at most
  10 now (24 before). Jumps, runs, crouches and ledges are mostly under
  2 cm. What is left: the tallest extreme sliders' high kick (the ring
  of cloth round the standing leg is pulled up past its knee: 24-31 cm),
  wall climbs and squats with a knee far out (6-27 cm: the cloth between
  the knees is pulled up off one), a long coat on the Mini frame (10-14
  cm in most leg-lifting moves, as before), a sitting thigh's side
  through the cloth (3-14 cm), and tassets on the Mini frame now 4-5 cm
  out in a kick (0 before). The test holds each move to what it reaches
  now (a little over), so nothing gets worse; the goal is under a
  centimetre everywhere. More chains (sag between supports, cloth that
  shears) would take bones.
  **High kick (2026-12-24).** Worst base now, cm: long skirt kick 6
  (the standing leg stays covered to the ankle on all 11 bases; the hem
  crosses the kicked knee), long coat kick 12, runs as before. The
  kicked knee at the hem edge still reads 1-4 cm on a few bases
  (Large frame skirt 4.4, Extreme short coat's thigh at the front
  opening): the hem lies on the knee there.
* **Stretched edges.** Up to about 2-3x in low poses (dogeza, kneeling,
  sitting up), where each bone is lifted off the floor on its own, and
  about 4x on a long skirt's lining on the tallest sliders standing up.
  Baggy jeans at a fully folded knee: up to about 3x.
* **Kneeling (2026-12-26).** Sat back on the heels the cloth comes down on
  the legs and the floor on every base, but a leg shows through it, or it
  lies in one, further than before in some of them (mm, floating cloth
  before -> now; looked at on the tallest sliders, Large, Small and Mini
  big). `kneel`: a long skirt out over the tallest's legs 46 -> 80 and in
  them 35 -> 54, in the Large frame's 48 -> 79; the tallest's tassets stand
  off 34 -> 62. The bows: the Small frame's knees through a closed coat
  149 -> 160, in dogeza 86 -> 137, `emoGrief` 91 -> 127; the tallest's legs
  through an open coat in seiza 95 -> 131, a skirt 34 -> 77. Where the front
  hands over to the laid sides (`_laidFrom`, `_laidTo`) a knee under a closed
  coat has cloth of both kinds. On the shortest sliders a long
  coat's back still lies high over the floor in a bow (`_short` in
  `cloth_kneel_file_test`), and an upright kneel (`sadKneel`) keeps the
  older solve and its flare.
* **Squats (2026-12-26).** On the short, wide figures one moment in thirty
  of `squatLow` still moves over 0.5 mm (at most 12) for a nudge of a
  thousandth of a millimetre. Knees come through a long coat 9-11 cm on
  the Large frame, big: an old fault, up to 2 cm more now at its worst
  moment.
* **Cloth turned against the floor.** Lifting a cloth bone whose corners
  would go under the floor, `ClothRig.solve` turns them the wrong way with
  the hips except in a kneel; turned the right way, lying down puts the
  shortest sliders' coat 2 cm further into a leg.
* **Knee bends a quarter.** A knee's corners are only a quarter on its
  bend helpers, the rest blended as plain skinning does: wholly on them,
  a chunky figure's knee keeps all its round folded right down and goes
  through the floor kneeling. No ankle helpers (they pushed the shoe's
  collar through the floor in seiza).
* **Seat.** It fades in over a few degrees as the figure sits (spine
  upright, feet down, shins hanging, thighs about level) and falls away steeply past its
  edges, so cloth moves smoothly onto it; the angles are set, not
  measured from a real chair.
* **Equip set.** The equip set's garments get the leg bends but no cloth
  bones.
* **No cape or robe** exists in the wardrobe yet; one built on a panel
  gets cloth bones the same way.

## Kneels: what is left (2026-12-26, not ready for the main branch)

Judge on the worst case per body and garment against the old solver, never on
averages; no limit raised, no marker added without the owner's yes.

1. **Steadiness: done.** A link landing on the floor folded almost exactly
   back on itself was opened tenfold in each of three passes, so a hair grew a
   thousandfold. How far it opens is settled once now (`_solveGrid`, `open`).
2. **The closed coat over the knee.** The fold alone kept Small's knee covered
   (5 mm); blended with the hanging front it does not (dogeza 86 > 137 mm, old >
   now). Each knee chain takes one solve or the other, chosen by how long the
   coat is against the thigh, never by the pose, so it cannot jump.
3. **The long skirt inside the shins (Large: kneel 48 > 79 mm, dogeza 28 > 81)
   and the hip armour standing off at the back (Extreme tall: seizaBow
   37 > 107).** The push moves cloth out and down, not straight away from the leg.
4. **Finish the check.** Unmeasured: Extreme tall in dogeza and emoGrief; Mini
   big in emoGrief and its closed coat in the bows; Large's closed coat and short
   skirt in the bows and emoGrief; the other seven bodies; emoLoneliness. Then
   `cloth_kneel_file_test` (Small, hip armour, seizaBow read 55 mm, limit under
   55) and `manners_moves_test` again, and the old/now pictures.

`manners_moves_test` checks only how far cloth floats, so bare knees pass it:
add a check to `cloth_kneel_file_test` for a leg out through the cloth in the
exported .glb, no looser than the old solver's readings.

## Kneeling: stopped, unfinished (2026-12-27)

**Not to be merged as it is.** The owner stopped this work after seeing the
kneels in pictures. This branch holds the last version, a sheet laid from
where the cloth hangs (`FoldCloth.by`, `keep`, `over`) with its own settings
for a buttoned coat. Before and after, drawn from the exported file:

- Buttoned coat: better from behind, and no skin through the side on the small
  frame; worse from the front (it slides off the far leg, which is left bare)
  and it gapes at the waist on the shortest sliders in the bows.
- Open coat: no better. The patch at the side on the shortest sliders stays,
  and the shoes' soles come through behind.
- Long skirt: better on the small Mini frame, slightly worse on the shortest
  sliders, about the same on adults.
- Tassets: about the same.

Not run on it: cloth_smooth_test, manners_moves_test, cloth_kneel_file_test and
the other cloth tests.

What it taught:

- Draw it first. The readings in millimetres do not see cloth sliding off a leg,
  a gap at the waist or soles through the hem, and read high on skirts and
  tassets that look fine.
- The fold lies on the smoothed legs (`easedThigh`, `easedShin`), not the
  measured ones. Settings fitted outside the creator must use the same.
- The knee and thigh reading in `legsOut` is all or nothing (5 of 8 rays): 4 mm
  of cloth can turn 0 into 180 mm.
- Short thick legs (the Mini frames, the shortest sliders) want other settings
  than long ones.

The last settings found for each, fitted on the measured legs, so only
starting points (long legs, then short):

```
coatOpen long: BEND=0.9788,CE=0.9266,CF=0.5064,CG=0.02899,CH=0.2961,CL=0.01201,COAT=2,CSL=1.15,DIAG=2,ELIM=1.05,EPOST=0.9127,EX=0,FOOT=0.5871,FROM=0.95,GRAV=0.00245,HARD=1.134,ITERS=3,KB=1,KF=0.8245,KG=0.4003,KS=1,KT=0.3996,LAT=0.06076,LATB=0.07869,LATM=0.01151,LATW=0.25,LEAST=0.3264,MID=0,MU=0.6119,MUREST=0.1818,PD=1.456,PHARD=1.843,POST=9,REST=0.0101,ROOM=0.001946,SETTLE=33,SIG=0.3279,SOFT=0.007506,SOFTT=0.02269,SPB=0.95,SPF=0.5319,SPS=0.95,STEPS=12,STIFF=2.147,TASS=1.576,UP=0.702,WALL=0.06451,
skirt long: BEND=0.07434,CE=0.06255,CF=0.2603,CG=0.004795,CH=0.6206,CL=0.001427,COAT=2,CSL=19.9,DIAG=1.207,ELIM=1.522,EPOST=0.6262,EX=0,FOOT=0.8903,FROM=0.95,GRAV=0.002124,HARD=1.902,ITERS=3,KB=0,KF=-1,KG=0.873,KS=3.036,KT=0.6344,LAT=0.004263,LATB=0.0001188,LATM=0.9756,LATW=0.9374,LEAST=0.02425,MID=2,MU=0.5816,MUREST=0.5767,PD=2,PHARD=1.05,POST=29,REST=0.006751,ROOM=0.0001415,SETTLE=8,SIG=1,SOFT=0.05725,SOFTT=0.01833,SPB=0.4,SPF=0.5527,SPS=0.95,STEPS=11,STIFF=1.267,TASS=1.5,UP=0.293,WALL=0.02083,
skirt short: BEND=0.1688,CE=0.02389,CF=0.1708,CG=0.00068,CH=0.5679,CL=0.01346,COAT=2,CSL=30.77,DIAG=1.207,ELIM=1.522,EPOST=0.6262,EX=0,FOOT=0.8228,FROM=0.6473,GRAV=0.001653,HARD=1.949,ITERS=5,KB=0,KF=-1,KG=0.873,KS=4.964,KT=0.8317,LAT=0.004211,LATB=0.003132,LATM=0.27,LATW=1.052,LEAST=0.00716,MID=2,MU=0.1863,MUREST=1,PD=1.193,PHARD=1.05,POST=29,REST=0.07696,ROOM=0.001894,SETTLE=20,SIG=1,SOFT=0.1104,SOFTT=0.01833,SPB=0.4,SPF=0.2497,SPS=0.95,STEPS=30,STIFF=1.267,TASS=1.5,UP=0.25,WALL=0.0475,
tassets short: BEND=3.059,CE=0.1692,CF=0.2952,CG=0.01227,CH=0.3547,CL=0.0003433,COAT=1.53,CSL=19.45,DIAG=1.729,ELIM=1.836,EPOST=0.7233,EX=0.006321,FOOT=1,FROM=0.2778,GRAV=0.008437,HARD=1.452,ITERS=4,KB=1,KF=0.2627,KG=1,KS=1,KT=0.9296,LAT=0.07245,LATB=0.01749,LATM=0.05587,LATW=1.625,LEAST=1.257,MID=2,MU=0.2464,MUREST=0.2505,PD=1.331,PHARD=1.141,POST=19,REST=0.3432,ROOM=2.88e-06,SETTLE=19,SIG=0.1658,SOFT=0.06486,SOFTT=1.186e-05,SPB=0.5563,SPF=0.05358,SPS=0.1854,STEPS=11,STIFF=0.1893,TASS=1.135,UP=0.25,WALL=0.1699,
```
