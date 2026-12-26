# What the posters could not do with the creators

Found while making posters from the owner's photos. Nothing in the creators was changed; this is a list for the main session.

The rule (owner): a poster uses only what the creators make. Nothing is drawn onto a character or car afterwards to cover a gap. What is missing is asked for here, and the main session makes it.

## Character Creator
1. No ripped / distressed jeans: `treatment` (distressed) is for tops only. Photo: ripped, cuffed jeans.
2. `highTop` shoes do not fit the `lean` body ("No highTop for lean"); used shoe_skate_mid.
3. No thigh-high socks: socks are plain, socks_crew_white, tights_opaque, armour_greaves. Photo: black thigh-highs under a skirt.
4. (Not a gap: a custom FaceState with mouthOpen and teeth does it.)
5. Poses missing as moves (each written as a one-off pose in the poster's script):
   - sitting on a low ledge / a car's nose, knees apart, leaning forward, hands clasped between the knees;
   - leaning on a car bonnet from the front, both hands on it, looking up;
   - standing hip hinge: tipped forward from the hips (hips x about 58, upper legs countered), back arched (spine and chest about -18 each), rear out, both arms reaching forward to rest on something, head turned to the viewer.
6. Hands are not placed on a surface: nothing solves a hand onto a car panel, so hands hover or sink unless angles are nudged by eye. Two hands clasped together have no solve either.
7. `CharacterDesign.copyWith(outer: null)` cannot take outerwear off a cast character; went through `toJson()..remove('outer')`.

## Car Creator
8. Wide arches (overfenders) have no colour of their own: `aeroFinish` is paint / black / carbon. Photo: green arches on a white car; tinted in 2D.
9. Retro Coupe (rear engine): the ducktail wing does not move with the engine cover. With the cover open it stays on the body, over the bay opening. No wing rides on the lid.
10. (Not a gap: the pose key is `lamps`; the wrong name was used.)
11. `CarModel.bounds` gave the same length (±1.6975) for roadster, retroCoupe and microVan; on the Micro Van the footprint reaches well past the front bumper, so a ground shadow made from bounds overshoots.
12. Closest match for a tiny round two-seat bubble car was the Micro Van, which reads as a tall box van. Under "no new bodies" this may only be a note: perhaps a roof/back option that makes it a short two-seat city car.

## Asked for (newest)

The owner's rule: pick the closest thing the creators already have. Ask for something new only when a poster absolutely needs it. Headlights, car parts, sock patterns, extra moves and the like are NOT asked for: the closest existing option is used.

Withdrawn (use the closest instead): twin round headlights for the Retro Coupe / Micro Van, striped and thigh-high socks, the two leaning moves, a short two-seat bubble car, coloured wide arches.

Still reported, because they are faults in things that already exist, not new things:
- tights_opaque with shoe_work_boot_timber clips: in the plain rest pose the tights show through and over the boot's ankle collar.
- A crop tee under an open jacket (jacket_crop_denim or jacket_crop_bomber over top_crop_tee) came out in the jacket's colour whatever was set for `top`.

## Car windows do not open (owner, 2026-12-25: "Car windows not opening seems like a flaw let's pass out on to the main creator")

The Car Creator has movers for doors, bonnet and hatch, but none for the side windows, and no option to
have a window down. A person leaning out of a window (the forest road poster, `posters/window_lean`)
has to pass through the glass. Wanted: each side window able to go down (a mover per window, on every
body), carried in the export like the doors.

## Pose idea: mix-and-match pose parts, plus "put this hand here" (owner, 2026-12-25)

The owner's words: "it's not going to have a pose for every single f****** thing. I'm wondering if there's like
a couple hundred poses in general that we could mix and match to basically make every pose a human body can
make", then: "Pass that pose idea on to the main session".

What came up while making posters (the poster session's notes, not the owner's words):

- Poses split by body part and combined, one from each group, each with a strength (a little or a lot):
  legs and base (standing, weight on one leg, stride, sitting, kneeling, crouching, lying; about 15-20),
  torso (upright, lean forward/back/sideways, twist, arch; about 10-12), each arm on its own (hanging, hand
  on hip, raised, reaching, bent, behind the head; about 15-20), head (look left/right/up/down, over the
  shoulder, tilt; about 8-10), hands (open, fist, pointing, gripping; about 5-6). Around 60-80 pieces.
- Canned pieces do not cover touching things. A hand flat on a bonnet, palms on a window, an arm over a door
  depend on where the object is. That needs a reach control: pick a spot, the arm bends to put the hand there.
- Posters that struggled for want of it: buttercup (hands on the glass), maroon sedan (both hands on the hood),
  four cars (sitting on the bonnet, hands resting), the abandoned window poster (arm over the door).
- Not checked: whether the Character Creator already has parts of this beyond its moves.

## Jaw underside pokes out past the neck in a simple head pose (owner, 2026-12-26)

The owner's words: "What's this weird Jagged flesh piece here?"; "I'm not sure that issue should be something
we are having with just a simple pose".

Seen on the glance close-up (cast "Lima" base, hair `himeCut`, creators at main 08dbbd9). With the head tipped
back only 8 degrees and the camera a little below the face (looking up about 5 degrees), the flat underside of
the head shows as a sharp skin triangle behind the jaw, sticking out past the neck toward the hair. Turning the
head harder (about 60 degrees between neck and head) also shears the neck into an angular wedge under the jaw.

A plain look-up or look-over-the-shoulder should not show either. The poster only avoids it by keeping the
camera level and the head upright. To see it: `posters/glance/pictures_test.dart` with `PITCH=0.08 HEAD=-8`.
