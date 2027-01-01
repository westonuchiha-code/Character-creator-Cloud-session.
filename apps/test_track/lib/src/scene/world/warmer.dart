/// Hands meshes to the graphics card a few a frame. engine3d sends a
/// mesh (and its picture) to the card the first time it is drawn, all
/// at once, and has no way to send one without drawing it; a tile of
/// half a million vertices shown in one go would stop the picture for
/// that frame. So a mesh is first drawn here: tiny and behind the
/// camera, where it costs nothing to draw but is sent all the same, so
/// many vertices a frame ([budget]). The frame after, it is on the card
/// and its owner is told ([Warmer.add]'s `ready`).
library;

import 'dart:collection';

import 'package:engine3d/engine3d.dart';

class _Warm {
  _Warm(this.mesh, this.surface, this.ready);
  final Mesh mesh;
  final Surface surface;
  final void Function() ready;
}

class Warmer {
  /// [gpu]: meshes are sent to a graphics card at all (false: the
  /// software renderer, which has nothing to send; they are ready at
  /// once, still [budget] vertices a frame).
  Warmer({required this.gpu, this.budget = 60000});

  final bool gpu;

  /// The most vertices handed over in one frame (one mesh bigger than
  /// this goes alone).
  int budget;

  /// In the scene: what is being sent this frame.
  final Node root = Node(name: 'warm')..scale = Vector3.all(1e-3);
  final _queue = Queue<_Warm>();
  final _sent = <_Warm>[];
  int _waiting = 0;

  /// Vertices waiting to be sent, and sent in the last [frame].
  int get waiting => _waiting;
  int lastSent = 0;

  /// The most vertices sent in one frame, ever.
  int mostSent = 0;

  bool get idle => _queue.isEmpty && _sent.isEmpty;

  /// Queues [mesh], drawn with [surface]; [ready] is called once it is
  /// on the card.
  void add(Mesh mesh, Surface surface, void Function() ready) {
    _queue.add(_Warm(mesh, surface, ready));
    _waiting += mesh.vertexCount;
  }

  /// Once a frame, before it is drawn: what went last frame is ready,
  /// and the next lot is put where [camera] cannot see it.
  void frame(Camera camera) {
    for (final w in _sent) {
      w.ready();
    }
    _sent.clear();
    root.children.clear();
    var sent = 0;
    while (_queue.isNotEmpty) {
      final next = _queue.first;
      final n = next.mesh.vertexCount;
      if (sent > 0 && sent + n > budget) break;
      _queue.removeFirst();
      _waiting -= n;
      sent += n;
      if (gpu) {
        root.add(Node(mesh: next.mesh, material: _plain(next.surface)));
        _sent.add(next);
      } else {
        next.ready();
      }
    }
    lastSent = sent;
    if (sent > mostSent) mostSent = sent;
    if (gpu && sent > 0) {
      root.position = camera.position - camera.forward * 50.0;
    }
  }

  final _plainOf = Expando<Surface>();

  /// The surface to send a mesh with: its own, or for a see-through one
  /// a plain one with the same picture. (engine3d sorts every triangle
  /// of a see-through mesh each frame and draws them in runs; a pile of
  /// see-through meshes at one tiny place would cost thousands of
  /// draws, only to be sent.)
  Surface _plain(Surface s) =>
      s.clear == null
            ? s
            : (_plainOf[s] ??= Surface(texture: s.texture, crisp: s.crisp))
        ..texture = s.texture;

  /// Everything waiting is ready now (the first load, before anything
  /// is shown: nobody sees the pause).
  void flush() {
    for (final w in [..._sent, ..._queue]) {
      w.ready();
    }
    _sent.clear();
    _queue.clear();
    root.children.clear();
    _waiting = 0;
  }
}
