/// The telephone at home: its handset off the cradle and in your hand, the
/// cord from one to the other, and where you stand for it. All from the
/// exports' own numbers.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import 'person_view.dart';

class PhoneView {
  PhoneView._(this._phone, this._handset, this._you, double scale)
    : _grip = _you.root.find('grip_R')!,
      _cord = _handset.find('cord')! {
    _handset.scale = Vector3.all(scale);
  }

  static Future<PhoneView> load(
    Uint8List handset,
    Node phone,
    PersonView you,
  ) async => PhoneView._(
    phone,
    Node(
      name: 'held',
      children: [await loadGltf(handset, name: 'handset')],
    ),
    you,
    (GlbFile.parse(handset).extras['gearScale']! as num).toDouble(),
  );

  /// The phone in the room, and what is held of it.
  final Node _phone, _handset, _grip, _cord;
  final PersonView _you;

  late final Json _picks = _held('phonePickUp'), _hangs = _held('phoneHangUp');
  Json _held(String clip) =>
      ((_you.clip(clip)['everyday']! as Json)['held']! as List).first! as Json;

  /// Where you stand for it and how long your moves take.
  ({
    double pickUp,
    double take,
    double hangUp,
    double back,
    ({double x, double z, double facing})? at,
  })
  get moves {
    double number(Json j, String k) => (j[k]! as num).toDouble();
    final from = (_picks['from']! as List).cast<num>();
    // (Its matrix: the quaternion's own `rotated` turns the other way.)
    final way = _phone.local.rotated3(Vector3(0, 0, 1));
    final facing =
        math.atan2(way.x, way.z) - number(_picks, 'turn') * math.pi / 180;
    final s = math.sin(facing), c = math.cos(facing);
    return (
      pickUp: number(_you.clip('phonePickUp'), 'duration'),
      take: number(_picks, 'take'),
      hangUp: number(_you.clip('phoneHangUp'), 'duration'),
      back: number(_hangs, 'release'),
      at: (
        x: _phone.position.x - from[0] * c - from[2] * s,
        z: _phone.position.z + from[0] * s - from[2] * c,
        facing: facing,
      ),
    );
  }

  /// In your hand ([up]) or on its cradle.
  void show({required bool up}) {
    final held = _grip.children.contains(_handset);
    if (up != held) {
      up ? _grip.children.add(_handset) : _grip.children.remove(_handset);
      for (final part in const ['phone_handset', 'phone_cord']) {
        _phone.find(part)!.visible = !up;
      }
    }
    if (!up) return;
    // The cord, from the handset to where it leaves the phone.
    final to = _phone.local.transformed3(_phone.find('phone_cord')!.position);
    Matrix4? there;
    _you.root.visit(Matrix4.identity(), (n, world) {
      if (n.children.contains(_cord)) there = world.clone();
    });
    final way = Matrix4.inverted(there!).transformed3(to) - _cord.position;
    // (Round what is square to both: `fromTwoVectors` turns the other way.)
    final y = Vector3(0, 1, 0);
    _cord
      ..rotation = Quaternion.axisAngle(
        y.cross(way).normalized(),
        y.angleTo(way),
      )
      ..scale = Vector3(1, way.length, 1);
  }
}
