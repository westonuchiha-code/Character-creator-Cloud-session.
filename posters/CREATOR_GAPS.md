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
13. Striped socks, and thigh-high socks (plain and striped). Photo: purple and grey striped thigh-highs with shorts.
14. A crop tee keeps its own colour under an open jacket: with jacket_crop_denim or jacket_crop_bomber worn open over top_crop_tee, the tee came out in the jacket's colour whatever was set for `top`.
15. A move: standing, leaning back on a car's nose, both hands resting on the bonnet behind the hips. And one: standing close to a car, peeking in a side window, palms on the glass.
16. A way to rest a hand on a surface of another model (a car's bonnet or window), so hands are not placed by eye.
17. Twin round headlights (roundTwin) on the Retro Coupe and the Micro Van ("needs wider headlight sockets").
