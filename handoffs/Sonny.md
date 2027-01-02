**HANDOFF: Sonny (sounds, synthesizer)**

Everything finished is on GitHub. Only old drafts, copies and leftovers will be gone when this session closes.

**1. Branches**

| Branch | Tip | Holds | In main (`675f37e2`) |
|---|---|---|---|
| `sound-effects` | `d61475f8` | the synthesizer, app, sounds, tunes and sound library | yes |
| `kept-sonny-sound-scripts` | `34d34dce` | 127 recipe and script files in `kept/sonny_sound_scripts/` | no, and it needn't be |

There are no unpushed commits, no stash, and the main folder is clean.

**2. Finished**
- **Engine:** `packages/synth_engine`. **App:** `apps/modern_synth`. Docs are `GUIDE.md` and the app's `MANUAL.md`.
- **Sound sources:** three oscillators, recordings, grains, FM, morphing waves, strings, and bow/breath.
- **Shaping and playing:** two filters, effects, connections, drawn curves, layers, two-sound blends, patterns, scales and tunings, chords, touch pad, MIDI keyboard.
- **Library:** 685 ready sounds and 6 tunes from old sheet music, with their sources written down. `packages/sfx_kit` has 1,152 sound effects.

**3. The owner's answers**
- **Approved:** the sound batches through the 50 string and 50 bow/breath sounds, and the first three tunes ("Yeah they sound good, keep going").
- **Second three tunes:** I have no separate yes written down for these.
- **Unanswered:** the 62 grain sounds and the 62 chord and curve sounds.
- **Needs the owner's yes:** a phone build. `apps/modern_synth/.ci-skip` holds it back.
- **Waits for the owner:** a growl needs a real recording from them.

**4. Left or parked**
- **List job:** not done. On `37926af5`, 1,212 ids were missing. Main's list has changed since, so count again.
  - In `packages/sfx_kit/tool/creator_check`, run `WRITE=1 flutter test`, then `dart test` in `sfx_kit`.
  - Print the list only, with no default sounds. New ids need a "none yet, the game chooses" entry, and new monster kinds need naming in `creator_table.dart`.
- **Real instruments:** the VSCO 2 CE download was blocked by the network. Read `docs/SYNTH_INSTRUMENT_SOUNDS.md` first.
- **Ideas not started:** vocoder, per-note pressure from MIDI keyboards, more sounds, more tunes. A screen overhaul is for later, in the owner's words.

**5. Tests**
- On `d61475f8`: engine 159 pass; app 77 pass, 1 skipped (Windows MIDI); both analyze clean. No known failures.
- I haven't run these tests on today's main.

**6. Known faults and limits**
- `creator_check` fails until the list job is done.
- Nothing has been run on a phone, and the Android and Windows MIDI code has never been compiled.
- I judged sounds by measurement, not by ear.

**7. Decisions and traps**
- Sounds are never matched or attached to assets.
- No more sound library work, and no new monster sounds from the old chip tools.
- No copied presets or names, and nothing with unclear terms.
- Run `dart run tool/guide.dart` after changing controls, and `dart run tool/sounds.dart` after adding sounds.
- Never rerun an old batch script over saved sounds.
- After an engine change, check that the earlier sounds come out the same.

**8. Only on this machine**

I made everything again today to check:
- All 685 synthesizer sounds and all 1,876 library files can be made from GitHub.
- All 6 tunes can too. They typically come out within about 0.2 dB of the final takes here, because of a later overdrive fix.

**Synth drafts that can't be remade exactly.** I have no approval or rejection on record for any single draft. None matters, because the finished version of each is saved.

| Drafts | Size in MB |
|---|---|
| temple_air, space_deck, campfire, new_record, glitter_pad | 0.7, 1.4, 1.2, 0.2, 1.7 |
| lava_field, river, ghost_house, busy_street | 1.1, 1.6, 1.4, 0.5 |
| clay_whistle, tin_whistle, tyre_squeal, big_wheel_stop, double_reed | 1.2, 0.5, 0.2, 0.6, 1.2 |
| short_bows, aah_stab, brass_stab, trance_gate | 1.2, 1.1, 0.6, 1.1 |
| snap_snare, hand_clap, fat_snare, four_piece_kit, beatbox_kit | 0.4, 0.4, 0.4, 0.7, 0.3 |
| telephone_lead, kart_engine | 0.7, 0.5 |
| glass_floor_bass (this name was dropped) | 0.7 |

- **Four approved sounds changed slightly afterwards:** razor_lead (1.1 MB), alarm_red (0.8), hot_wire (1.2) and paper_lead (0.7). The overdrive fix moved them by about 1.5 to 3 dB. The owner probably heard the older takes.
- **About 60 more synth sounds** have older takes here that measure nearly the same as the saved ones.
- **Sound library:** 438 older files, 24.8 MB in all, from a Dec 26 export. I haven't named them one by one: 243 `thing`, 98 `kit`, 77 `voice`, 20 others. The current library replaces them.
- **Listening MP3s sent to the owner:** the exact files here will go. The copies sent in this chat are separate.
- **Doesn't matter:** early tune takes, test renders, pictures, logs, built programs, old engine copies, downloaded sheet music, and the older `the_scrapyard.room.json`, which main has newer.
- **Correction:** I named a dropped draft `slowes` earlier. It never existed; my script had cut a file name short.
- I know of no recording by the owner here.

**READY TO CLOSE**