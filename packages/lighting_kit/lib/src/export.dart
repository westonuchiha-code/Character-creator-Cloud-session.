/// The lighting set as files: `lighting.json` (every look, shot set-up
/// and fixture, and how the shadows go) and `shadow_blots.png` (the
/// shadows' picture). One set for every game and video: the same file
/// whichever creator wrote it, so a game keeps one copy.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'fixtures.dart';
import 'look.dart';
import 'looks.dart';
import 'shadow.dart';
import 'shots.dart';

/// The set's kind (its Asset Locker kind too) and version.
const lightingSetKind = 'lighting_set';
const lightingSetVersion = 1;

/// The files' names.
const lightingSetFile = 'lighting.json', shadowBlotsFile = 'shadow_blots.png';

/// Every look and shot set-up by id.
LightingLook? lightingLookById(String id) =>
    [...lightingLooks, ...lightingShots].where((l) => l.id == id).firstOrNull;

/// A fixture by id.
LightFixture? lightFixtureById(String id) =>
    lightFixtures.where((f) => f.id == id).firstOrNull;

/// The whole set as JSON (EXPORTS.md, "Lighting", says what each number
/// means and gives the sums).
Map<String, Object?> lightingSetJson() => {
  'kind': lightingSetKind,
  'version': lightingSetVersion,
  'units': {
    'turn':
        'degrees round from -z, clockwise from above: where the light '
        'comes from (90: +x, 180: +z)',
    'height': 'degrees over the horizon (below 0: from under)',
    'lookLights': 'subject radii from the subject\'s middle (at, aim, range)',
    'fixtureLights': 'metres from the fixture\'s spot, facing +z',
    'fog': 'metres',
    'time': 'seconds',
  },
  'looks': [for (final l in lightingLooks) l.toJson()],
  'shots': [for (final l in lightingShots) l.toJson()],
  'fixtures': [for (final f in lightFixtures) f.toJson()],
  'shadow': {
    'file': shadowBlotsFile,
    'blend': 'multiply',
    'blots': [for (final b in ShadowBlot.values) b.name],
    'blotSize': shadowSize,
    'lift': shadowLift,
    'deep': [shadowDeep.$1, shadowDeep.$2, shadowDeep.$3],
  },
};

/// The set read back from its JSON: (looks, shots, fixtures).
(List<LightingLook>, List<LightingLook>, List<LightFixture>) readLightingSet(
  Map j,
) {
  List<LightingLook> looks(String key) => [
    for (final l in (j[key] as List?) ?? const [])
      if (l is Map) LightingLook.fromJson(l),
  ];
  return (
    looks('looks'),
    looks('shots'),
    [
      for (final f in (j['fixtures'] as List?) ?? const [])
        if (f is Map) LightFixture.fromJson(f),
    ],
  );
}

/// `lighting.json`'s bytes.
Uint8List lightingSetBytes() => Uint8List.fromList(
  utf8.encode(const JsonEncoder.withIndent(' ').convert(lightingSetJson())),
);

/// `shadow_blots.png`'s bytes.
Uint8List shadowBlotsPng() => _png(shadowPixels(), shadowSize, shadowSize * 4);

/// Writes the set's files into [dir]; their paths.
List<String> writeLightingSet(Directory dir) {
  dir.createSync(recursive: true);
  final json = File('${dir.path}${Platform.pathSeparator}$lightingSetFile')
    ..writeAsBytesSync(lightingSetBytes());
  final png = File('${dir.path}${Platform.pathSeparator}$shadowBlotsFile')
    ..writeAsBytesSync(shadowBlotsPng());
  return [json.path, png.path];
}

/// A plain RGB PNG of ARGB pixels.
Uint8List _png(Uint32List argb, int w, int h) {
  final raw = Uint8List(h * (1 + w * 3));
  var o = 0;
  for (var y = 0; y < h; y++) {
    raw[o++] = 0;
    for (var x = 0; x < w; x++) {
      final c = argb[y * w + x];
      raw[o++] = (c >> 16) & 255;
      raw[o++] = (c >> 8) & 255;
      raw[o++] = c & 255;
    }
  }
  final out = BytesBuilder();
  out.add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = [...ascii.encode(type), ...data];
    final len = ByteData(4)..setUint32(0, data.length);
    final crc = ByteData(4)..setUint32(0, _crc(body));
    out
      ..add(len.buffer.asUint8List())
      ..add(body)
      ..add(crc.buffer.asUint8List());
  }

  final head = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  chunk('IHDR', head.buffer.asUint8List());
  chunk('IDAT', zlib.encode(raw));
  chunk('IEND', const []);
  return out.toBytes();
}

final _crcTable = () {
  final t = Uint32List(256);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = c & 1 != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    t[n] = c;
  }
  return t;
}();

int _crc(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 255] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}
