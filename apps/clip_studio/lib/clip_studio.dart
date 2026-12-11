/// Clip Studio: vertical dance clips (TikTok-sized MP4s) from Puppet
/// Stage's people and dances, made from short JSON recipes.
library;

export 'src/audio.dart' show findBeat, readSong, writeWav;
export 'src/locker.dart' show Locker, glbHeight, glbJson, glbName;
export 'src/plan.dart'
    show ClipPlanner, Dancer, cameraFx, grooves, hipHopSteps, lineUp, rateFor;
export 'src/recipe.dart'
    show CameraStyle, Caption, CastEntry, Recipe, recipeFiles;
export 'src/render.dart' show ClipJob;
export 'src/scene.dart' show SceneJob, SceneProp, SceneRecipe, SceneShot;
