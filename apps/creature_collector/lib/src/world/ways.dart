/// How the areas out of doors join: where a road leaves one, and where it
/// comes in to the next.
library;

/// Which way a road goes out of its area (north is where -z is).
enum Out {
  north(0, -1),
  south(0, 1),
  east(1, 0),
  west(-1, 0);

  const Out(this.dx, this.dz);
  final double dx, dz;
}

/// One end: the area (its file), the marked spot in the middle of the road's
/// end, and the way out there.
typedef End = ({String place, String spot, Out out});

/// Both ends of every road there is, each walked both ways. A new area is
/// its file in `placeFiles` and a row here.
const ways = <(End, End)>[
  (
    (place: 'town', spot: 'exit_0', out: Out.north),
    (place: 'road_1', spot: 'exit_0', out: Out.south),
  ),
  (
    (place: 'road_1', spot: 'exit_1', out: Out.north),
    (place: 'town_2', spot: 'exit_0', out: Out.south),
  ),
];

/// Ends with nothing beyond them yet: you turn back there.
const closed = <End>[
  (place: 'town_2', spot: 'exit_1', out: Out.west),
  (place: 'town_2', spot: 'exit_2', out: Out.north),
];

/// How far to each side of its middle a road's end reaches, metres; and how
/// far inside the next area you are put down.
const roadReach = 8.0, roadIn = 1.2;
