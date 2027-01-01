# HANDOFF, from Walter to Duke

GitHub was checked again at 23:47 UTC. There are no unpushed commits, stashes or uncommitted edits, nothing is running, and I've started nothing new.

## Branches

| Branch | Tip | What it holds | In main? |
|---|---|---|---|
| `therapy-circle` | `e8864171` | The demo script only: `apps/therapy_circle/SCRIPT.md` (4 commits) | **No** |
| `platformer-moves` | `79372bf2` | 25 platformer moves, the `gearCan` export data and paired sounds | Yes |
| `older-people` | `f3a1f3c5` | Older faces, hair, cast and moves, walking sticks, the energy charge fix, and the rope, ladder and wall climbs | Yes |
| `kept-walter-drafts` | `a470fdb7` | 118 old drafts and throwaway scripts, saved as text | **No: never merge it** |

## The therapy circle demo
- **It is only a script.** There is no code, nothing has been built, and the only test was that every move, mood, sound and object named in it exists.
- **Layout:** pitch, cast, full script, choices, what we have and what's missing, and ideas for ChatGPT.
- **The story was not approved.** The owner said: "I don't really like the story". They haven't said why.
- **Still useful:** part 5 holds for any story set in that circle.

Part 5's main findings:
1. The non-anime Face page can't pick any of the 40 heads, though they exist and export. The design file can set them by hand.
2. `benchTalk` and `benchListen` face someone on the left on the same bench, so a circle needs heads and chests turned back.
3. There are no seated mood moves.
4. Face pictures are 128 x 128. Test one very close talking face before building anything.
5. Rooms turn objects by quarter turns only, so the game has to place the chairs in a circle.

## Finished, and what the owner approved
- **Approved:**
  - Rope, ladder and wall climbs: "Yes".
  - Energy charge, after the small-body clipping fix: "Looks good".
  - Walking sticks, older-people sheets and moves page: approved Dec 26, going by your records.
- **Finished, no answer that I have:** the platformer moves. The owner was sent moving pictures on Dec 29, and I have no reply here.

## Open questions for the owner
1. What didn't they like about the demo story?
2. Do the platformer moves look right?

## Known faults
- **One-handed energy moves:** an arm sinks up to about 60 mm into the trunk on the shortest and big Mini frame bodies. By the owner's NPC rule, that needs a marker, not a fix.
- **`riverBow`:** the hand goes into the leg on the stocky man (82 mm) and the heavy man (98 mm). When I last reported it, it had no fit marker.
- **`standScratchHead`:** the fingertips measure 75–105 mm into the head, but it looks like fingers in hair. I left it.
- **Kid in baggy jeans:** the cloth stretches. It's on the known list.
- **Test failures that weren't from my work, as of Dec 28–30:** the moves picker (shader), `manners_moves`, `realistic_fold`, `realistic_marks`, and `game_pack_test` at 451×393.
- **Never run by me on these branches:** the full suite, and the Windows and Android builds.

## Owner's decisions and traps
- On the demo idea, as you relayed it: "using the non-anime characters", "just something simple that we can like test some some of this stuff out", using "all of our mouth movements and stuff".
- Your note on the pitch: say exactly what happens, because the owner is tired of vague descriptions.
- On uploads: "listen to what Duke is telling you".
- Juno's charge pose is approved ("Juno looks good though"), so fixing small bodies must not change it.
- The test cache once filled the disk with 53 GB.
- Auto mode may block a push that only you have relayed. The owner's direct yes in the chat got it through.
- `send_message` from here to you is refused (untrusted device), so my reports are only in this chat.

## Only on this machine (1.7 GB, gone when this closes)

| What | Does it matter? |
|---|---|
| About 2,700 check pictures and 50 moving pictures | No. They can be made again from the code. The main moving pictures were already sent to the owner. |
| `rope_refs.png` and `ladder_refs.png`, sheets I made from the owner's climbing references | No. The climbs are finished and approved, and the references came from the owner's own files. |
| 102 exported test models | No. They can be exported again. |
| Logs, measurements and test output | No. The results are in the tests and docs. |
| Build output and caches | No. |

**READY TO CLOSE**