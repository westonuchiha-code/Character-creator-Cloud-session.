/// What other apps (the clip maker in apps/clip_studio) use from Puppet
/// Stage to stage and film its people headless: movies and actors, every
/// move and dance, sets, Creator people, imported models, the camera of a
/// shot, film looks and WAV reading.
library;

export 'src/cast.dart' show Character, Kind, defaultLooks;
export 'src/creator.dart'
    show
        CreatorFactory,
        CreatorKind,
        FacetFigure,
        blinkEvery,
        creatorActor,
        creatorFigure,
        facesOf,
        readCreatorPreset,
        talkCycle,
        talkRate;
export 'src/export.dart' show applyShot, cameraAt, decodeWav;
export 'src/figure.dart' show Figure, ModelFigure, loadModelFigure, ownPrefix;
export 'src/look.dart' show FilmLook, applyLook;
export 'src/movie.dart'
    show
        Action,
        ActionType,
        Actor,
        ActorState,
        ModelRef,
        Movie,
        Place,
        Shot,
        Step,
        plan,
        stateAt;
export 'src/moves.dart' show Move, moveById;
export 'src/moves_dance.dart' show danceBeats, danceOrder;
export 'src/moves_skit.dart' show DoorBeat, doorBeats, moveTravel;
export 'src/mv/director.dart' show aim;
export 'src/mv/song_map.dart' show BarInfo, SongMap;
export 'src/places.dart' show BuiltPlace, buildPlace;
export 'src/props.dart' show Prop;
export 'src/sets.dart' show StageSet;
export 'src/staging.dart' show builtFigure;
