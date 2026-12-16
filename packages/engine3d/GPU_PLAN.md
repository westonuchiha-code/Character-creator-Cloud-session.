# GPU check: moving engine3d onto the graphics card (2026-12-15)

Research only. The throwaway proof code was not kept in the repo.

## Short answer

Yes, it can be done with what ships inside our Flutter 3.50.1: **Flutter GPU**
(`package:flutter_gpu`, part of the SDK). It gives real vertex/fragment
shaders and a real depth buffer on Windows, Android and Linux. I proved it
here: a tiny test drew a near red triangle FIRST and a far green one AFTER,
and with the depth buffer red still won in the middle (no sorting at all).

Recommended route: a new GPU renderer inside engine3d with the same
`paint()` call the apps already use, the PS1 look kept as an option inside
it, and today's CPU renderer kept as the fallback. About **3 Opus jobs** to
switch everything over, plus 1 later for the "Dreamcast 2" clean look.

## 1. Where the time goes now (measured)

The engine does everything on the CPU in Dart, every frame: moves and lights
every vertex, cuts triangles at the near plane, sorts every triangle far to
near, runs an "exact sort" pass on overlapping triangles, then hands the
triangles to Flutter in many small `drawVertices` batches (no depth buffer,
so painter's order).

Measured in this container (`packages/room_kit/tool/bigspace_time_test.dart`
plus a scratch breakdown; Room Creator stage 1280x1080, PS1 look, 10-frame
average; JIT test mode, so a release build is somewhat faster, but the
proportions hold). Times are Dart time only, before the graphics card draws
anything:

| Scene (close shot) | Triangles | Frame (full) | Without exact sort | Draw calls / frame |
|---|---|---|---|---|
| Living room sample | 3,042 | 7.7 ms | 2.4 ms | ~180 |
| Big hall sample | 8,658 | 20 ms | 7.6 ms | ~920 |
| 24 m hall, 52 objects | 16,238 | 44 ms | 14 ms | ~950 |
| 40 m hall, 120 objects | 65,250 | 87 ms (~11 fps) | 33 ms | ~3,900 |

A smooth game needs under 16 ms (60 fps), so a big room full of objects is
already 5x over, before the GPU has done its part.

Where it goes:
- **Exact sort** (fixing overlaps without a depth buffer): about 60-70% of
  the Dart time.
- **Per-vertex work in Dart** (transform, lighting, fog) for every triangle
  of every object, every frame: most of the rest.
- **Draw calls**: painter's order breaks batching, so 9,500 visible
  triangles become ~3,900 separate draw calls (about 2-3 triangles each),
  each a fresh vertex list sent to the GPU. That is what makes the GPU side
  and graphics drivers struggle (and is likely behind the earlier driver
  crashes and the "Gentle" mode).

The same machine with Flutter GPU (scratch probe, 100,000 triangles in 200
objects, uploaded once, depth buffer on): **about 1.1 ms of Dart time per
frame**, and even the container's *software* graphics card finished the
whole frame in ~24 ms. A real GPU does that in well under a millisecond.

So the owner is right: this is not a "too many triangles" problem, it is a
"drawing on the CPU" problem. On the GPU, tens of thousands of triangles per
room are nothing.

## 2. Options in Flutter 3.50.1 (checked in the SDK at /opt/flutter and pub.dev)

### A. Flutter GPU (`flutter_gpu`, in the SDK) - RECOMMENDED
- What: low-level GPU API from Dart: vertex/index buffers, textures,
  shaders (GLSL, compiled by `impellerc`), render passes with **depth
  buffer**, blending, culling, offscreen render targets, and
  `GpuImageSurface` (a pooled set of frames that Flutter draws as an image:
  no new image per frame, fits our GPU-gentleness rules).
- Needs Impeller (Flutter's own renderer). Checked in the engine source of
  our exact Flutter:
  - **Windows**: Impeller is ON by default (`enable_impeller = true`, runs on
    ANGLE = OpenGL ES over Direct3D 11). Flutter GPU switched on in the
    runner: `project.set_enable_flutter_gpu(true)` in `windows/runner/main.cpp`.
  - **Android**: Impeller is ON by default on Android 10+ (API 29) except
    Vivante GPUs (Vulkan, falls back to OpenGL ES). Older phones fall back to
    Skia, where Flutter GPU is not available. Switched on in
    `AndroidManifest.xml`: meta-data
    `io.flutter.embedding.android.EnableFlutterGPU` = true (allowed in
    release builds).
  - **Linux**: Impeller on by default; `fl_dart_project_set_enable_flutter_gpu`.
  - **Tests (flutter_tester)**: works with
    `flutter test --enable-impeller --enable-flutter-gpu` - proven here, so
    review sheets can still be made in the container.
- Shaders: compiled at build time by the `flutter_gpu_shaders` package
  (0.5.3, Dec 2026, by the Flutter engineer who wrote Impeller) through a
  Dart build hook. Our CI already runs build hooks (flutter_soloud), and
  `impellerc` ships with Flutter. In my probe the hook built the shader
  bundle automatically on `flutter test`. One bundle holds Vulkan + OpenGL ES
  (+ Metal) versions.
- Maturity: marked "early preview, API may change". Our Flutter is pinned
  (3.50.1), so it won't move under us; a future Flutter upgrade may need
  small fixes. `flutter_scene` (a 3D engine on Flutter GPU, 0.24.6, Nov 2026,
  ~70k downloads/month, Windows + Android + Linux tags) shows it is used for
  real.
- Effort: medium. All Dart + small GLSL shaders, no native code, one code
  path for all three platforms.
- **Main risk**: the Character Creator's Windows runner turns Impeller OFF
  on purpose ("under Impeller its window froze or closed on the owner's PC
  while switching outfits and textures"). That freeze was with today's
  thousands-of-draw-calls path, which the GPU renderer removes, but it must
  be tested on the owner's PC before anything is built on it. If Impeller
  still misbehaves there, the fallback is option B.

### B. Native OpenGL ES through ANGLE into a Texture widget (`flutter_angle`)
- Works without Impeller (also under Skia), Windows + Android + Linux.
- 0.4.2 (Aug 2026), one community maintainer, ~10k downloads/month, used by
  three_js. Raw GL calls through FFI, native build pieces per platform,
  texture sharing between GL and Flutter that is a known source of driver
  trouble.
- Effort: higher than A, more moving parts, more native/CI risk. Keep as the
  plan B if Impeller fails on the owner's PC.

### C. Our own native plugin (D3D11 on Windows, Vulkan/GLES on Android) + Texture widget
- Most control, but two or three native renderers to write and keep
  building in CI. Largest effort; not worth it while A works.

### D. Fragment shaders (`FragmentProgram`, works today everywhere)
- Only per-pixel 2D effects: no vertex stage, no depth buffer. Useful for
  post effects (CRT, dithering), not for drawing 3D scenes. Not a route.

### E. Adopt `flutter_scene` wholesale
- PBR/glTF engine on Flutter GPU. It would replace our engine's look and API
  rather than keep it (no PS1 options, different scene model). Good as a
  reference for how to use Flutter GPU, not as our engine.

## 3. What stays and what changes in engine3d

Keep the same public API so the 12 packages/apps using engine3d keep working
(198 `Renderer()` uses, mostly sheet tests; 337 `.paint(` calls).

- **Renderer / paint()**: add a GPU renderer with the same `paint(canvas,
  size, scene, camera, options, pixelRatio:)`. It renders into a pooled
  `GpuImageSurface` and draws that image on the canvas. If Flutter GPU is not
  available (Skia fallback, old Android, a test without the flags), it
  quietly uses today's CPU renderer. Apps change nothing at first.
- **Viewport3D**: picks the GPU renderer when available; one setting
  "Renderer: GPU / Classic" (next to Graphics: Normal / Gentle).
- **PS1 look stays an option** (owner wants the nostalgia), done in shaders:
  low internal resolution (draw into a small target, nearest-neighbour
  enlarge), vertex snapping (the wobble), affine "warpy" textures (today's
  `drawVertices` is affine too), unfiltered textures, per-vertex lighting,
  fog, optional dithering/colour depth. All `RenderOptions` fields keep
  their meaning.
- **Clean look moves to "Dreamcast 2"**: full resolution, perspective-
  correct filtered textures with mipmaps, per-pixel lighting, more point
  lights, smoother fog, optional anti-aliasing. Still low-end, no PBR.
- **Surface**: colour, texture, lit, fogged, doubleSided map straight onto
  shader settings. Textures: `gpu.Texture.fromImage(ui.Image)` (cache per
  image; release late, same rules as ImageReleaser).
- **Node.layer** (-1 floors, -2 base ground): no longer needed with a depth
  buffer; kept and honoured as draw order + a small depth nudge for decals
  lying on the ground.
- **Node.depthBias / Mesh.sortOffsets / sortGroup / exactSort**: no longer
  needed for correctness. depthBias becomes a small depth offset (glasses on
  a face, a hem on a shoe still win ties); sortOffsets/sortGroup/exactSort
  become no-ops on the GPU path (kept in the API).
- **Clear plastic (Surface.clear)**: standard GPU transparency: opaque
  first with depth, then clear triangles sorted far to near with depth test
  on and depth write off, using the same three passes (multiply tint,
  cover, additive glint) as blend modes. Sorting only the clear triangles is
  cheap.
- **Skinned characters**: first version keeps today's CPU skinning and
  re-uploads only changed vertex buffers; GPU skinning later if needed.
- **Thumbnails / sheets / MP4 export** (`toImage` paths): render into an
  offscreen GPU target and read it back as an image; sheet tests run with
  `--enable-impeller --enable-flutter-gpu`.
- **Checks that read the draw order** (`keepOrder`/`lastOrder`,
  weapon_check, flush tests): they test the CPU sort; they keep using the
  CPU renderer. The GPU path gets its own pixel checks.

## 4. CI and builds

- Per app that uses the GPU renderer: one line in `windows/runner/main.cpp`,
  one meta-data line in `AndroidManifest.xml`, one line in the Linux runner.
- Shaders built by the build hook on each CI runner (impellerc comes with
  Flutter) or a prebuilt small `.shaderbundle` committed (a few hundred KB at
  most; flutter_scene does this). No new native code.
- Windows CI runners have no GPU; Impeller on ANGLE falls back to a software
  device, so builds and Puppet Stage's MP4 job should still run, but that
  must be checked in the first job.

## 5. Recommended route

1. **Job 1 (Opus, first step)**: GPU renderer core in engine3d behind the
   switch (opaque + textured meshes, depth buffer, lighting, fog, the PS1
   options), turned on in **3D Lab only** (lab3d: runners + manifest),
   showing fps and triangles, with a "GPU / Classic" toggle and a big test
   scene (a room full of objects). CI builds the APK and Windows zip.
   **The owner then runs 3D Lab on the PC and the Retroid.** This answers the
   one real unknown (Impeller on the owner's PC) before more is spent.
2. **Job 2 (Opus)**: the rest of the engine features on the GPU path:
   clear plastic, depthBias, skinned characters, texture cache/release,
   offscreen pictures (thumbnails, sheets), Viewport3D default.
3. **Job 3 (Opus)**: switch the apps over (Room Creator, Character Creator
   incl. its Impeller decision, Puppet Stage MP4, item/car/ride previews),
   sheet tests with the flags, CI checks, then drop the PS1-era triangle
   budgets from the counters.
4. **Later, own yes (Opus)**: the "Dreamcast 2" clean look (per-pixel
   lighting, mipmaps, AA, more lights).

## Progress

- **Job 1: done** (commit 9d780ad): `GpuRenderer` (`package:engine3d/gpu.dart`),
  shaders (`shaders/`, `tool/build_shaders.sh`), 3D Lab on it.
- **Job 2: done** (2026-12-16), owner's go-ahead without waiting for the
  device test. On the GPU path now:
  - clear plastic: solid first with depth, then the see-through triangles
    sorted far to near (depth test on, no depth write) in the Classic
    passes (multiply filter, cover with rims, additive glint); over a
    see-through background (thumbnails) the filter's own colour shows as
    with Classic. The sky is drawn into the picture (needed for the
    filter to tint it).
  - depthBias (and layer) as a depth nudge toward the camera.
  - skinned characters: CPU skinning as before; corners go to the card
    only when they moved (with the frame's passing data while moving, in
    a buffer of their own once still). Mesh.sortOffsets count for the
    clear triangles' order only.
  - textures: the card's copy per picture (no copy when it is already on
    the card), at most 256 kept, let go late through ImageReleaser
    (clearCache lets them all go); full-size texels only (no mip levels,
    as Classic: the PS1 look's small pictures stay sharp).
  - offscreen pictures: `Renderer.renderImage(scene, camera, options,
    width:, height:)` (Classic: paint + toImage; GPU: a target of its own,
    textures waited for, one at a time). A picture recorded from
    `paint()` is only good until the renderer paints a few more: thumbnails,
    sheets and video frames should use renderImage (job 3).
  - Viewport3D: its own renderer is a GpuRenderer (Classic where Flutter
    GPU is off, which is every app but 3D Lab until job 3); pass
    `renderer: Renderer()` to keep Classic. keepOrder on: Classic.
  - Checks: `packages/engine3d/test/gpu_renderer_test.dart`,
    `packages/character_kit/test/gpu_compare_test.dart` (jacket, lenses,
    clear shield, hems, a move, a thumbnail; `--dart-define=OUT=` writes
    the Classic/GPU sheet).
- **Job 3: done** (2026-12-16), owner's call ("let's just finish the GPU
  renderer"), without waiting for a device test:
  - Impeller + Flutter GPU on in every app on engine3d: Character
    Creator (its Windows runner no longer turns Impeller off), Puppet
    Stage, Vista (Windows runner, Android manifest, Linux runner each),
    Clip Studio (Windows only), 3D Lab (job 1). test_track was already on it.
  - The Character Creator calls `GpuRenderer.prepare()` at start (the
    breadcrumbs note which renderer). Graphics: Gentle draws with the
    Classic renderer (`GpuRenderer.enabled = false`), so the crash
    catcher's switch to Gentle after a driver crash also leaves the card
    renderer; `CREATOR_GPU=0` does the same from the environment.
  - Pictures kept now come from `renderImage`: the creator's option
    pictures (characters, moods, poses, weapons, items, rides, vehicles,
    cars), portraits, posters, inventory icons, every stage's snapshot
    (backdrop under, scene over; the character holds its pose until it is
    drawn), the Room Creator's object/door/window tiles (now pictures
    drawn once per size and kept, no longer painted live by one shared
    renderer), Puppet Stage's MP4 frames and dark-shot check, Vista's
    flyover frames, Clip Studio's frames.
  - Point lights: up to 32 (`GpuRenderer.maxLights`); a scene with more
    draws the 32 that light the camera's surroundings most.
  - The fragment shader has one way out of `main()` (impellerc warned
    that early returns next to texture sampling can fail to compile on
    Windows).
  - CI: ci.yml runs the packages' `test/gpu_*_test.dart` again with
    `--enable-impeller --enable-flutter-gpu --dart-define=REQUIRE_GPU=true`
    (they fail there if Flutter GPU does not start). chaos.yml's Windows
    runs (visible, chaos, outfits) and the MP4 jobs run the real apps,
    whose runners now switch it on. Draw-order checks stay on Classic.
  - The room stage sees as far as the room's fog: the big hall stood past
    the PS1 look's 40 m draw distance and showed nothing (Classic too).
  - Review sheet: `apps/character_creator/tool/gpu_apps_sheet_test.dart`
    (review/gpu/job3_apps.png): character, car, living room, item,
    weapon, big hall, all on the card and close to Classic. Seen: a few
    light dots along the cut-away walls' top edges in the PS1 look on the
    card.
  - The creator's budget readout shrinks to stay clear of the view
    buttons (40,000 is wider than 3,000 on the Retroid). The picker test
    of greyed-out parts is skipped while nothing in the catalogue goes
    over the new budgets.
- **Triangle budgets** (job 3): the PS1-era budgets are replaced by
  "Dreamcast 2" ones, on the lower end of that era. No model was changed.

  | What | PS1 era | Dreamcast 2 |
  |---|---|---|
  | Character (creator counter, with what it carries: + a weapon each) | 1,000 | 6,000 |
  | Weapon or shield | 200 | 1,500 |
  | Item | 150 | 1,000 |
  | Room or yard with its objects | 3,000 | 40,000 |
  | Ride (skateboard) | 200 | 1,000 |
  | Vehicle | 600 | 4,000 |
  | Car Creator car | 1,000 | 6,000 |
  | Character model, fewest (FacetBudget.min) | 500 | 500 |
  | Character in one layer of clothes (FacetBudget.max) | 900 | 4,500 |
  | Character, whole outfit (FacetBudget.full, validate()) | 1,200 | 6,000 |
  | Open jacket shell / clear layer | 120 / 270 | 600 / 1,350 |
  | Chest / back print | 52 / 115 | 260 / 575 |
  | Slots: hair, top, bottom, shoes, socks | 240, 290, 260, 150, 96 | 1,200, 1,450, 1,300, 750, 480 |
  | Slots: head, face, neck, wrists, back | 150, 60, 80, 40, 120 | 750, 300, 400, 200, 600 |
  | Slots: held, ears, hands, waist | 200, 48, 48, 68 | 1,000, 240, 240, 340 |
  | Parts with their own count (FacetPart.triangles) | as set | 5 times it |

  Not changed: EraStyle's triangleBudget (the PS1 / N64 / PS2-GC looks of
  the older character plans: a look chosen on purpose) and the vape wand's
  800 (its builder uses it to choose how many sides to build: raising it
  would change the model).
- **Left:** the owner's run on the PC and the Retroid; solid parts are
  not sorted on the card, so the CPU draw-order checks (weapon_check,
  flush, sort/hair checks) still test the Classic renderer only.
- **Job 4: done** (2026-12-16, owner's yes): the clean look
  (`RenderOptions.clean`) on the card is "Dreamcast 2". The PS1 look and
  the steps between (360-1080) are unchanged; Classic draws clean as before.
  - New `RenderOptions` switches, all on in `clean` and off elsewhere:
    `pixelLighting` (sun, ambient and point lights worked out per pixel
    in the fragment shader, same sums as per corner; fog per pixel,
    eased in and out; clear plastic's rims and glint per pixel too),
    `mipmaps` (each texture gets a second copy on the card with mip
    levels, made here by halving, sampled trilinear; the plain copy is
    used until it is ready; renderImage waits for it), `antiAlias` (4x
    multisampling resolved into the picture, screen and renderImage).
  - Point lights: up to 64 with per-pixel lighting
    (`GpuRenderer.maxPixelLights`), 32 per corner as before.
  - Already true of clean: full resolution, steady corners, perspective-
    correct filtered textures. No PBR.
  - Cards without multisampling or hand-made mip levels go without them
    (`GpuRenderer.antiAliasAvailable` / `mipmapsAvailable`).
  - Checks: gpu_renderer_test (lamp pool per pixel, 40 lights, mip mix
    far away, smooth edges); gpu_compare_test (the clean thumbnail's
    smoothed edges allowed a little more difference from Classic).
  - Sheet: `apps/character_creator/tool/gpu_clean_sheet_test.dart`
    (review/gpu/job4_clean.png): PS1 vs clean on character, car, living
    room, big hall, item, weapon, spider, clear jacket, a character
    mid-move, plus close-ups (lamp light, far floor, edges).
  - Big hall, 1280x1080, this container's software card (whole frame,
    waited for): PS1 4.2 ms, clean before 5.5 ms, clean "Dreamcast 2"
    8.1 ms (Dart time 1.7 / 4.1 / 5.8 ms).
  - Crisp pixel art (owner: "Yes. The clean look is nice so don't get rid
    of it"): `Surface.crisp` draws a surface's texture unblended and
    without mip levels in every look; the painted face is crisp
    (character_kit). Prints share the clothes' texture page, so they are
    left smooth for now (owner to decide). Sheet: CRISP=true of the sheet
    tool (review/gpu/job4_crisp.png).

If job 1 shows Impeller still freezing on the owner's PC: stop there and
look at option B (flutter_angle) instead, which works without Impeller.

## Proof (scratchpad only)

- `scratchpad/gpu/probe/test/depth_test.dart`: depth buffer works (near red
  drawn first beats far green drawn after; `centre=ff0000ff`).
  Defaults reported: colour b8g8r8a8, depth d32FloatS8UInt.
- `scratchpad/gpu/probe/test/load_test.dart`: 100k triangles, 200 draws:
  ~1.1 ms Dart per frame, ~24 ms total on a software GPU.
- `scratchpad/gpu/phase_time_test.dart`: the CPU renderer breakdown above.
