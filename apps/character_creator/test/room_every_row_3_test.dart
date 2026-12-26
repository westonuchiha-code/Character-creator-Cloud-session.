import 'room_rows.dart';

void main() => walkRooms(const {
  'Ground',
}, which: (c) => c != 'buildings' && c != 'surround');
