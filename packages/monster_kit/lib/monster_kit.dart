/// Monsters for the Monster Creator, each kind on its own skeleton (the
/// spider, the bat, the rat, the slime, the scorpion / crab, the walking
/// mushroom, the fairy): a registry of slots, sliders, colours and colourways
/// per kind ([MonsterKit]), [buildMonsterModel] to turn a
/// [MonsterDesign] into plain data off the UI thread, [instantiateMonster]
/// to put it in a scene with its moves, and [exportMonsterGlb].
library;

export 'src/bat/moves.dart'
    show BatMove, batMoves, batMove, batBeat, batHangHeight;
export 'src/bat/parts.dart';
export 'src/bat/rig.dart';
export 'src/bat/spec.dart';
export 'src/cat/parts.dart';
export 'src/design.dart';
export 'src/dog/fit.dart';
export 'src/dog/moves.dart'
    show
        DogGait,
        DogMove,
        catGait,
        catMove,
        catMoves,
        dogCreep,
        dogGait,
        dogMove,
        dogMoves,
        dogRoot,
        dogRun,
        dogTrot,
        dogWalk;
export 'src/dog/parts.dart';
export 'src/dog/rig.dart';
export 'src/dog/spec.dart';
export 'src/elements.dart' hide burnClips, elementFlames, paintElementSkin;
export 'src/fairy/build.dart' show buildFairyModel;
export 'src/fairy/figure.dart' show FairyFigure, FigureMesh;
export 'src/fairy/moves.dart' show FairyMove, fairyBeat, fairyMove, fairyMoves;
export 'src/fairy/paint.dart' show FairyTex, fairyPageTexels;
export 'src/fairy/parts.dart';
export 'src/fairy/rig.dart' show FairyPose, FairyRig, FairySpec, FairyWings;
export 'src/glb_export.dart';
export 'src/junk_ape/build.dart' show buildJunkApeModel, junkApeSlotStarts;
export 'src/junk_ape/moves.dart' show ApeMove, junkApeMove, junkApeMoves;
export 'src/junk_ape/parts.dart';
export 'src/junk_ape/rig.dart';
export 'src/junk/assemble.dart' show JunkFrame, JunkMove;
export 'src/junk_bird/build.dart' show buildJunkBirdModel, junkBirdSlotStarts;
export 'src/junk_bird/moves.dart' show junkBirdMove, junkBirdMoves;
export 'src/junk_bird/parts.dart';
export 'src/junk_bird/rig.dart';
export 'src/junk_snake/build.dart'
    show buildJunkSnakeModel, junkSnakeSlotStarts;
export 'src/junk_snake/moves.dart'
    show SnakeMove, junkSnakeMove, junkSnakeMoves;
export 'src/junk_snake/parts.dart';
export 'src/junk_snake/rig.dart' hide quatFromAxes, quatSlerp, quatTurn;
export 'src/junk_cat/build.dart' show buildJunkCatModel, junkCatSlotStarts;
export 'src/junk_cat/moves.dart' show JunkCatMove, junkCatMove, junkCatMoves;
export 'src/junk_cat/parts.dart';
export 'src/junk_dog/build.dart' show buildJunkDogModel, junkDogSlotStarts;
export 'src/junk_dog/moves.dart' show junkDogMove, junkDogMoves;
export 'src/junk_dog/parts.dart';
export 'src/junk_dog/rig.dart' hide DogPose;
export 'src/model.dart';
export 'src/mushroom/build.dart' show buildMushroomModel;
export 'src/mushroom/moves.dart'
    show
        MushGait,
        MushMove,
        mushRunGait,
        mushWalkGait,
        mushroomMove,
        mushroomMoves,
        mushroomRoot;
export 'src/mushroom/paint.dart' show MushTex, mushroomPageTexels;
export 'src/mushroom/parts.dart';
export 'src/mushroom/rig.dart';
export 'src/mushroom/spec.dart';
export 'src/rat/moves.dart'
    show RatFooting, RatMove, ratMoves, ratMove, ratOwnMoves, ratRoot;
export 'src/rat/parts.dart';
export 'src/rat/rig.dart';
export 'src/rat/spec.dart';
export 'src/rare.dart';
export 'src/rare_export.dart';
export 'src/rare_fit.dart';
export 'src/registry.dart';
export 'src/shadow.dart';
export 'src/scorpion_crab/build.dart' show buildScorpionCrabModel;
export 'src/scorpion_crab/moves.dart'
    show ScMove, scorpionCrabMoves, scorpionCrabMove, scorpionCrabRoot;
export 'src/scorpion_crab/paint.dart' show ScTex, scorpionCrabPageTexels;
export 'src/scorpion_crab/parts.dart';
export 'src/scorpion_crab/rig.dart';
export 'src/scorpion_crab/spec.dart';
export 'src/slime/moves.dart' show SlimeMove, slimeMoves, slimeMove, slimeRoot;
export 'src/slime/parts.dart';
export 'src/slime/rig.dart';
export 'src/slime/spec.dart';
export 'src/spider/moves.dart'
    show SpiderMove, spiderMoves, spiderMove, spiderRoot;
export 'src/spider/parts.dart';
export 'src/spider/rig.dart';
export 'src/spider/spec.dart';
