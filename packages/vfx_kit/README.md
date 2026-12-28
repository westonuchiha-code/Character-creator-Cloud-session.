# vfx_kit

Game visual effects made entirely in code (no bought or downloaded art),
for the Character Creator. Pure Dart. Not to be confused with `fx_kit`
(audio effects).

- `VfxEffect` / `Emitter` (`lib/src/effect.dart`): the documented effect
  description: emitter shape (point, circle, ring, box), burst + rate,
  lifetime, speed, direction/spread or outward, gravity, drag, size over
  life, colour over life, spin, twinkle, sprite (dot, star, streak, puff,
  ring, billow, torus), stretch, curl, trail, moving source, blend
  (additive/alpha), tint, aim. JSON round-trips.
- `renderFrame` / `renderFrames` (`render.dart`): CPU simulation in closed
  form (any frame on its own, seamless loops) and a rasteriser with a
  PS1-era look: half-resolution hard pixels, 15-bit colour, optional
  Bayer-dithered transparency.
- `renderSheet`, `sidecar`, `exportEffect` (`export.dart`): flipbook PNG
  (one row; `exportSheet`: more rows past 4096 pixels) + `<name>.vfx.json`. Format in
  `apps/character_creator/EXPORTS.md`, "Effects".
- Built-ins (`library.dart`): `heal_sparkles`, `hit_spark`, `smoke_puff`,
  `magic_ring`.
- Smoke family (`smoke.dart`): `smoke_cloud_big`, `smoke_jet`,
  `smoke_rings`, `smoke_wisps`, `smoke_haze`, `smoke_burst_hand`,
  `smoke_trick`; white, recolour with `withTint` (`smokeTints`).
- Emote bubbles (`emotes.dart`): `!`, `?`, sad, heart, anger, sweat,
  music, `...`, zzz, idea. Pixel grids authored in that file, Sega Genesis
  9-bit palette, pixel_kit sprites (saved as Pixel Forge files too), 4-frame
  pop-in.

Preview: `dart run tool/preview.dart out.png` (or `out.png emotes`, or
`out.png smoke` for the smoke family in white, cyan and violet).
Tests: `dart test`.
