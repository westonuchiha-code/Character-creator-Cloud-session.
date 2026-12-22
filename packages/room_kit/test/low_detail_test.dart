// The low-detail round things (lib/src/low_detail.dart): the Room
// Creator's own are exactly as they were, the low ones far lighter with
// the same pictures.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// [p]'s triangles and a fingerprint of everything in it (positions,
/// normals, pictures' places, colours, triangles, materials, places).
(int, int) _print(RoomPart p) {
  var n = 0, h = 0;
  void mix(num v) => h = (h * 31 + (v * 1e5).round()) & 0x3fffffff;
  void walk(RoomPart p) {
    final m = p.mesh;
    if (m != null) {
      n += m.triangleCount;
      m.positions.forEach(mix);
      m.normals.forEach(mix);
      m.uvs.forEach(mix);
      for (final c in m.colors ?? <int>[]) {
        h = (h * 31 + c) & 0x3fffffff;
      }
      for (final i in m.indices) {
        h = (h * 31 + i) & 0x3fffffff;
      }
    }
    h = (h * 31 + p.material.hashCode) & 0x3fffffff;
    for (final v in [...p.position.storage, ...p.rotation.storage]) {
      mix(v);
    }
    p.children.forEach(walk);
  }

  walk(p);
  return (n, h);
}

/// The materials [p] draws with.
Set<String> _materials(RoomPart p) => {
  if (p.mesh != null && p.visible && p.mesh!.triangleCount > 0) p.material,
  for (final c in p.children) ..._materials(c),
};

void main() {
  // Taken before the low-detail versions were added.
  const before = {
    'fdDrink': (720, 91492870),
    'sdCan': (324, 954198294),
    'sdCanOpen': (324, 1005706562),
    'sdCanCrushed': (576, 861411447),
    'sdCanTall': (372, 655186017),
    'sdSixPack': (2088, 852359156),
    'sdCase': (28, 491627965),
    'sdGlass': (696, 407083588),
    'sdBottle': (792, 531171335),
    'sdBottle2L': (816, 353033446),
  };

  test('the Room Creator builds them exactly as before', () {
    for (final e in before.entries) {
      final t = roomObjectType(e.key)!;
      expect(_print(objectPart(t)), e.value, reason: e.key);
    }
  });

  test('low detail: far fewer triangles, the same pictures', () {
    for (final id in before.keys) {
      final t = roomObjectType(id)!;
      final full = objectPart(t), low = objectPart(t, low: true);
      final (nf, _) = _print(full);
      final (nl, _) = _print(low);
      expect(nl, lessThanOrEqualTo(nf), reason: id);
      if (id != 'sdCase') {
        expect(nl, lessThan(nf * 0.5), reason: '$id: $nl of $nf');
      }
      // (A can's pull tab is left out: its picture with it.)
      expect(
        _materials(low),
        _materials(full).difference({'tex:sd_tab'}),
        reason: id,
      );
      // And the Room Creator's stay full after.
      expect(_print(objectPart(t)), before[id], reason: '$id after');
    }
  });
}
