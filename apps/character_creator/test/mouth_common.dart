// A thing put in a character's mouth as a game does it, from the two
// exported files alone (EXPORTS.md, "In the mouth"): shared by the check
// (mouth_hold_test.dart) and its sheet (tool/mouth_sheet_test.dart).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:item_kit/item_kit.dart';

/// Plain item [kind] in colourway [way], as exported.
Uint8List plainGlb(String kind, String way) {
  final k = plainKind(kind)!;
  return exportItemGlb(
    buildItemModel(
      ItemKit.repair(
        GameItemDesign(
          name: k.label,
          family: k.family,
          parts: {'${k.family}Kind': k.id, '${k.family}Way': '$kind.$way'},
        ),
      ),
      FacetLook.ps1,
    ),
  );
}

/// [glb] with other JSON.
Uint8List withJson(Uint8List glb, Map<String, Object?> json) {
  final bd = ByteData.sublistView(glb);
  final old = bd.getUint32(12, Endian.little);
  final j = utf8.encode(jsonEncode(json)).toList();
  while (j.length % 4 != 0) {
    j.add(0x20);
  }
  final rest = glb.sublist(20 + old);
  final out = Uint8List(20 + j.length + rest.length)
    ..setAll(0, glb.sublist(0, 20))
    ..setAll(20, j)
    ..setAll(20 + j.length, rest);
  ByteData.sublistView(out)
    ..setUint32(8, out.length, Endian.little)
    ..setUint32(12, j.length, Endian.little);
  return out;
}

/// [glb] showing face picture [name], as a game swaps it.
Uint8List withFace(Uint8List glb, String name) {
  final json = glbJson(glb)!;
  final faces = (json['extras'] as Map)['faces'] as Map;
  final texture = (faces['textures'] as Map)[name];
  if (texture == null) throw ArgumentError.value(name, 'name', 'no such face');
  for (final m in (json['materials'] as List).cast<Map>()) {
    if (m['name'] == faces['material']) {
      ((m['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map)['index'] =
          texture;
    }
  }
  return withJson(glb, json);
}

/// The node named [name] in [glb]'s JSON.
Map nodeIn(Uint8List glb, String name) => (glbJson(glb)!['nodes'] as List)
    .cast<Map>()
    .firstWhere((n) => n['name'] == name);

Vector3 _v(Object? l) {
  final v = (l as List).cast<num>();
  return Vector3(v[0].toDouble(), v[1].toDouble(), v[2].toDouble());
}

/// Puts [item] (from [itemGlb]) on the `mouth` node of [character] (from
/// [glb]): the item's `inMouth`, times the node's `gearScale`.
void putInMouth(Node character, Uint8List glb, Node item, Uint8List itemGlb) {
  final m = (glbJson(itemGlb)!['extras'] as Map)['inMouth'] as Map;
  final g = ((nodeIn(glb, 'mouth')['extras'] as Map)['gearScale'] as num)
      .toDouble();
  final q = (m['rotation'] as List).cast<num>();
  item
    ..position = _v(m['position']) * g
    ..rotation = Quaternion(
      q[0].toDouble(),
      q[1].toDouble(),
      q[2].toDouble(),
      q[3].toDouble(),
    )
    ..scale = Vector3.all(g);
  Node? at;
  character.visit(Matrix4.identity(), (n, _) {
    if (n.name == 'mouth') at = n;
  });
  at!.children.add(item);
}
