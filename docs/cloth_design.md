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
cloth (checked: 0.2 mm or less for a pose nudged 2 thousandths of a mm).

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

Kneeling, looked at 2026-12-24: in seiza the back of a skirt or coat is
sat on (its chain runs forward under the body, between the legs) and
the side hems rest against the folded legs 7-10 cm up; the tucked back
holds them there. It looks right from every side; the "stands off"
measure reads 13-24 cm because it cannot tell that cloth from a fin in
the air. The check is unchanged and still fails those cases; the moves
carry the yellow marker.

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
* **Kneeling flare (open, partly fixed).** In seizaBow and dogeza a long
  coat's, a long skirt's and tassets' cloth still stands 6-14 cm over
  the floor in places with nothing straight under it
  (manners_moves_test's "cloth stands off", limit 5.5 cm; 14 cm on the
  Mini frame). Fixed: each bone's floor lift was taken from its corners'
  places along the chain too (half a row up a chain lying on the floor
  read as "under the floor", so the whole bone was lifted 5-7 cm); it
  now only counts how far its corners stand off the net of points they
  are skinned between (long skirt 11.6 to 7.8 cm). What is left:
  - cloth bridging a gap: a closed coat's front lies on both thighs and
    crosses the gap between them; a skirt's back crosses between the
    heels. The links across are straight and taut, so the middle chain
    is held up at the height of what it rests on (about 5 cm over the
    thighs' tops, measured to the floor in the gap);
  - in a deep bow the front of a skirt starts below the thigh roots and
    its chain walks down between the thighs and back under the figure,
    coming out behind; the across links then pull it back up. A front
    that followed the thighs onto the lap would need the walk to start
    along them.
  More chains would let the cloth sag between supports, but cost bones
  (a skirt's 8 chains x 5 rows is 40; Kei is at 122 of 128).
  Traced since (Small frame, long coat, the middle of seizaBow), stage
  by stage:
  - step 1 (each chain walked down) is right on its own: the back goes
    over the upturned feet and trails behind, the sides hang down beside
    the legs, the front-side chains lie along the thighs and fall off
    the knees. Only its hems are too far apart across (up to 55 cm
    between neighbours whose link is about 20);
  - step 2 then bunches it: the links across pull the hems together over
    the legs, the cell and link pushes lift what is over a leg (the back
    chains end up with all four rows in one spot on top of the foot
    shapes, which are 10 cm round, about 7 cm over the shoe itself; a
    front-side chain's first row is pushed 10 cm over the thigh), and
    nothing lets a collapsed chain out again: links are only ever
    shortened, the sag only acts on a link held out sideways, a point led
    by a leg has no sag at all, and step 4 only drops straight down (onto
    the same shape);
  - the side rules turn with the legs: folded, "behind the thigh" is
    under it (into the foot) and "behind the shin" is up into the thigh.
  Tried, each scaled by how low the figure kneels, and dropped because
  each trades one measure for another (cloth_moves_test's "in a leg" and
  "stretch", same frame, base 31-86 mm and x1.5-2.0):
  - step 2 faded out kneeling: stands off 3-5.6 cm (Large still 6-8.4 in
    seizaBow), but nothing keeps cells off the feet any more: in a leg
    105 mm (the middle of a foot shape), stretch x1.7-2.3;
  - side rules let go where the same leg fills that side: no gain alone
    (stands off 6.5-16 cm), in a leg 35-96 mm;
  - the fold between thigh, calf and foot filled with extra shapes: no
    gain (12-22 cm);
  - step 2's pulls across faded: worse (stretch x1.9-2.5, in a leg 105);
  - back to step 1's places after step 3: stands off 0-6 cm, stretch x7;
  - the same, a point at a time and only as far as no link, cell or edge
    gets worse (step 4's rules): nothing moves at all, the bunch is
    locked.
  What a fix needs: the cloth across (step 2) solved so that it keeps
  step 1's draping, that is, whole chains moved together along the
  floor and round the legs rather than points pushed out of shapes one
  cell at a time.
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
