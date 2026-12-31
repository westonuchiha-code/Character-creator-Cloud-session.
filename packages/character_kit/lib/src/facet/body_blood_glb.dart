// The blood layer (body_blood.dart) put into a character's finished .glb,
// whichever creator wrote it, or into a garment's on the same skeleton:
// the second set of texture coordinates on every mesh of the body and
// what it wears, the pictures, a material each, and what is needed to
// use them in the file's extras. What was in the file stays as it was.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'blood_wear.dart';
import 'body_blood.dart';

/// A blood picture for a file: its id, its name for people, and its PNG
/// (grey, to be multiplied by a colour).
typedef BloodPicture = ({String id, String label, String note, Uint8List png});

/// The colours to multiply the pictures by: 0xRRGGBB, wet and dried.
typedef BloodColour = ({String id, int wet, int dried});

/// The name a mesh's worn blood has after its own.
const bloodCoverSuffix = '.blood';

/// The steps the creators' Blood fade row has (a game can use any
/// opacity).
const bloodFadeSteps = [1.0, 0.75, 0.5, 0.25];

/// How far worn blood stands off what it is on, metres.
const bloodCoverLift = 0.0012;

const _glbMagic = 0x46546C67, _jsonChunk = 0x4E4F534A, _binChunk = 0x004E4942;

class _Glb {
  _Glb(Uint8List file) {
    final d = ByteData.sublistView(file);
    if (d.getUint32(0, Endian.little) != _glbMagic) {
      throw const FormatException('Not a .glb');
    }
    var at = 12;
    while (at + 8 <= file.length) {
      final n = d.getUint32(at, Endian.little);
      final kind = d.getUint32(at + 4, Endian.little);
      final chunk = Uint8List.sublistView(file, at + 8, at + 8 + n);
      if (kind == _jsonChunk) {
        json = (jsonDecode(utf8.decode(chunk)) as Map).cast<String, Object?>();
      } else if (kind == _binChunk) {
        bin = chunk;
      }
      at += 8 + n;
    }
    for (final v in list('bufferViews')) {
      final from = (v['byteOffset'] as int?) ?? 0;
      views.add(
        Uint8List.sublistView(bin, from, from + (v['byteLength']! as int)),
      );
    }
  }

  late final Map<String, Object?> json;
  Uint8List bin = Uint8List(0);

  /// Every buffer view's bytes; written back one after another.
  final views = <Uint8List>[];

  List<Map<String, Object?>> list(String key) =>
      ((json[key] ??= <Object?>[]) as List).cast<Map<String, Object?>>();
  List<Object?> raw(String key) => (json[key] ??= <Object?>[]) as List<Object?>;

  int view(Uint8List bytes, {int? target}) {
    raw('bufferViews').add(<String, Object?>{
      'buffer': 0,
      'byteLength': bytes.length,
      'target': ?target,
    });
    views.add(bytes);
    return views.length - 1;
  }

