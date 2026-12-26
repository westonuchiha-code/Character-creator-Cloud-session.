// Cars shared between the tests of one file: a design's model is built
// once and its .glb written once, and every test that only reads them
// gets the same one back.
//
// Only for reading. A test that changes a model, its meshes or its
// pages, or that proves two builds of one design come out the same,
// builds its own with `buildCarModel` as before. To keep that honest:
//  * a shared model is checked against the print taken when it was
//    built every time it is handed out again; a changed one throws;
//  * a shared file's bytes cannot be written to.
// What comes back is the very thing `buildCarModel(d)` and
// `exportCarGlb(buildCarModel(d), ...)` give: nothing about the car is
// cut down for it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;

/// How many models are kept, each with its files (the oldest used goes
/// first).
const _kept = 48;

class _Model {
  _Model(this.model) : print = _printOf(model);
  final CarModel model;
  final int print;
}

final _models = <String, _Model>{};

/// How many times a shared model or file was handed out again, and how
/// many were made (for a test's own report).
int carCacheHits = 0, carCacheBuilds = 0;

/// [d]'s model as `buildCarModel(d)` builds it, built once. Read only.
CarModel sharedCarModel(CarDesign d) {
  final key = _key(d);
  final had = _models.remove(key);
  if (had != null) {
    if (_printOf(had.model) != had.print) {
      throw StateError(
        'A test changed the shared model of "${d.name}" '
        '(${d.parts['body']}): a test that changes a car builds its own '
        'with buildCarModel.',
      );
    }
    _models[key] = had;
    carCacheHits++;
    return had.model;
  }
  final made = _Model(buildCarModel(d));
  _models[key] = made;
  if (_models.length > _kept) _models.remove(_models.keys.first);
  carCacheBuilds++;
  return made.model;
}

/// [d]'s file as `exportCarGlb(buildCarModel(d), look: look, damage:
/// damage)` writes it, written once. Its bytes cannot be changed.
Uint8List sharedCarGlb(
  CarDesign d, {
  FacetLook look = FacetLook.ps1,
  bool damage = true,
}) => sharedCarGlbOf(sharedCarModel(d), look: look, damage: damage);

class _File {
  _File(this.print, this.bytes);
  final int print;
  final Uint8List bytes;
}

final _filesOf = Expando<Map<String, _File>>();

/// [m]'s file as `exportCarGlb(m, look: look, damage: damage)` writes
/// it, written once for this very model (however it was built) and
/// again if the model has changed since. Its bytes cannot be changed.
Uint8List sharedCarGlbOf(
  CarModel m, {
  FacetLook look = FacetLook.ps1,
  bool damage = true,
}) {
  final files = _filesOf[m] ??= {};
  final key = '${look.name}|$damage';
  final print = _printOf(m);
  final had = files[key];
  if (had != null && had.print == print) {
    carCacheHits++;
    return had.bytes;
  }
  final made = exportCarGlb(m, look: look, damage: damage).asUnmodifiableView();
  files[key] = _File(print, made);
  carCacheBuilds++;
  return made;
}

/// The whole design, its maps in a fixed order.
String _key(CarDesign d) => _canon(d.toJson());

String _canon(Object? o) {
  if (o is Map) {
    final keys = [for (final k in o.keys) '$k']..sort();
    return '{${[for (final k in keys) '${jsonEncode(k)}:${_canon(o[k])}'].join(',')}}';
  }
  if (o is List) return '[${o.map(_canon).join(',')}]';
  return jsonEncode(o);
}

/// A print of everything a test could change in [m]: every piece's
/// place and mesh, every page.
int _printOf(CarModel m) {
  var h = 0x2545F491;
  void word(int w) => h = ((h ^ w) * 0x100000001B3) & 0x3FFFFFFFFFFFFFFF;
  void data(TypedData? t) {
    if (t == null) {
      word(0x5bd1e995);
      return;
    }
    final bytes = t.lengthInBytes;
    word(bytes);
    final w = t.buffer.asUint32List(t.offsetInBytes, bytes ~/ 4);
    for (var i = 0; i < w.length; i++) {
      h = ((h ^ w[i]) * 0x100000001B3) & 0x3FFFFFFFFFFFFFFF;
    }
  }

  void pieces(List<CarPiece> list) {
    word(list.length);
    for (final p in list) {
      for (final c in p.name.codeUnits) {
        word(c);
      }
      data(p.position.storage);
      word(p.stage);
      final mesh = p.mesh;
      data(mesh.positions);
      data(mesh.normals);
      data(mesh.uvs);
      data(mesh.indices);
      data(mesh.colors);
      data(mesh.sortOffsets);
    }
  }

  pieces(m.pieces);
  if (!identical(m.pieces, m.undamaged)) pieces(m.undamaged);
  data(m.page);
  data(m.cabinPage);
  data(m.litPage);
  data(m.litCabinPage);
  data(m.wearPage);
  data(m.bayPicture);
  for (final e in m.damagePages.entries) {
    word(e.key);
    data(e.value);
  }
  word(m.movers.length);
  word(m.seats.length);
  return h;
}
