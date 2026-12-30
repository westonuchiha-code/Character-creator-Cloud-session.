/// Real-size PS1-style cars for engine3d, kei cars first. Each body
/// publishes named mount points, so every part fits every body; designs
/// are plain data (Asset Locker kind 'car'), checked and completed by
/// [CarKit], and built off the UI thread by [buildCarModel].
library;

export 'src/acts/acts_export.dart' show actBodyNode, actMoveNode, withCarActs;
export 'src/bodies/bodies.dart';
export 'src/body_mounts.dart';
export 'src/build.dart';
export 'src/damage/damage.dart'
    show
        DamageKind,
        DamagePart,
        DamageStage,
        damageAll,
        damageGroups,
        damageOf,
        damagePart,
        damagePartOf,
        damagePartsFor,
        damagePartsOf,
        hasExhaustPart,
        isBedGear,
        isRoofGear;
export 'src/design.dart';
export 'src/driver_moves.dart';
export 'src/glb_export.dart';
export 'src/fit_markers.dart';
export 'src/fire_seats.dart' show carFireDepths, carFireWindows;
export 'src/glb_switches.dart';
export 'src/geometry.dart' show carShade, dashDials, flushGap, shutGap;
export 'src/greybox.dart' show greyBox;
export 'src/lamp_halo.dart' show carHaloClear, carHaloMaterial;
export 'src/lights.dart';
export 'src/model.dart';
export 'src/mounts.dart';
export 'src/paint/finish.dart'
    show Coat, PaintFinish, TrimStyle, TwoTone, bakeFinish, isPaintTexel;
export 'src/paint/cabin_page.dart' show BackAtlas, EngineAtlas, cabinTexels;
export 'src/paint/lettering.dart';
export 'src/paint/livery.dart';
export 'src/paint/paint_job_looks.dart';
export 'src/paint/patterns.dart';
export 'src/paint/rim_split.dart';
export 'src/paint/wrap.dart';
export 'src/paint/blood.dart';
export 'src/paint/page.dart' show pageTexels;
export 'src/paint/service_crests.dart';
export 'src/paint/stickers.dart';
export 'src/parts/aero.dart';
export 'src/parts/aero_build.dart' show buildAero, smokeVisor;
export 'src/parts/aero_paint.dart' show paintAero;
export 'src/parts/armour.dart';
export 'src/parts/back_fit.dart';
export 'src/parts/back_fit_build.dart' show BackBuild, buildBack;
export 'src/parts/back_fit_paint.dart' show paintBack;
export 'src/parts/bed_gear.dart';
export 'src/parts/bed_gear_build.dart'
    show bedGearTexture, buildBedTop, clearLoadedLids;
export 'src/parts/shell_cuts.dart';
export 'src/parts/shell_cuts_build.dart'
    show
        clipPieceBy,
        cutShell,
        isShellCutPiece,
        isShellTopGear,
        openGlass,
        openPillar,
        paneNormal,
        twinGap,
        twinRearDoors,
        shellShownWith,
        shellTopTexture;
export 'src/bodies/shell_lines.dart';
export 'src/parts/engine.dart';
export 'src/parts/engine_build.dart' show buildEngine, exhaustInlet, tailPipeAt;
export 'src/parts/engine_picture.dart';
export 'src/parts/engine_paint.dart' show paintEngine;
export 'src/parts/interior.dart';
export 'src/parts/interior_build.dart' show buildInterior, steeringRim;
export 'src/parts/interior_wear.dart'
    show InteriorWear, InteriorWearSource, wearsWithInterior;
export 'src/parts/interior_wear_paint.dart' show interiorWearPage;
export 'src/parts/interior_paint.dart'
    show CabinColors, coverAt, paintCabin, upholsteryGameData;
export 'src/parts/japan_looks.dart';
export 'src/parts/kit.dart';
export 'src/parts/theatre.dart';
export 'src/parts/extras.dart';
export 'src/parts/extras_build.dart'
    show ShellProbe, buildExtras, cornerLampTile;
export 'src/parts/pipes_build.dart'
    show buildPipes, pipeMarkers, pipeBehind, pipeOver;
export 'src/parts/work_load.dart';
export 'src/parts/work_load_build.dart'
    show buildCabGuard, buildPaperLoad, loadTexture;
export 'src/parts/theatre_build.dart' show buildTheatre;
export 'src/parts/theatre_paint.dart'
    show ivyTexture, muralH, muralW, paintSign, signTile;
export 'src/parts/kit_build.dart'
    show
        KitSkin,
        buildKit,
        centrePairs,
        lensTint,
        longTailFin,
        longTailReach,
        smokedLens,
        yellowFilm;
export 'src/parts/kit_paint.dart' show paintKit;
export 'src/parts/lights_build.dart'
    show
        GlowPieces,
        buildGlow,
        fitDashGlow,
        fitFullGlow,
        fitSideGlow,
        fitUnderglow,
        glowGroundY,
        glowReach,
        glowTubeR,
        lightsGameData;
export 'src/parts/lights_paint.dart'
    show
        dialGlow,
        fogYellow,
        headLight,
        indicatorAmber,
        litCabinPage,
        litPage,
        paintGlowTiles,
        reverseWhite,
        tailRed;
export 'src/parts/wheels.dart'
    show
        Brakes,
        RimFinish,
        RimStyle,
        TyreKind,
        TyreState,
        WheelProblem,
        WheelSlots,
        WheelSpec,
        archGap,
        flatTyreMesh,
        flatTyreName,
        liftKitFrom,
        lockGap,
        lockRub,
        pokeAllowance,
        rideHeights,
        rimInches,
        steerLock,
        suspensionColour,
        tyreDrops,
        tyreHeights,
        tyrePieceOf,
        tyreWidths,
        wheelCambers,
        wheelIdOf,
        wheelMesh,
        wheelOffsets,
        wheelPieceName,
        wheelProblems,
        wheelStatePieces;
export 'src/parts/wipers.dart';
export 'src/parts/service.dart';
export 'src/parts/service_looks.dart';
export 'src/parts/service_build.dart'
    show
        buildMeter,
        buildService,
        litService,
        litServiceCabin,
        paintService,
        paintServiceCabin;
export 'src/parts/shop_box.dart'
    show
        ShopAtlas,
        ShopBoxPlan,
        hasShopBox,
        shopBoxGameData,
        shopBoxPart,
        shopBoxOverRoof,
        shopBoxRoofGap,
        shopBoxWall,
        shopDoorOpen,
        shopHatchId,
        shopHatchOpen;
export 'src/parts/tyres.dart';
export 'src/parts/derby.dart';
export 'src/parts/weapons.dart';
export 'src/parts/weapons_build.dart'
    show
        WeaponBuild,
        axleNodeOf,
        buildWeapons,
        derbyInto,
        weaponInto,
        weaponLimits;
export 'src/pose.dart';
export 'src/window_fit.dart';
export 'src/windows.dart';
export 'src/racing_seats.dart' show carRacingSeats;
export 'src/registry.dart';
export 'src/room_car.dart';
export 'src/seated_export.dart';
export 'src/seating.dart';
