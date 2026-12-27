import 'room_rows.dart';

// The Surroundings page: the far backdrop, pole wires and walls.
void main() => walkRooms(
  const {'Ground'},
  which: (c) => c == 'surround',
  more: () => [roadArea(), closedInArea()],
);
