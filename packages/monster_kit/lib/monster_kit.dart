/// Monsters for the Monster Creator, each kind on its own skeleton (the
/// spider first): a registry of slots, sliders, colours and colourways
/// per kind ([MonsterKit]), [buildMonsterModel] to turn a
/// [MonsterDesign] into plain data off the UI thread, [instantiateMonster]
/// to put it in a scene with its moves, and [exportMonsterGlb].
library;

export 'src/design.dart';
export 'src/glb_export.dart';
export 'src/model.dart';
export 'src/registry.dart';
export 'src/spider/moves.dart' show SpiderMove, spiderMoves, spiderMove;
export 'src/spider/parts.dart';
export 'src/spider/rig.dart';
export 'src/spider/spec.dart';
