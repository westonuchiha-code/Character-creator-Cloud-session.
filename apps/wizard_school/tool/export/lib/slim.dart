/// Keeps only the moves the game plays in a character's exported file
/// (the creator writes them all: 599 clips, 19 MB). Nothing else in the
/// file changes.
library;

import 'dart:convert';
import 'dart:typed_data';

typedef _Json = Map<String, Object?>;

Uint8List keepClips(Uint8List glb, Set<String> keep) {
  final d = ByteData.sublistView(glb);
  final jsonLength = d.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + jsonLength))) as _Json;
  final bin = Uint8List.sublistView(glb, 28 + jsonLength);
  List<_Json> list(String k) => ((j[k] as List?) ?? const []).cast<_Json>();

  final clips = [
    for (final a in list('animations'))
      if (keep.contains(a['name'])) a,
  ];
  final missing = keep.difference({for (final a in clips) a['name']});
  if (missing.isNotEmpty) throw StateError('no such moves: $missing');
  j['animations'] = clips;
  final extras = j['extras'] as _Json?;
  final about = extras?['clips'];
  if (about is Map) about.removeWhere((k, _) => !keep.contains(k));

  // The lists still used, renumbered.
  final accessors = list('accessors'), views = list('bufferViews');
  final usedAccessors = <int, int>{}, usedViews = <int, int>{};
  int accessor(Object? i) =>
      usedAccessors.putIfAbsent(i! as int, () => usedAccessors.length);
  int view(Object? i) =>
      usedViews.putIfAbsent(i! as int, () => usedViews.length);
  for (final m in list('meshes')) {
    for (final p in (m['primitives']! as List).cast<_Json>()) {
      if (p['indices'] != null) p['indices'] = accessor(p['indices']);
      for (final set in [
        p['attributes'],
        ...((p['targets'] as List?) ?? const []),
      ]) {
        final s = set as Map;
        for (final k in s.keys.toList()) {
          s[k] = accessor(s[k]);
        }
      }
    }
  }
  for (final s in list('skins')) {
    if (s['inverseBindMatrices'] != null) {
      s['inverseBindMatrices'] = accessor(s['inverseBindMatrices']);
    }
  }
  for (final a in clips) {
    for (final s in (a['samplers']! as List).cast<_Json>()) {
      s['input'] = accessor(s['input']);
      s['output'] = accessor(s['output']);
    }
  }
  j['accessors'] = [
    for (final i in usedAccessors.keys)
      {
        ...accessors[i],
        if (accessors[i]['bufferView'] != null)
          'bufferView': view(accessors[i]['bufferView']),
      },
  ];
  for (final i in list('images')) {
    if (i['bufferView'] != null) i['bufferView'] = view(i['bufferView']);
  }
  final out = BytesBuilder();
  final newViews = <_Json>[];
  for (final i in usedViews.keys) {
    final v = views[i];
    final at = (v['byteOffset'] as int?) ?? 0, n = v['byteLength']! as int;
    newViews.add({...v, 'byteOffset': out.length});
    out.add(Uint8List.sublistView(bin, at, at + n));
    while (out.length % 4 != 0) {
      out.addByte(0);
    }
  }
  j['bufferViews'] = newViews;
  j['buffers'] = [
    {'byteLength': out.length},
  ];
  final body = out.toBytes();
  final text = utf8.encode(jsonEncode(j));
  final n = (text.length + 3) & ~3;
  final file = Uint8List(28 + n + body.length)
    ..fillRange(20, 20 + n, 0x20)
    ..setAll(20, text)
    ..setAll(28 + n, body);
  ByteData.sublistView(file)
    ..setUint32(0, 0x46546C67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, file.length, Endian.little)
    ..setUint32(12, n, Endian.little)
    ..setUint32(16, 0x4E4F534A, Endian.little)
    ..setUint32(20 + n, body.length, Endian.little)
    ..setUint32(24 + n, 0x004E4942, Endian.little);
  return file;
}
