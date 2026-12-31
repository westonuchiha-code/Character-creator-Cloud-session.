# How the maps have to work

The owner, 2026-12-31: "Understanding the layouts is going to be extremely
important throughout the process of making this ... it has sections where you
can and can't pass to get progression in the game, there's also specific paths
you need to take in caves and stuff, I just want to make sure we're paying
attention."

Read from the strategy guide's maps, in our own words. Look at its own map
of a place before building that place. Its pictures and
names stay out of the repository.

## The guide is for style and feel, not for exact layouts

The owner, 2026-12-31: "We are making a 3D game there is no top left corner or
whatever. It's a 3D room. Our room will not be laid out exactly the same way
because we are making a 3D game. We're using the room guides as style guides
and aesthetic guides, not as guides for an exact layout, because the layouts
you're looking at are for a top-down 2D game, we are making a third person 3D
game."

- From the guide: what kind of place it is, what belongs in it, who is there,
  how full or empty it feels, and the one thing that makes it itself.
- Never from the guide: which corner or wall a thing is on.
- Ours is laid out for somebody walking in with the camera behind them:
  - coming in at the door, the thing the room is about is in view;
  - things stand together as people use them (chairs at a table, seats at a
    television), with real walking space between the groups;
  - nothing tall where the camera has to be, and room to turn it;
  - room for a creature to walk beside you.
- For roads and caves the same: what is shut, what opens it, that there is a
  right way and dead ends worth walking, all carry over. The place is ours.

A cave is a giant maze (the owner, 2026-12-31: "you can think of things like
the cave as a giant Maze and you can recreate the layout but you're going to
recreate it with the idea of redesigning the maze in 3D"). So a cave does keep
the guide's maze: which way leads on, which ladders join, where the dead ends
are. What is redesigned is the place itself: real heights, drops, bends that
hide what is next, landmarks to steer by, and width for the camera and a
creature beside you.

## What closes a way, and what opens it

| What is in the way | What opens it |
|---|---|
| the way out of the first town | having your first creature |
| the shop will not serve you yet | the errand between the second town and the lab |
| somebody standing in the road out of a town | beating that town's leader, or a job done elsewhere |
| a small tree | a field skill, usable only with the right badge |
| water | a later field skill |
| boulders | a later field skill |
| a dark cave | a light skill (it can be done without: the walls show faintly) |
| guards at four gates round the biggest city | a drink bought in another city |
| a huge creature asleep on the road, in two places | an instrument, given for a rescue in the tower |
| the downhill road | a bicycle, from a voucher in another town |
| a ghost on the tower's stairs | a device won in the hideout under the arcade |
| lifts and office doors | a key found on another floor |
| a locked leader's hall | a key in the ruined house's basement |
| the last road | every badge, checked by guards |
| the last cave | finishing the game |

So a closed way is SEEN long before it opens, and what opens it is somewhere
else. A new skill sends you back to places already passed.

## How a road is laid out

- It bends between ledges, trees, fences and water; hardly ever a straight run.
- Long grass lies across the way or beside it, so walking through is a choice
  in some places and not in others.
- People who fight stand where the way narrows.
- Some ways are one way only: past a point you cannot go back as you came.
- A closed side of an early road (trees) is a second road later, with its own
  houses and a tunnel that joins two far parts of the map.
- Where a road is shut, a tunnel under it goes round.
- A place to heal stands right before a big cave.

## How a cave is laid out

- Several floors joined by pairs of ladders. A floor below may be separate
  pieces that never meet: the only way from one to the next is up and down
  the right ladders.
- One right way through, and dead ends that hold something worth finding.
- Raised ground is reached only by its own steps.
- The puzzles, one kind to a place: boulders dropped down holes to slow a
  river; boulders on plates that hold doors open; floor pads that push you
  along; pads that carry you between rooms; switches that open some doors
  and shut others; a hole to jump down where no stairs go.

## Before building any road, town, cave or big building

1. Its map in the guide, enlarged, walked with a finger from way in to way out.
2. Our own plan for a 3D place first: the right way, the dead ends and what is in them, every
   ladder's pair, everything that is shut and what opens it.
3. The plan to the owner before anything is modelled.
4. A test that walks it: shut things shut, the end cannot be reached; opened
   in the right order, it can; and nobody can get stuck for good.
5. In the export every closed thing has its own name, so the game can open it.
