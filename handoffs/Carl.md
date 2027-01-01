**HANDOFF**

- **What `car-test-cache` holds:** two commits on top of `c67d00a`, test files only.
  - `4c4445d`: `packages/car_kit/test/support/car_cache.dart` (a read-only shared car and .glb cache for tests) and 11 car_kit test files switched to it.
  - `76fee70`: `packages/car_kit/test/README.md` with the fastest full run (`flutter test --concurrency=4 --timeout=3x`) and how the cache is used.
- **Proven:** the whole car_kit suite passed, 708 of 708, on that code on 25 December (35 min 37 s with the noted command). No `lib/` file was touched and no test was skipped, deleted or loosened.
- **Ready to join main:** the main session told me on 28 December that it is already merged; I have not checked that myself. I have not re-run the suite against today's main.
- **What is left:** nothing.
- **Known traps:**
  - The cache saves about 25% on the 11 switched files, which is only about 2.5% of the whole suite. About 70% of the suite is the 13 flush test files and nothing there can be shared.
  - `fire_seats_test` and `hair_fit_test` sit close to the 30-second default timeout and fail on a slow or busy machine without `--timeout=3x`.
  - Four test processes only help on a machine with free cores.
  - The cache is per test file (each file is its own process). A test that changes a car, or that proves two builds match, must keep using `buildCarModel`; a changed shared model throws.
  - These containers have no Flutter preinstalled; 3.50.1 has to be unpacked to `/opt/flutter`.
- **Only on this machine:** nothing that matters. Working tree clean, no stashes, no commit missing from GitHub (checked an hour ago). The scratchpad holds only timing logs, and their numbers are already in the README and in this session's reports.

READY TO CLOSE: everything is on GitHub and nothing is running.

**FOR THE MAIN SESSION**
- DONE: handoff above.
- NOW: nothing running.
- NEXT: nothing.
- LEFT: nothing.