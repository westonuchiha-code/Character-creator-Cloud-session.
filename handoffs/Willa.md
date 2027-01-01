**HANDOFF: Late for Class, from Willa, checked 2027-01-01**

**1. Branches (all on GitHub)**

| Branch | Tip | What it holds | In `main`? |
|---|---|---|---|
| `wizard-school` | `710334ec` | The demo. `main` has the same version of it. | Yes |
| `street-extras` | `a68141c9` | The pieces taken out: dog's lunge, van's throw, the square shadows, the look at her face, old monitors. | No |
| `kept-willa-drafts` | `e28b4244` | My drafts and comparison scripts, in `tool/kept_drafts`. | No |

- The version with sounds is commit `bb3cf65e`, in `main`'s history.
- `street-extras` still has the stretched cat and monitors and the cut-up toast the owner rejected. Use it for reference and don't merge it whole.

**2. How it's put together** (`apps/wizard_school`; read `README.md`, then `PLAN.md`)
- **Exports:** every asset comes from the creators and is never in git. Write them first: `cd tool/export && flutter pub get && flutter test test/export_test.dart`. Add `--dart-define=ONLY=street` for the street alone.
- **Street layout:** `tool/export/lib/morning_street.dart`.
- **Code:** rules in `lib/src/sim`, drawing in `lib/src/scene`, controls, camera and screens in `lib/src/game`. The numbers for how it feels are `Tuning.late` in `lib/src/feel/tuning.dart`.
- **Tests:** `flutter test --enable-impeller --enable-flutter-gpu`, after the exports. All 121 passed on `710334ec`; I haven't run them on today's `main`.
- **Pictures:** `tool/look_test.dart` takes the same nine stills each time. `tool/street_video_test.dart` with `tool/export/bin/gif.dart` makes GIFs.
- **Phone build:** start `.github/workflows/wizard_school.yml` by hand. It writes the exports itself and posts to the `wizard_school-latest` release. The APK there is from `710334ec`, with the original wall colors.

**3. Finished**
- Level 1 plays from her front door to inside the school: street, two alleys, backyards, busy street, gate.
- It has traffic with drivers, dogs, a cat, the man with the monitors, coins, toast, a clock, a grade and touch controls.
- The older yard level still works (`loadPlay`).

**4. The owner's decisions, in their words**
- **Status:** "both good stopping points until we have time to really sit down and polish them" (through you). That isn't a final approval.
- **Level 1 route:** "Yeah that sounds right for Level 1".
- **Hits:** they picked "Every hit knocks her down", and "don't add any more layers to it".
- **Monitors:** "The bigger size works better cuz it's a more realistic size compared to the body".
- **Sound:** "I hate all the sound effects in this stupid running game please take them out".
- **Wall colors:** "no one ever consulted me on whether or not the f****** colors needed to be changed". They're back as they were.
- **Missing pieces:** "if you need a new piece you need to ask Duke ... don't f****** just make s*** up".
- **Design changes:** "we need to talk about stuff more instead of you just going off and doing s***".

**5. Parked**
- Levels 2 and 3, and the wake-up cutscene.
- Obstacles in the backyards and on the busy street: the owner decides.
- **Back doors:** Iris's work is in `main`, but the demo doesn't use it. Set `backDoor: true` on a building; see "Back and side doors" in `EXPORTS.md`.
- The street's `paveF`, `paveM1` and `paveM2` strips could become the houses' own paving, now that Iris has fixed it.
- Wizard signs, the spell button, the app name and the icon stay for now.

**6. Known faults**
- A car coming from behind gives no visible warning now that the horn is gone.
- When she runs flat out, she's past the driveway before its car comes out. Only a slow player gets hit there.
- The creators had no sprint, running stumble, fence vault or quick get-up when I last checked. They also had no blink that keeps the toast mouth.
- `PLAN.md` is out of date in places: it still mentions barks and honks, and lists the back doors, paving and land edge as missing.

**7. Traps**
- A new export from today's `main` will include Iris's paving and edge changes, so the street may look different. Compare stills before showing it.
- `packages/room_kit/lib/src/platform_motion.dart` and the demo's `lib/src/sim/platform_motion.dart` must stay identical.
- Running `pub get` in `apps/character_creator` changes its `pubspec.lock`. Don't commit that.
- The repo is public: no names, art, sounds or text from the PS1 game, and the owner's screenshots stay out of git.
- The heroine is a normal slim body, never the Mini frame. No long coats, robes or long skirts.

**8. Shown to the owner, no answer seen here**
- The sheet with the original wall colors back.
- The calmer lawn, patios, different back windows and coins that don't turn thin. They were on the same list as the wall colors, so **don't count them as approved**.
- Jumping over the dogs to get through their alley. You told me the owner has seen it, but I have no yes.

**9. Only on this machine**

| What | Does it matter? |
|---|---|
| The owner's screenshots (11 files) | Not for the demo. They're deliberately not in git, and what I learned from them is in `PLAN.md`. The owner sent them from their phone; I can't tell if they still have them. |
| Exports, 47 MB | No, the export tool remakes them. |
| Old sound files | No, the export tool at `bb3cf65e` remakes them. |
| Test videos, stills, logs, printed lists | No. The main sheets and GIFs were sent in this chat. |
| Half-finished copies of code files, a push script, a draft of the research notes | No. They're superseded by what's in git. |

No commits, stashes or unsaved edits exist only here.

**READY TO CLOSE**