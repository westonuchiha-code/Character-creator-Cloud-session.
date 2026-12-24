# What the posters could not do with the creators

Found while making posters from the owner's photos. Nothing in the creators was changed; this is a list for the main session.

## Character Creator
1. No ripped / distressed jeans: `treatment` (distressed) is for tops only. Photo: ripped, cuffed jeans.
2. `highTop` shoes do not fit the `lean` body ("No highTop for lean"); used shoe_skate_mid.
3. No thigh-high socks: socks are plain, socks_crew_white, tights_opaque, armour_greaves. Photo: black thigh-highs under a skirt.
4. Faces: no big open-mouth smile with the eyes open. Mood.joy and Mood.excitement give a small mouth; Mood.laughter shuts the eyes.
5. Poses missing as moves (each written as a one-off pose in the poster's script):
   - sitting on a low ledge / a car's nose, knees apart, leaning forward, hands clasped between the knees;
   - leaning on a car bonnet from the front, both hands on it, looking up;
   - standing hip hinge: tipped forward from the hips (hips x about 58, upper legs countered), back arched (spine and chest about -18 each), rear out, both arms reaching forward to rest on something, head turned to the viewer.
6. Hands are not placed on a surface: nothing solves a hand onto a car panel, so hands hover or sink unless angles are nudged by eye. Two hands clasped together have no solve either.
7. `CharacterDesign.copyWith(outer: null)` cannot take outerwear off a cast character; went through `toJson()..remove('outer')`.

## Car Creator
8. Wide arches (overfenders) have no colour of their own: `aeroFinish` is paint / black / carbon. Photo: green arches on a white car; tinted in 2D.
9. Retro Coupe (rear engine): the ducktail wing does not move with the engine cover. With the cover open it stays on the body, over the bay opening. No wing rides on the lid.
10. Roadster with `headlights: popUp`: `CarPose({lampLidsId: 1})` with low beam on showed no raised lamp pods from the front three-quarter view. Not looked into.
11. `CarModel.bounds` gave the same length (±1.6975) for roadster, retroCoupe and microVan; on the Micro Van the footprint reaches well past the front bumper, so a ground shadow made from bounds overshoots.
12. Closest match for a tiny round two-seat bubble car was the Micro Van, which reads as a tall box van. Under "no new bodies" this may only be a note: perhaps a roof/back option that makes it a short two-seat city car.
