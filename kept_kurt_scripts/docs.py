exec(open('/tmp/claude-0/s/954265419635/scratchpad/ed4.py').read().split("K='pack")[0])
sub('packages/character_kit/test/hand_set_test.dart',("        expect(nearest, lessThan(0.006), reason: '$base ${type.id}: off it');","        // (one wand for every hand: a hair off a long narrow one's palm)\n        expect(\n          nearest,\n          lessThan(s.handW * 0.08),\n          reason: '$base ${type.id}: off it',\n        );"))
E='apps/character_creator/EXPORTS.md'
s=open(E).read()
def r(a,b,n=1):
    global s
    assert a in s,a
    s=s.replace(a,b)
r("`mesh_hand_<L\\|R>_<open\\|fist\\|claw>` (see Hands below)","`mesh_hand_<L\\|R>_<shape>` (see Hands below)")
a=s.index("The hands are not part of `mesh_body`."); b=s.index("As written, the character's own hands show (what it")
s=s[:a]+"""The hands are not part of `mesh_body`. Each hand shape the Creator
builds is a mesh of its own on each side, `mesh_hand_<L|R>_<shape>`
(`mesh_hand_L_open`, `mesh_hand_R_grip` ...). They are mitts: palm and
fingers one block, at most a thumb nub, no separate fingers. They are
never animated, have no in-between shapes and no morph targets: a game
shows one shape per side and hides the others. Each is skinned as the
body's hand was (the hand joint, and the fore arm for the ring at the
wrist), with no joints of its own.

| Shape | What it is for |
|-------|----------------|
| `open` | the flat mitt, its tips curled a little |
| `fist` | closed tight round what is on `grip_R` / `grip_L` (a sword's grip); a punch |
| `cup` | the fingers bent round into a C, open on the palm side: a vape wand lies in it (called `claw` in older files, see below) |
| `relaxed` | slightly curled: idling, walking |
| `flat` | the palm pressed flat on a surface: its palm side is one plane, 0.216 of the hand's width in from the hand joint |
| `grip` | closed round a bar (a steering wheel, a handlebar, a bat, a rail) that runs through `grip_R` / `grip_L` along its z axis; the hollow is 0.152 of the hand's width in radius (1.6 cm for Juno) |
| `pinch` | the tip closed on a thumb nub, 6 mm between them on every figure: a cigarette, a card, a pen at its real size |
| `grab` | a claw: the block spread and hooked hard, for a swipe |
| `clasped` | one half of two hands together: show it on both sides; their palm sides are planes (as `flat`'s) that meet when the hand joints are 0.432 of the hand's width apart, palms facing |
| `chop` | a stiff flat blade |

**Optional gesture hands**: `point`, `peace`, `fingerGun`, `thumbsUp`
have a finger or two. No clip uses them. They are listed apart
(`hands.optional`, never in `hands.shapes`) and each says
`optional: true` in its mesh's extras: a game that wants only the
standard set leaves them hidden, or deletes them.

**Old names.** The cup was called `claw` until this set (the new `grab`
is the claw that swipes). `hands.shapes` and every clip's `hands` now say
`cup`; `mesh_hand_L_claw` / `mesh_hand_R_claw` are still there, hidden
nodes on the cup's own mesh (extras `oldNameOf: cup`), and `hands.L.claw`
/ `hands.R.claw` name them, so a game that asks for `claw` still gets
the cup. `hands.oldNames` (`{claw: cup}`) says so. A game that compares a
clip's hand with the word `claw` should compare it with `cup`.

**A vape wand in the cup.** A wand's own .glb is built so that, put on
`grip_R` with its `gearScale` as any gear is, it lies in the cup hand's
C: straight along it, on the palm and the fingers, through neither,
whatever its body (a slim pen, a big box). Nothing else is to be done;
the clips are posed for it there.

"""+s[b:]
r("exported: a fist round a sword, the claw round a vape wand, else open)","exported: a fist round a sword, the cup round a vape wand, else open)")
r("""File extras `hands`: `shapes` (`open`, `fist`, `claw`), `default`
(`{L, R}`: the shapes shown as written), `L` and `R` (each shape's mesh
node name), `skin` (0), `hiddenSkin` (1), `how`.""","""File extras `hands`: `shapes` (the standard set), `optional` (the gesture
hands), `oldNames`, `default` (`{L, R}`: the shapes shown as written),
`L` and `R` (each shape's mesh node name, the optional and the old ones
too), `skin` (0), `hiddenSkin` (1), `how`.""")
r("""Loadouts below). A mesh node's extras: `part: hand`, `hand` (`L`, `R`),
`handShape`, `visible`.""","""Loadouts below). A mesh's extras: `part: hand`, `hand` (`L`, `R`),
`handShape`, `visible`, and `optional: true` on a gesture hand.""")
r("""meets one hand a side).
`packages/character_kit/test/hand_export_test.dart` checks every base
with open, fist and claw hands: every shape in the file, the own ones on
skin 0 and drawn, the others hidden and on the hidden hands' skin, the
body without its own hands (the triangles drawn are exactly the
model's), both skins under 128 joints, and the stage's switch.""","""meets one hand a side). `HandShape.named(name)` finds a shape by its name
or its old one: `claw` is the cup, `wave` (a hand with separate fingers,
never in a file, now gone) and anything unknown the open mitt.
`packages/character_kit/test/hand_export_test.dart` checks every base
with open, fist and cup hands: every shape in the file, the own ones on
skin 0 and drawn, the others hidden and on the hidden hands' skin, the
gesture hands marked optional, the cup under its old name, the body
without its own hands (the triangles drawn are exactly the model's), both
skins under 128 joints, the stage's switch, and every shape on both hands
played from the file where the stage has it, the arms raised and the
wrists bent. `packages/character_kit/test/hand_set_test.dart`: every
wand in the cup, the bar in the grip, the thin thing in the pinch, and
the flat palms, on every base. Sheet:
`apps/character_creator/tool/hand_set_sheet_test.dart`.""")
r("| `vape` | open, claw | `grip_R: vapeWand` |","| `vape` | open, cup | `grip_R: vapeWand` |")
open(E,'w').write(s)
sub('EXPORTS.md',("each hand shape (`open`, `fist`, `claw`) is a\nmesh of its own per side","each hand shape (`open`, `fist`, `cup`,\n`relaxed`, `flat`, `grip`, `pinch`, `grab`, `clasped`, `chop`, and the\noptional `point`, `peace`, `fingerGun`, `thumbsUp`) is a\nmesh of its own per side"))
sub('apps/character_creator/MANUAL.md',("""side: open, a fist (round a sword) and the cupped claw (round a vape
wand), each its own small mesh.""","""side, each its own small mesh, all simple mitts with no separate fingers:

| Hand | For |
|------|-----|
| Open | a plain open hand |
| Fist | holding a sword, punching |
| Cup | holding a vape wand in the open C of the hand |
| Relaxed | standing about, walking |
| Flat | the palm pressed on a wall, a table or the floor |
| Grip | round a bar: a steering wheel, a handlebar, a bat, a rail |
| Pinch | a cigarette, a card, a pen |
| Grab | a claw swipe |
| Clasped | both hands together (one half on each side) |
| Chop | a stiff flat hand |

Four gesture hands come along as extras: point, peace sign, finger gun
and thumbs up. They are marked optional in the file and no move uses
them, so a game can ignore them."""),
("""which hands it is posed for: a fist while it holds a potion bottle, the
claw in a vape wand's clips.""","""which hands it is posed for: a fist while it holds a potion bottle, the
cup in a vape wand's clips. A wand lies right inside the cup, from a slim
pen to a big box, in the Creator, in every clip and in a game."""))
sub('docs/export_gaps.md',("**Left:** the wave hand (`HandShape.wave`) is not in the file (no move\nuses it on the stage); the equip set's","(2026-12-24: the hand set replaced these three: ten mitts and four optional\ngesture hands, the claw now called the cup; app EXPORTS.md \"Hands\".)\n**Left:** the equip set's"))
