// A low-poly figure's exported file with the hands a move is posed for on
// it, as a game puts them there (EXPORTS.md, Hands): for the pictures of
// the moves.
import 'dart:convert';
import 'dart:typed_data';

/// The hand shapes [clip] of [glb] shows [at] seconds in (`L`, `R`): its
/// `hands`, and each of its `handChanges` up to then.
Map<String, String> handsAt(Uint8List glb, String clip, double at) {
  final a = (_json(glb)['animations'] as List).cast<Map>().firstWhere(
    (a) => a['name'] == clip,
  );
  final e = a['extras'] as Map;
  return {
    ...(e['hands'] as Map).cast<String, String>(),
    for (final c in (e['handChanges'] as List? ?? const []).cast<Map>())
      if ((c['at'] as num) <= at + 1e-6)
        c['hand'] as String: c['shape'] as String,
  };
}

final _hand = RegExp(r'^mesh_hand_([LR])_(\w+)$');

/// [glb] with [hands] shown in place of the others.
Uint8List withHands(Uint8List glb, Map<String, String> hands) {
  final json = _json(glb);
  for (final n in (json['nodes'] as List).cast<Map<String, Object?>>()) {
    final e = n['extras'];
    if (e is Map && e['oldNameOf'] != null) continue;
    // (by its name: the hand the file comes with carries no `part`)
    final hand = _hand.firstMatch('${n['name']}');
    if (hand == null) continue;
    final on = hands[hand[1]] == hand[2];
    n['skin'] = on ? 0 : 1;
    n['extensions'] = {
      'KHR_node_visibility': {'visible': on},
    };
  }
  final text = utf8.encode(jsonEncode(json)).toList();
  while (text.length % 4 != 0) {
    text.add(0x20);
  }
  final was = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final rest = Uint8List.sublistView(glb, 20 + was);
  final out = Uint8List(20 + text.length + rest.length);
  ByteData.sublistView(out)
    ..setUint32(0, 0x46546C67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, out.length, Endian.little)
    ..setUint32(12, text.length, Endian.little)
    ..setUint32(16, 0x4E4F534A, Endian.little);
  out
    ..setAll(20, text)
    ..setAll(20 + text.length, rest);
  return out;
}

Map<String, Object?> _json(Uint8List glb) => jsonDecode(
  utf8.decode(
    Uint8List.sublistView(
      glb,
      20,
      20 + ByteData.sublistView(glb).getUint32(12, Endian.little),
    ),
  ),
) as Map<String, Object?>;
