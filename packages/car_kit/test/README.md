# Running car_kit's tests

The whole suite, fastest (a machine with four free cores):

    flutter test --concurrency=4 --timeout=3x

- `--concurrency=4`: four test files at once (the runner's own choice on a
  four-core machine is two). Measured on one machine, 2026-12-25: 60 min 47 s
  with two, 35 min 21 s with four; at most 3.1 GB of memory in use.
- `--timeout=3x`: a test that sets no timeout of its own gets 90 s, not
  30 s. With four files at once (or on a busy machine) each test runs slower,
  and `fire_seats_test` and `hair_fit_test` pass 30 s. Nothing they check
  changes.
- On a machine already busy with other work, more files at once gains
  nothing: use the plain `flutter test`.

Where the time goes: the flush tests (`*_flush_test.dart`, 13 files) are
about 70% of it. Each draws hundreds of different cars from 48 views and
none can be shared.

## Shared cars (`support/car_cache.dart`)

A test that only reads a car takes it from the cache, so one design is built
and exported once in a test file:

    final m = sharedCarModel(d);          // as buildCarModel(d)
    final glb = sharedCarGlbOf(m);        // as exportCarGlb(m)
    final glb2 = sharedCarGlb(d);         // both in one

- Read only. A shared model is checked against a print of its meshes and
  pages each time it is handed out again; a changed one throws. A shared
  file's bytes cannot be written to.
- A test that changes a car, or that proves two builds come out the same,
  builds its own with `buildCarModel`.
- Each test file runs in its own process: nothing is shared between files.
- Not worth it where almost every design is built once (`damage_test`,
  `interior_wear_test`): the print costs what the sharing saves.
