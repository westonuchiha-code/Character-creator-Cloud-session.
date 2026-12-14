# THE PLAN (owner's list, written with the owner one item at a time, 2026-12-14)

Read ALL of this file before doing anything, every time. Update it every time
anything is done, started, stopped or changed. Work only on what is on this list,
in this order, and only with the owner's yes for that exact item.

(The PLAYBOOK at the top of CLAUDE.md says how to work. Read it too.)

## MISTAKES OF 2026-12-13/14: NEVER REPEAT (read before every job)

What happened: these cost the owner about 30% of the week's Fable usage, about
$25 of their money spent on work they never asked for, and hours of arguing. Each item says what happened and what to do instead.

1. **The engine: a whole customization system nobody asked for.**
   What was asked: the owner sent about three photos of engine bays so that when
   the Hot Hatch's bonnet opens there is SOMETHING in there instead of an empty
   hole. One simple engine-looking block, or even a picture, would have done.
   What was built (car step 8, Fable): four selectable engines (three-cylinder,
   turbo three, four-cylinder swap, electric), selectable intakes, intercoolers,
   strut braces, batteries, radiators, cam-cover and plug-lead colours, fit rules
   between them, a full modelled underside (exhaust run, tank, axles, skid plates,
   spare), and game data (cylinders, cc, power class, mass). In effect a creator
   inside the creator. The size of the engine was fine; the problem was building a
   system when one plain filler object was asked for.
   Instead: build exactly what was asked. When something only needs to "fill a
   space", make one plain model. If more seems useful, ask first.

2. **The cars: every part built and judged on ONE car.**
   The Car Creator started with nine grey-box bodies precisely so every part could
   be made to fit all of them at once. Instead, only the Hot Hatch got a real
   shell, and every bumper, light, kit, aero part, interior piece, the engine and the
   livery was made and judged on it alone. The other eight bodies stayed grey
   boxes for the whole week, so all of those parts now need checking again, and
   the owner saw one finished car for 30% of the week's Fable.
   Instead: in any creator, make and check every part on ALL bases at once (every
   car body, every character body). Like hair in the Character Creator: it must fit
   adults and children from the start, not get redone later.

3. **Fable used without asking.** Car steps 5, 6, 8 and 10 went to Fable because
   the car plan said "Fable" for them. A plan is not a yes. Fable is for art and
   very hard code only, and every single Fable job needs the owner's yes first,
   with its rough cost.

4. **Objects built without the owner's photos.** Home objects (15) and office
   objects (10) were built from general knowledge, and shop/mall was started the
   same way. The world has one time-period look set by the owner's photos, so
   general-knowledge models may not even belong in it. No photos, no model: ask
   for photos and wait.

5. **Time and Fable wasted on extras nobody asked for.** Words on art are fine
   where they belong. The mistake was spending time (and Fable) on extras that
   weren't asked for: invented word stickers, typed number plates and race
   numbers, whiteboard writing and screen messages, then reworking them. Stick
   to what was asked.

6. **Stopping and throwing away work without asking.** When the owner pointed
   out a problem, a running job (shop and mall) was stopped on the spot, and the
   tokens it had used were wasted. Car step 11 was stopped too. Never stop,
   delete or redo work on my own; report the problem and let the owner decide.

7. **Starting work nobody asked for.** After the owner said "approve everything
   for now" (meaning the sheets already sent), batch after batch was queued:
   home, office, shop, car steps 9-11. Each new job needs its own yes.

8. **Plans never saved.** The owner set the plan with me many times, and I said it
   was saved each time, but it never was. The owner had to start from scratch after
   every break. PLAN.md is now the one list: read it first, update it after
   every change.

9. **No progress updates.** Finished pictures sat on disk while the owner waited
   in the dark. Send pictures and a line of status the moment they exist.

10. **Not checking cost.** Nobody said what a job would cost before starting.
    Say the rough cost first, and warn when a plan will eat a lot of usage.

## The list (the plan the owner approved 2026-12-14 morning, with today's corrections)
1. Car Creator: finish the steps in order.
   - Step 11 app pages: built, stopped before its commit (changes on disk). Finish + commit.
   - Step 12 export. Step 13 Farm Truck + cargo. Then the other bodies, one per step.
   - Ask the owner later: the word stickers read as garbled marks when small (an extra nobody asked for).
2. Room Creator: objects ONLY from the owner's photos (review/refs/). Home (15) and
   office (10) were built without photos: redo when photos come. Shop/mall, arcade/club,
   street/transit wait for photos.
3. Monsters, one step at a time on the current skeleton: zombie and vampire first,
   then more humanoid monsters; other skeletons only after those look good.
Rules for every item: the owner's yes for that exact job; Fable only with a yes;
no extras nobody asked for; pictures sent as soon as they exist.

## Where we are: every loose end (2026-12-14, from git, queue.md and TODO.md)

### Stopped half-way
- Car step 11 (Car Creator pages in the app): built, 316 app tests passed, the pad
  test was running when stopped. 17 files on disk, NOT committed.
- Shop and mall objects: stopped right at the start; nothing built. Can resume.

### Running now
- Nothing.

### Done, saved, not pushed (14 commits)
- Room Creator: transparent tech, vintage tech (from photos); home objects (15) and
  office objects (10) (NOT from photos).
- Car Creator: step 8 engine bay (not wanted as a system; kept), step 9 lights and
  underglow, step 10 livery/stickers/plates/wear.
- CLAUDE.md rules: progress updates, photos only, Fable only with a yes, every part on every base.
- This file.

### Extras nobody asked for, and rule breaks (left as they are until the owner says)
- Extra words on art: car stickers with words, plates, race numbers, windscreen banner;
  whiteboard words and the copier screen (office); word processor screen text and
  pager numbers (transparent tech); radio dial numbers (vintage tech).
- Built without photos: home (15) and office (10) objects.
- Built with Fable without a yes: car step 10.

### Open questions waiting on the owner
- Car: fix the mirrored light on open doors (one line)? How strict is the steering check?
- Vinyl: merge the two inner sleeves into one model?
- Monster plan: its 5 questions (own creator? bug skeleton shared with the Insect
  Creator? photos of scales/fur/bark/stone? werewolves later? names OK?).

### Approved and not started
- Car: step 12 export, step 13 Farm Truck + cargo, then the other bodies.
- Monsters: zombie and vampire first (needs a yes to start).
- Room Creator: shop/mall, arcade/club, street/transit: waiting for photos
  (review/photos_wanted.md was sent).

### Older open items
- TODO.md still holds older open items: books polish notes, weapon fixes on
  unmerged branches (wt-weaponfix, wt-weapontex), paused move work (wt-mgroups,
  wt-utensilmoves), gear/shield holding fixes, the vape wand moves, and more.

## Status log (newest first)
- 2026-12-14: owner: FINISH THE CARS (Fable yes for the bodies). Running: Sonnet commits step 11; Fable builds the 8 body shells, checking every existing part on each body.
- 2026-12-14: everything paused. Waiting for the owner to confirm this list.
- 2026-12-14: list started. Everything paused until the owner sets item 1.