  static int _size(int type) => switch (type) {
    5120 || 5121 => 1,
    5122 || 5123 => 2,
    _ => 4,
  };
  static int _parts(String type) =>
      const {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[type]!;

  /// An accessor's items, each its own bytes' place in its view.
  (Uint8List, int start, int stride, int item) _items(int a) {
    final acc = list('accessors')[a];
    final v = acc['bufferView']! as int;
    final item =
        _size(acc['componentType']! as int) * _parts(acc['type']! as String);
    return (
      views[v],
      (acc['byteOffset'] as int?) ?? 0,
      (list('bufferViews')[v]['byteStride'] as int?) ?? item,
      item,
    );
  }

  List<double> numbers(int a) {
    final acc = list('accessors')[a];
    final (bytes, start, stride, _) = _items(a);
    final type = acc['componentType']! as int, size = _size(type);
    final n = _parts(acc['type']! as String), count = acc['count']! as int;
    final d = ByteData.sublistView(bytes);
    double at(int o) => switch (type) {
      5120 => d.getInt8(o).toDouble(),
      5121 => d.getUint8(o).toDouble(),
      5122 => d.getInt16(o, Endian.little).toDouble(),
      5123 => d.getUint16(o, Endian.little).toDouble(),
      5125 => d.getUint32(o, Endian.little).toDouble(),
      _ => d.getFloat32(o, Endian.little),
    };
    return [
      for (var i = 0; i < count; i++)
        for (var k = 0; k < n; k++) at(start + i * stride + k * size),
    ];
  }

  /// Accessor [a] with the items [from] names, in its place (nothing
  /// else uses it) or as a new one.
  void pick(int a, List<int> from) {
    final (bytes, start, stride, item) = _items(a);
    final out = Uint8List(from.length * item);
    for (var i = 0; i < from.length; i++) {
      final o = start + from[i] * stride;
      out.setRange(i * item, i * item + item, bytes, o);
    }
    final acc = list('accessors')[a];
    acc
      ..['bufferView'] = view(out, target: 34962)
      ..['count'] = from.length
      ..remove('byteOffset');
  }

  int accessor(
    Uint8List bytes,
    int componentType,
    int count,
    String type, {
    int? target,
    Map<String, Object?> more = const {},
  }) {
    raw('accessors').add(<String, Object?>{
      'bufferView': view(bytes, target: target),
      'componentType': componentType,
      'count': count,
      'type': type,
      ...more,
    });
    return raw('accessors').length - 1;
  }

  int indices(List<int> idx, int corners) {
    final big = corners > 65535;
    return accessor(
      (big ? Uint32List.fromList(idx) : Uint16List.fromList(idx)).buffer
          .asUint8List(),
      big ? 5125 : 5123,
      idx.length,
      'SCALAR',
      target: 34963,
    );
  }

  /// The file, holding only the views something uses.
  Uint8List write() {
    final used = <int>{
      for (final a in list('accessors'))
        if (a['bufferView'] case final int v) v,
      for (final i in list('images'))
        if (i['bufferView'] case final int v) v,
    };
    final data = BytesBuilder(copy: false);
    final to = <int, int>{};
    final kept = <Object?>[];
    for (final (i, v) in list('bufferViews').indexed) {
      if (!used.contains(i)) continue;
      while (data.length % 4 != 0) {
        data.addByte(0);
      }
      to[i] = kept.length;
      kept.add({...v, 'byteOffset': data.length});
      data.add(views[i]);
    }
    while (data.length % 4 != 0) {
      data.addByte(0);
    }
    for (final key in const ['accessors', 'images']) {
      for (final e in list(key)) {
        if (e['bufferView'] case final int v) e['bufferView'] = to[v];
      }
    }
    json['bufferViews'] = kept;
    final body = data.takeBytes();
    json['buffers'] = [
      {'byteLength': body.length},
    ];
    final text = utf8.encode(jsonEncode(json)).toList();
    while (text.length % 4 != 0) {
      text.add(0x20);
    }
    final out = BytesBuilder(copy: false);
    void u32(int v) => out.add(
      (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
    );
    u32(_glbMagic);
    u32(2);
    u32(12 + 8 + text.length + 8 + body.length);
    u32(text.length);
    u32(_jsonChunk);
    out.add(text);
    u32(body.length);
    u32(_binChunk);
    out.add(body);
    return out.takeBytes();
  }
}

/// Where a skeleton's joints are as its meshes are bound (by the names
/// every character has), the top of its head, and its attach points
/// (each its joint and its place): what a mesh is laid out by.
class BloodFrame {
  const BloodFrame(
    this.joints, {
    this.headTop,
    this.mouth,
    this.brows,
    this.attach = const {},
  });
  final Map<String, BodyPoint> joints;
  final BodyPoint? headTop;

  /// How far under its `face` point the mouth is, and over it the brows.
  final double? mouth, brows;
  final Map<String, (String joint, BodyPoint at)> attach;

  /// A character's .glb's (null: no such skeleton in it).
  static BloodFrame? of(Uint8List glb) => _of(_Glb(glb));

  static BloodFrame? _of(_Glb g) {
    final nodes = g.list('nodes'), skins = g.list('skins');
    if (skins.isEmpty) return null;
    String nameOf(int node) => nodes[node]['name'] as String? ?? '';
    final rest = <String, BodyPoint>{};
    final skin = skins.first;
    if (skin['inverseBindMatrices'] case final int a) {
      final m = g.numbers(a);
      for (final (k, j) in (skin['joints']! as List).cast<int>().indexed) {
        final n = nameOf(j);
        if (bodyBloodPart(n) == null) continue;
        double v(int c, int r) => m[k * 16 + c * 4 + r];
        double at(int c) =>
            -(v(c, 0) * v(3, 0) + v(c, 1) * v(3, 1) + v(c, 2) * v(3, 2));
        rest[n] = (at(0), at(1), at(2));
      }
    }
    if (rest.length < 17) return null;
    final attach = <String, (String, BodyPoint)>{};
    double? mouth, brows;
    for (final n in nodes) {
      final joint = rest[n['name']];
      if (joint == null) continue;
      for (final c in ((n['children'] as List?) ?? const []).cast<int>()) {
        final point = (nodes[c]['extras'] as Map?)?['attach'];
        if (point is! String) continue;
        if ((nodes[c]['extras']! as Map)['mouthBelow'] case final num m) {
          mouth = m.toDouble();
        }
        if ((nodes[c]['extras']! as Map)['browAbove'] case final num m) {
          brows = m.toDouble();
        }
        final t = ((nodes[c]['translation'] as List?) ?? const [0, 0, 0])
            .cast<num>();
        attach[point] = (
          n['name']! as String,
          (joint.$1 + t[0], joint.$2 + t[1], joint.$3 + t[2]),
        );
      }
    }
    return BloodFrame(
      rest,
      headTop: attach['head_top']?.$2,
      mouth: mouth,
      brows: brows,
      attach: attach,
    );
  }
}

double _linear(int c) {
  final v = c / 255;
  return v <= 0.04045
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
}

/// [rgb] (0xRRGGBB) as a glTF `baseColorFactor`.
List<double> bloodFactor(int rgb) => [
  for (final s in const [16, 8, 0])
    double.parse(_linear((rgb >> s) & 255).toStringAsFixed(4)),
  1,
];

/// [file] (a character's .glb, or a garment's on a character's skeleton)
/// with the blood layer in it: [pictures] and [colours] to switch between
/// ([pictures] empty: only the coordinates, for a garment that goes on a
/// character that has them), and [worn] shown on it as meshes of their
/// own. [footprints]: the picture of the prints it leaves (grey, to tint)
/// and what is said of them. [frame]: the skeleton a file without one is
/// worn on (a hat's, which hangs on an attach point); without it such a
/// file comes back as it is.
Uint8List withBodyBlood(
  Uint8List file, {
  required List<BloodPicture> pictures,
  required List<BloodColour> colours,
  BloodWear? worn,
  BloodFrame? frame,
  ({Uint8List png, Map<String, Object?> data})? footprints,
}) {
  final g = _Glb(file);
  final nodes = g.list('nodes'), skins = g.list('skins');
  final on = BloodFrame._of(g) ?? frame;
  if (on == null) return file;
  final parent = <int, int>{
    for (final (i, n) in nodes.indexed)
      for (final c in (n['children'] as List?) ?? const []) c as int: i,
  };
  String nameOf(int node) => nodes[node]['name'] as String? ?? '';
  // (A helper bone's corners are on the body's joint it hangs from.)
  String jointOf(int node) {
    int? at = node;
    while (at != null && bodyBloodPart(nameOf(at)) == null) {
      at = parent[at];
    }
    return at == null ? 'hips' : nameOf(at);
  }

  final map = BodyBloodMap(
    on.joints,
    headTop: on.headTop,
    eyes: on.attach['face']?.$2,
    mouth: on.mouth,
    brows: on.brows,
  );

  final uses = <int, int>{};
  for (final m in g.list('meshes')) {
    for (final p in (m['primitives']! as List).cast<Map<String, Object?>>()) {
      for (final a in [...(p['attributes']! as Map).values, p['indices']]) {
        if (a is int) uses[a] = (uses[a] ?? 0) + 1;
      }
    }
  }
  final skinOf = <int, int>{}, shown = <int>{}, nodeOf = <int, List<int>>{};
  final hungOn = <int, (String, BodyPoint)>{};
  for (final (i, n) in nodes.indexed) {
    final m = n['mesh'];
    if (m is! int) continue;
    if (n['skin'] case final int s) {
      skinOf.putIfAbsent(m, () => s);
    } else {
      final at = on.attach[(n['extras'] as Map?)?['attach']];
      if (at == null || skins.isNotEmpty) continue;
      hungOn[m] = at;
    }
    (nodeOf[m] ??= []).add(i);
    final vis = (n['extensions'] as Map?)?['KHR_node_visibility'] as Map?;
    if (vis?['visible'] != false) shown.add(m);
  }

  final wornPicture = worn == null
      ? null
      : pictures.where((p) => p.id == worn.look).firstOrNull;
  final wornColour = worn == null
      ? null
      : colours.where((c) => c.id == worn.colour).firstOrNull ?? colours.first;

  var added = 0;
  // (The blood takes the light as what it is on does.)
  var paintedLight = false;
  final covered = <String>[];
  final covers = <(int mesh, List<Map<String, Object?>>)>[];
  final meshes = g.list('meshes');
  for (final (mi, mesh) in meshes.indexed) {
    final s = skinOf[mi], hung = hungOn[mi];
    if (s == null && hung == null) continue;
    final joints = [
      if (s != null)
        for (final j in (skins[s]['joints']! as List).cast<int>()) jointOf(j),
    ];
    var any = false;
    final over = <Map<String, Object?>>[];
    for (final p
        in (mesh['primitives']! as List).cast<Map<String, Object?>>()) {
      final attrs = (p['attributes']! as Map).cast<String, Object?>();
      final ja = attrs['JOINTS_0'], wa = attrs['WEIGHTS_0'];
      if (p['indices'] is! int) continue;
      if (hung == null && (ja is! int || wa is! int)) continue;
      final pos = g.numbers(attrs['POSITION']! as int);
      if (hung != null) {
        final (x, y, z) = hung.$2;
        for (var i = 0; i < pos.length; i += 3) {
          pos[i] += x;
          pos[i + 1] += y;
          pos[i + 2] += z;
        }
      }
      final jn = hung == null ? g.numbers(ja! as int) : const <double>[];
      final wt = hung == null ? g.numbers(wa! as int) : const <double>[];
      final idx = [for (final v in g.numbers(p['indices']! as int)) v.toInt()];
      String held(int i) {
        if (hung != null) return hung.$1;
        final sum = <String, double>{};
        for (var k = i * 4; k < i * 4 + 4; k++) {
          if (wt[k] <= 0) continue;
          final n = joints[jn[k].toInt()];
          sum[n] = (sum[n] ?? 0) + wt[k];
        }
        var best = 'hips', most = 0.0;
        for (final e in sum.entries) {
          if (e.value > most) (best, most) = (e.key, e.value);
        }
        return best;
      }

      final laid = map.lay(pos, idx, held);
      final n = pos.length ~/ 3;
      if (laid.from.length > n) {
        // (Corners on a join are doubled: every picture, joint and
        // colour of theirs with them.)
        for (final key in attrs.keys.toList()) {
          final a = attrs[key]! as int;
          if ((uses[a] ?? 0) > 1) {
            g.raw('accessors').add({...g.list('accessors')[a]});
            attrs[key] = g.raw('accessors').length - 1;
          }
          g.pick(attrs[key]! as int, laid.from);
        }
        p['indices'] = g.indices(laid.indices, laid.from.length);
        if (shown.contains(mi)) added += laid.from.length - n;
      }
      attrs['TEXCOORD_1'] = g.accessor(
        laid.uvs.buffer.asUint8List(),
        5126,
        laid.from.length,
        'VEC2',
        target: 34962,
      );
      p['attributes'] = attrs;
      any = true;
      if (p['material'] case final int m) {
        final e = g.list('materials')[m]['extensions'] as Map?;
        if (e?['KHR_materials_unlit'] != null) paintedLight = true;
      }
      if (wornPicture == null) continue;
      over.add(_cover(g, p, laid));
    }
    if (!any) continue;
    covered.add(mesh['name'] as String? ?? '');
    if (over.isNotEmpty) covers.add((mi, over));
  }
  if (covered.isEmpty) return file;

  // The pictures, and a material each.
  void extension(String name) {
    final e = g.raw('extensionsUsed');
    if (!e.contains(name)) e.add(name);
  }

  final looks = <String, Object?>{};
  int? wornMaterial;
  if (pictures.isNotEmpty) {
    if (paintedLight) extension('KHR_materials_unlit');
    final samplers = g.raw('samplers');
    samplers.add({
      'magFilter': 9728,
      'minFilter': 9728,
      'wrapS': 33071,
      'wrapT': 33071,
    });
    final sampler = samplers.length - 1;
    Map<String, Object?> material(
      String name,
      int texture,
      int colour,
      int co, [
      double opacity = 1,
    ]) => {
      'name': name,
      'pbrMetallicRoughness': {
        'baseColorTexture': {'index': texture, 'texCoord': co},
        'baseColorFactor': [...bloodFactor(colour).take(3), opacity],
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      // (Blended, so its factor's alpha fades it.)
      'alphaMode': 'BLEND',
      'doubleSided': true,
      'extras': {
        'clear': {'tint': 0, 'cover': opacity, 'edge': 0, 'shine': 0},
      },
      if (paintedLight)
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
    };
    for (final p in pictures) {
      g.raw('images').add({
        'name': 'blood_${p.id}',
        'mimeType': 'image/png',
        'bufferView': g.view(p.png),
      });
      final image = g.raw('images').length - 1;
      g.raw('textures').add({
        'name': 'blood_${p.id}',
        'source': image,
        'sampler': sampler,
      });
      final texture = g.raw('textures').length - 1;
      g
          .raw('materials')
          .add(material('blood_${p.id}', texture, colours.first.wet, 1));
      looks[p.id] = {
        'label': p.label,
        'note': p.note,
        'image': image,
        'texture': texture,
        'material': g.raw('materials').length - 1,
      };
      if (identical(p, wornPicture)) {
        g
            .raw('materials')
            .add(
              material(
                'blood_worn',
                texture,
                worn!.dried ? wornColour!.dried : wornColour!.wet,
                0,
                worn.opacity,
              ),
            );
        wornMaterial = g.raw('materials').length - 1;
      }
    }
  }

  // What is worn: each mesh again, a hair off itself, in the blood.
  for (final (mi, prims) in covers) {
    for (final p in prims) {
      p['material'] = wornMaterial;
    }
    g.raw('meshes').add({
      'name': '${meshes[mi]['name']}$bloodCoverSuffix',
      'primitives': prims,
      'extras': {'part': 'blood', 'of': meshes[mi]['name']},
    });
    final cover = g.raw('meshes').length - 1;
    for (final ni in nodeOf[mi]!) {
      final n = nodes[ni];
      g.raw('nodes').add({
        'name': '${n['name'] ?? meshes[mi]['name']}$bloodCoverSuffix',
        'mesh': cover,
        'skin': ?n['skin'],
        'extensions': ?n['extensions'],
        'extras': {
          'blood': worn!.look,
          'of': n['name'],
          'depthBias':
              0.012 +
              ((((n['extras'] as Map?)?['depthBias'] as num?) ?? 0).toDouble()),
          if ((n['extras'] as Map?)?['visible'] == false) 'visible': false,
        },
      });
      final me = g.raw('nodes').length - 1;
      final up = n['skin'] == null ? ni : parent[ni];
      if (n['skin'] == null) n['children'] ??= <Object?>[];
      if (up != null) {
        (nodes[up]['children']! as List).add(me);
      } else {
        for (final s in g.list('scenes')) {
          final roots = s['nodes'] as List?;
          if (roots != null && roots.contains(ni)) roots.add(me);
        }
      }
    }
  }

  final all = ((g.json['extras'] ??= <String, Object?>{}) as Map)
      .cast<String, Object?>();
  if (all['vertices'] case final int v) all['vertices'] = v + added;
  all['blood'] = {
    'texCoord': 1,
    'size': [bodyBloodSize, bodyBloodSize],
    'filter': 'nearest',
    'blend': 'alpha',
    'fade': {'by': 'baseColorFactor alpha', 'steps': bloodFadeSteps},
    'light': 'scene',
    if (looks.isNotEmpty) 'looks': looks,
    'worn': ?worn?.toJson(),
    // (Each part's place in the pictures: x, y, width, height, and how
    // many texels go once round it.)
    if (pictures.length > 1)
      'parts': {
        for (final e in bodyBloodCells.entries)
          e.key: {
            'rect': [e.value.x, e.value.y, e.value.w, e.value.h],
            'around': e.value.around,
          },
      },
    if (pictures.length > 1)
      'colours': {
        for (final c in colours)
          c.id: {'wet': bloodFactor(c.wet), 'dried': bloodFactor(c.dried)},
      },
    'meshes': covered,
  };
  if (footprints != null) {
    g.raw('images').add({
      'name': 'footprints',
      'mimeType': 'image/png',
      'bufferView': g.view(footprints.png),
    });
    all['footprints'] = {
      'image': g.raw('images').length - 1,
      ...footprints.data,
    };
  }
  g.json['extras'] = all;
  return g.write();
}

/// [p] again a hair off itself, laid out in the blood pictures.
Map<String, Object?> _cover(
  _Glb g,
  Map<String, Object?> p,
  BodyBloodMesh laid,
) {
  final attrs = (p['attributes']! as Map).cast<String, Object?>();
  final pos = g.numbers(attrs['POSITION']! as int);
  final nor = g.numbers(attrs['NORMAL']! as int);
  final at = bloodCoverPlaces(pos, nor);
  final lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
  for (var i = 0; i < at.length; i++) {
    if (at[i] < lo[i % 3]) lo[i % 3] = at[i];
    if (at[i] > hi[i % 3]) hi[i % 3] = at[i];
  }
  return {
    'attributes': {
      ...attrs,
      'POSITION': g.accessor(
        at.buffer.asUint8List(),
        5126,
        at.length ~/ 3,
        'VEC3',
        target: 34962,
        more: {'min': lo, 'max': hi},
      ),
      'TEXCOORD_0': attrs['TEXCOORD_1'],
    }..remove('TEXCOORD_1'),
    'indices': p['indices'],
    'mode': ?p['mode'],
  };
}

/// [positions] a hair ([bloodCoverLift]) out along their normals.
Float32List bloodCoverPlaces(List<double> positions, List<double> normals) {
  final out = Float32List(positions.length);
  BloodLift(positions, normals).apply(positions, normals, out);
  return out;
}

/// Lifts a mesh a hair ([bloodCoverLift]) off itself: corners at one
/// place that face much the same way go together, so faces that meet
/// still meet. Which go together is worked out once, at rest.
class BloodLift {
  BloodLift(List<double> positions, List<double> normals) {
    final n = positions.length ~/ 3;
    final groups = <(int, int, int), List<int>>{};
    for (var i = 0; i < n; i++) {
      (groups[(
                (positions[i * 3] * 20000).round(),
                (positions[i * 3 + 1] * 20000).round(),
                (positions[i * 3 + 2] * 20000).round(),
              )] ??=
              [])
          .add(i);
    }
    _with = List.filled(n, const []);
    for (final group in groups.values) {
      for (final i in group) {
        _with[i] = [
          for (final j in group)
            if (normals[i * 3] * normals[j * 3] +
                    normals[i * 3 + 1] * normals[j * 3 + 1] +
                    normals[i * 3 + 2] * normals[j * 3 + 2] >=
                0.2)
              j,
        ];
      }
    }
  }

  late final List<List<int>> _with;

  /// Writes the lifted [positions] into [out]; [from] says which corner
  /// each of [out]'s is (null: the same ones).
  void apply(
    List<double> positions,
    List<double> normals,
    Float32List out, [
    List<int>? from,
  ]) {
    final n = out.length ~/ 3;
    for (var k = 0; k < n; k++) {
      final i = from == null ? k : from[k];
      var x = 0.0, y = 0.0, z = 0.0;
      for (final j in _with[i]) {
        x += normals[j * 3];
        y += normals[j * 3 + 1];
        z += normals[j * 3 + 2];
      }
      final l = x * x + y * y + z * z;
      final s = l < 1e-12 ? 0.0 : bloodCoverLift / math.sqrt(l);
      out[k * 3] = positions[i * 3] + x * s;
      out[k * 3 + 1] = positions[i * 3 + 1] + y * s;
      out[k * 3 + 2] = positions[i * 3 + 2] + z * s;
    }
  }
}
