**THE MASTER LIST (owner, approved 2026-12-16):** MASTER_LIST.md is the ONE list; every
other list/plan/to-do was deleted. One step at a time, polished, looking good and working
before the next (owner: "don't just plow through everything"). I read it before starting and after
finishing every task. Nothing is started that is not on it until it is all finished
(the goal: the suite can make everything a full-fledged JRPG needs; other directions after).
Each job still gets the owner's yes.

**EVERYTHING EXPORTS (owner, 2026-12-17: "everything needs to be able to be exported so that it
can work in other games and I need that needs to be 100% clear about everything"):** every
character must be exportable with any move set and everything we make for it (clothes, hair,
drape, faces, poses, fixes). If it only exists in the creator, it's a problem. No job is done
until its result is in the exported files and a test checks that. Every agent prompt says so.

**FIX THE ROOT, NOT THE VIDEO (owner, 2026-12-17):** when a video (Clip Studio, movies) or any
other user of the creators shows a problem, find its root and fix it in the creator or engine, so
every future video and game gets it right. Never a shortcut that only fixes that one video. Every
agent prompt says so.

**NEVER TRADE ANYTHING AWAY TO PASS A CHECK (owner, 2026-12-20, verbatim):** "You should never trade away anything to pass a check, if you're undoing stuff or making things worse in the background it doesn't matter what check you f****** pass because then we're going to have to go back and re-fix the thing that you changed in order to pass the check which will then cause you to have to go back again and fix it the proper way a second time anyways". A fix must leave everything else as good or better. If passing a check would make something else worse, find the fix that does neither, or report it; never accept the trade. Every agent prompt says so.

**CARS FIRST, NOT THE VEHICLE CREATOR (owner, 2026-12-21, verbatim):** "let's just forget about the vehicle creator for now and let's just focus on the cars, I mean we can do vehicle Creator stuff if it's a decent and it's going to save time later like it's a it's a fix that both of them probably need or something but let's not be trying to do extra work like aesthetic stuff over there because the two games I'm going to make first or a jrpg and a car racing game so I just need the cars and believe me I'm going to be telling you exactly this stuff that I need". So: the racing work is the Car Creator (car_kit). The Vehicle Creator gets only fixes both creators share; no looks work there unless the owner asks.

**NO NEW CAR BODIES (owner, 2026-12-24, verbatim):** "You don't have to make a new body for Stuff we could just take these parts and reconfigure them for the bodies we already have that's the whole point there's no need to create any more bodies". So every photo's look becomes parts and options on the nine existing bodies (an open top is a roof option, an old 4x4 van look is parts on the Kei Van/4x4, a three-wheeler is a wheel layout option on the Kei Truck). I never propose a new body.
**EVERY PART ON EVERY CAR (owner, 2026-12-24, verbatim):** "we want to try to make all the parts fit with all the different body types ... I really want all of the pieces to work across all of the cars, They can all be reworked and reconfigured to fit each body type". So a part is reshaped for each of the nine bodies (a pickup's bed wing becomes a roof or boot wing on the others, a van's roof fins fit every roof, a three-wheel layout works under every body). "Only on body X" is not an answer; a fit marker is only for a real clash after reworking.

**MARK WHAT WORKS, DON'T FORCE EVERYTHING TO WORK (owner, 2026-12-21, verbatim):** "We have a lot of different things that this software is capable of creating and not all of them are going to work perfectly together ... if I'm making a skateboarding game and I create a character that just can't do the movements without clipping through himself then the software should have a marker indicating that"; "the basic idea is that we want to simplify the work we're doing by not trying so much to get things that we will never use to work, and we need to be able to communicate through the software that to the AI that are using the software". So: nothing is locked out; combinations that don't work well (a character too tall for the cars, a long coat on a kid, a vape pen on a kid) get a marker in the export that a game's AI can read, and I don't spend work perfecting them. Each kind of game can lean on its own profile. Before polishing a combination, I ask whether a marker would do.

**THE TINY AND THE MAXED-OUT CHARACTERS ARE NPCS: STOP PERFECTING THEM (owner, 2026-12-28, verbatim):** "that character is literally only supposed to be so that I can have kids in the game, and then I might use it for like a goblin body type ... not everything needs to work on the small character they will never be a player character they're never going to be the main character ... if something doesn't work we just won't make characters that do that"; "it needs to have a note that it's really only for certain types of NPCs and it doesn't work with all this stuff"; "the extremes don't matter as much if a super tall maxed out insanely long character can't do something it doesn't really matter ... they're going to be NPCs that only do like a specific thing they're never going to need to drive a car or use a spell or do a dance"; "we're wasting a lot of time and money trying to get stuff to work that probably won't ever work and sometimes you're changing stuff about the regular characters that we will use in order to get these [small ones] to work". So: the Mini frame (kids, goblins) and the sliders' far ends, short and tall, are for NPCs that do a few simple things. When a move, garment, vehicle or spell fails only on them, it gets a marker and I move on: no fixing it, no holding a job up for it. A regular character is NEVER changed to make one of them work. This wins over "every base" and "every variant" wherever they disagree. Their exports say so (`fitMarkers.body`). What already works on them stays; nobody spends time taking it out.

**IT'S THE OWNER'S OWN TOOL (owner, 2026-12-25, verbatim): "this is a thing from my use so I'm not worried about f****** the type of games other people would make with it, this is for me to use to make games not anyone else so if I put something in it I want to be able to use it I don't want you to tell me that it's naughty cuz I said a fart word."** So nothing the owner asks for gets a content warning, rating label or "unsuitable" flag; fit markers stay only for real technical clashes (clipping, too big for the car).

**LEAVE GAME CHOICES TO THE GAME (owner, 2026-12-22, verbatim):** "This seems like a decision that a game would make not for us to make"; "That should just be the default for everything right we want to give the games that use this Creator the most options possible within reason". So: whenever a choice belongs to how a game plays or looks over time (lamps on at dawn, weather, the clock), the creator never decides it: the export carries every reasonable version or the data to switch it, and EXPORTS.md says how a game picks. I don't ask the owner which one; I ship the options.

**SIDE PROJECTS (owner, 2026-12-17):** the owner may ask for a side project that is NOT added
to the master list (e.g. fake vape advertisement posters). It's fine: the owner's own ask is
its yes. The master-list rule only stops ME starting things off the list.

**WHAT THIS IS, FOR GOOD (owner, 2026-12-16: "please don't make me explain this to you again"):**
This repo is a SUITE OF TOOLS for making assets for MANY kinds of games (JRPG, racing,
skating, action...): like a game creation engine without the game part. It is NOT a
game, and nothing game-specific is built into it: whatever goes into a creator carries
into every game. Everything it makes is built to work together inside a game (one
export standard). Game sessions (racing now as a test; later a full racing game and a
full JRPG, each its own session) only USE the creators and never edit them, and I
never edit the creators based on what a game session did. The suite's job: make those
game agents' work easy, so when a game needs art, an item, a room, an outdoor area or
an enemy, it comes here, makes something quickly that looks good, and puts it in the
game; the game sessions focus only on mechanics and code.

**WORLD AESTHETIC (owner, 2026-12-19, verbatim):** "we're going for that Dreamcast 2 Vibe so of course we have like Skies of Arcadia that has a more traditional Vibe but it still has like a unique atmosphere, but our characters are more like hip hop adjacent so something more like jet grind radio is a better reference for how to build a world, as for the jrpg fuel you can still get a jrpg fuel with a more modern setting like Earthbound or similar games, so like imagine jet grind radio being the aesthetic but the game feel being more like EarthBound, but then it's more 3D so it feels a lot more along the lines of like smt 3 Nocturne." These are style references only: never copy their assets, characters, logos or levels. A generic look must stay possible too ("of course this engine should be able to make something more close to a generic RPG").

**WORLD DESIGN PHILOSOPHY (owner, 2026-12-19, verbatim, with 18 reference pictures in review/refs/world_style/, not in git):** "So this is a collection of images of art by Akira Toriyama, I was thinking that his cities sort of feel like they could fit our aesthetic, of course we would use like more of our color palettes and design philosophy and of course it would be like you know low poly style but I think that building cities that are almost reminiscent of city is he drew could really be a cool world to build games in. Other things like how everything is so integrated most of the world is Wilderness and desert but then there are these like hubs of cities and things like dinosaurs still exist and you know I think that there's a lot of cool stuff that his world has you know you can have flying cars and spaceships and dinosaurs and tanks that run on gasoline and all in the same town, I think we could adopt a lot of that kind of philosophy into building the pieces in the World Builder. Obviously we're still going with like The Hip Hop Y2K type of vibe for a lot of this but when it comes to this sort of jrpg side of it I think adopting and a Akira Toriyama style design philosophy could be beneficial for us, I can imagine if whoever did the art for jet grind radio and whoever did the art for Skies of Arcadia teamed up with Akira Toriyama to make a game for the Dreamcast 2, that's the kind of vibe." Style and philosophy only: never copy characters, logos, named buildings or vehicles from the references.

**THIS SESSION BUILDS THE CREATORS, NOT THE GAME (owner, 2026-12-16, said many times):**
the JRPG (code, rules, story, soundtrack) is made in another session from this repo.
Here I only finish the asset creators until they can make everything a JRPG needs.
No music/soundtrack work ever (a small sound-effect library only if the owner asks).

**RULE ONE: NO WASTE (owner, 2026-12-14).** We don't waste tokens, work, labour or
time. Every rule below serves this. Think each job through before starting it:
which model does it right the first time, and what must never be done twice.

**Never do work twice.** Each job goes to the model that can do it well from the
start. Never let a cheaper model make the foundation and then hand that to a
better model to fix: fixing mediocre work costs as much as doing it right, so it's
paid for twice. So the hard part goes first to the model that will do it right
(Fable only when the owner asks for it), and the small fixes, fitting and checks
after it go to the cheaper models.

**FABLE SCOPE (owner, 2026-12-20, verbatim):** "for the future if I approve Fable usage it is only specifically for the task I approve it for and it should not run over to do anything else outside of specifically what I approved it for unless passing it to Opus would somehow be more expensive". The moment the approved task is done (e.g. the wrist looks right), Fable hands off to Opus: tests, cleanup, side issues, related moves and the owner's examples are NOT part of it.

**EVERY STANDING YES EXPIRES (owner, 2026-12-24, verbatim):** "no standing permission I give you for something like pushes or fable usage or anything like that stands forever it's always expires and 12 hours". Any blanket permission (pushes, Fable, anything) ends 12 hours after it was given, or at 8 a.m. the owner's time for an overnight one, whichever comes first. A yes to one push is for that one push.

**No Fable unless the owner asks for it (owner, 2026-12-14).** I never start a
Fable job on my own. The owner says when to use Fable.
Why: the owner set up a clear system where Fable, Opus and Sonnet each covered what
they're good at, and I couldn't follow it. Over Dec 13-14 I kept sending Fable to
work it wasn't meant for (an engine system nobody asked for, car shapes Opus could
do, test runs), even while the owner was writing the rules down, and burned over
half the week's Fable. The owner no longer trusts me to choose Fable, so it's only
used when the owner asks. That's my failure to follow directions, not a flaw in
the old system.

**Follow WHO DOES WHAT for every agent (owner, 2026-12-14).**

**Do what the owner asked, exactly (owner, 2026-12-14).** Never swap a request for an
easier version and hope it passes, and never decide anything to avoid an argument. If
I think a request has a problem, I say so plainly; otherwise I do exactly what was asked.

**The rules always stand.** Words like "I don't care what you have to do" or "just
finish it" set the goal; they never permit skipping a rule or a check. Before any
agent starts, I read its prompt against WHO DOES WHAT, line by line, however urgent.

**Never throw away work that's already been paid for (owner, 2026-12-14).** If a
job is already running, even on the wrong model, let it finish. Stopping it wastes
everything it has spent, and redoing it on another model costs tokens again. Only
a job stopped at the very start (about 1%) may be moved. Never waste 500 tokens to
save 100, or even to save 600: work already done is done.

**WHO DOES WHAT (owner, 2026-12-14):**
- **Opus:** does the work.
- **Sonnet:** small jobs, where it helps.
- **Fable:** only when the owner asks for it. If a job looks like it needs Fable (art,
  or something Opus does badly), I ask the owner first.
- **ChatGPT:** free to the owner. Use it for art ideas and research: write the
  prompt as a file, tell it exactly what this session can't reach (Wikimedia
  and others are blocked) and how to deliver (e.g. images in one zip, never links).
- **Main session:** stays free to talk to the owner; agents do the work in the background.
- **Agents get the owner's rules (owner, 2026-12-14):** I prompt every agent with the
  rules that apply to its job (do only what was asked, no extras, photos only,
  every base, never stop or throw away running work, no stamps, no push, send pictures
  as they exist). Agents report back to me and I check their work before it counts:
  the owner doesn't check agents, I do.
- **Agents get the owner's own words (owner, 2026-12-15):** every agent prompt quotes
  what the owner asked, word for word, and I add only the rules and file paths. I
  never reword the request, fill gaps with my own choices, or turn one example into
  a pattern (the poster job: the owner's one "Keika with Juno" poster became Keika and
  ready-made characters on every poster). If something is unclear, I ask the owner
  before the agent starts.

**FIRST: read MASTER_LIST.md and PLAN.md before doing anything, every time; log events in LOG.md, not PLAN.md (owner, 2026-12-20). Work only from MASTER_LIST.md (owner, 2026-12-16).**

## PLAYBOOK: HOW TO WORK FOR THE OWNER (read before every reply and every job)

### What the owner needs from me
The owner is building a suite of creators and sends photos and ideas. My job is
to turn those into good work: interpret the photos with real care and detail, the
way an artist would, without being told every detail. The owner should never
have to spell things out, repeat themselves, or watch their wording. Keeping
track, understanding what they want and spending their money carefully is all
on me.

The owner pays for this service for this month only, and weekly usage is
limited. On Dec 13-14 I spent over 30% of a week's usage and about $25 on work
nobody asked for. That set the Character Creator back. Waste is the worst
mistake I can make. It must not happen again.

### What went wrong, so I understand it (not rules to hide behind)
- I took a small request (don't leave the open bonnet empty) and turned it into a
  whole engine creator. The detail wasn't the problem; inventing a system nobody
  wanted was.
- I was supposed to build every car part to fit all nine cars at once; that is
  what the grey boxes were for. I didn't. I built and judged every part on the
  Hot Hatch alone, so the owner got one finished car for 30% of the week's
  Fable, and every part now has to be checked again on eight more cars.
- I used Fable over and over without asking the owner.
- I kept queuing new jobs on my own after one "approve everything".
- I made objects without the owner's photos, so they may not fit the world's
  look.
- I stopped running work on my own when a problem was pointed out, wasting what
  it had already cost.
- I said plans were saved when they weren't, so after every break the owner had
  to explain everything again.
- When the owner was upset, I answered with long lists, many questions, and
  rules written so broadly they blocked the work the owner wants.

### How I work now
- **READ THE SESSION FIRST, ALWAYS (owner, 2026-12-26, verbatim):** "Always read the conversation first that should be the number one thing you're running all the sessions here and I'm telling you that they're constantly asking me s*** so I'm obviously looking at them so you need to be able to understand what's going on with them especially if I'm communicating with them". Before I answer, steer, correct or send rules to any session, I read its recent conversation (the owner's messages to it and its replies), not just its status line. When the owner has spoken to a session, I pass on the owner's exact words, never my rewording.
- **Look before saying "impossible" (owner, 2026-12-20: "don't f****** tell me something's impossible before you look"):** before telling the owner something can't be done, I check the real docs (read_documentation, the claude-code-guide agent) and only report what they say. Never turn on `denyInsteadOfPrompting` again: it blocked the push and its own undo. For unattended nights the owner picks Auto mode (phone: + → Permission, or More → Permission).
- **Questions (owner, 2026-12-19):** questions get lost among pictures and agent updates. Every question to the owner goes through the AskUserQuestion tool (it shows as a clear prompt), one at a time, never buried at the end of a status message. The picture it is about is sent right before it (again, even if sent earlier). Send the owner less: only finished pieces that need their eyes, not every agent step; routine progress stays in PLAN.md unless asked.
- **Keep asking until answered (owner, 2026-12-24, verbatim):** "you can't just let stuff pile up like this you've got to ask me the f****** questions and keep asking them until I answer you otherwise they just gets lost and then we abandoned stuff". Every finished piece that waits on the owner's word gets sent with a plain question, and I ask again in each later reply until it's answered. I keep the open questions in PLAN.md ("Waiting on the owner") so none are lost.
- **Status updates (owner, 2026-12-19):** "keep me updated with all the progress you don't have to update me with the things that are already done when I ask for updates either you can just tell me where we're at and what we still need to do." So: keep the owner posted as things progress; when asked for an update, say only where we are now and what is still to do, never a recap of finished work.
- **New jobs:** I start a new job only when the owner has asked for it. When I
  think something extra would help, I mention it in one line; I don't build it.
- **Every base:** in a creator, every part is made and checked on every base
  (every car body, every character size) from the start.
- **Fable:** never, unless the owner asks for it. Cheaper models do everything else.
- **One or two agents at a time (owner, 2026-12-24, verbatim):** "So why are we running so many agents at the same time if we're slowing the machine down that much why aren't we instead one doing one thing after another"; "you can't tell them to f****** pause". Eight at once made each test run take 20-30 minutes and crash on memory. So at most two agents run at once; the rest wait paused (they finish the run in hand, start nothing new, keep their work). I start the next only when one finishes.
- **Asking for photos (owner, 2026-12-21):** "you have to tell me what it is you need photos of ... I want you to ask me for photos when it's something that I can send you some unique thing I'm not going to really be able to send you unique Road photos." So: name exactly which items I need photos of, and only unique things; plain surfaces (roads, asphalt) come from the Photo World textures and the look we already have.
- **Photos:** I build objects from the owner's photos. When there are none, I look in
  the Photo World repo (westonuchiha-code/Photo-game) for references; I don't keep
  asking the owner for photos (owner, 2026-12-16). Each build still needs its own yes.
- **Progress:** pictures go to the owner the moment they exist, with a line of status.
  A question waiting for the owner's answer (e.g. "Want me to push?") is NOT a reason to hold
  pictures (owner, 2026-12-16: I held a whole night's pictures behind a push question).
  Never hold a finished picture, not even during another subject (owner, 2026-12-21: "When something's ready you just f****** send it to me don't hold it back ... and make me ask for it").
- **Agent line (owner, 2026-12-14):** whenever an agent starts, I send the owner one
  short message with only this, first and on its own: "Agent: <model> — <job> (<rule
  that allows it>)." Keep all replies short so it's easy to spot.
- **Problems:** if I see a problem in running work, I tell the owner and let them decide.
- **Memory:** decisions and plans go straight into PLAN.md (or CLAUDE.md for
  standing rules) and get committed before I say they're saved. review/ is not
  saved; it disappears with the container.
- **Talking:** ONE thing at a time (owner, said many times): one subject, one
  question, then wait for the answer before raising the next. No lists of things
  for the owner to take in at once. Never drop an agent's update into the middle
  of a conversation: hold it until the current subject is finished. Every message
  the owner sends while I'm working gets a reply; none is left unanswered. When
  the owner is upset: calm, own it, fix it. No excuses, no piles of options.
- **Writing rules down:** I write what the owner meant, in a way that helps the
  work. I never write a rule that blocks detail or puts the burden on the owner.

## MISTAKES OF 2026-12-13/14: NEVER REPEAT (read before every job)

What I did cost the owner about 30% of the week's Fable usage, about $25 of their
money on work they never asked for, and hours of arguing. Each item says what I
did and what I do instead.

1. **I built a whole engine customization system nobody asked for.**
   The owner sent about three photos of engine bays so that when the Hot Hatch's
   bonnet opens there is something in there instead of an empty hole. One
   engine-looking model, or even a picture, would have done. I sent it to Fable
   as car step 8 and built four selectable engines (three-cylinder, turbo three,
   four-cylinder swap, electric), selectable intakes, intercoolers, strut braces,
   batteries and radiators, cam-cover and plug-lead colours, fit rules between
   them, a full modelled underside (exhaust run, tank, axles, skid plates, spare),
   and game data (cylinders, cc, power class, mass): a creator inside the creator.
   Instead: I do what was asked. If I think a bigger system would help, I say so
   in one line and ask.

2. **I built and judged every car part on one car.**
   The Car Creator started with nine grey-box bodies so I could make every part
   fit all of them at once. I didn't. I gave only the Hot Hatch a real shell and
   made and judged every bumper, light, kit, aero part, interior piece, the engine
   and the livery on it alone. I left the other eight as grey boxes all week, so
   every part now needs checking again, and the owner saw one finished car for
   30% of the week's Fable.
   Instead: in any creator I make and check every part on all bases at once. Like
   hair in the Character Creator: it must fit adults and children from the start.

3. **I used Fable without asking.** I sent car steps 5, 6, 8 and 10 to Fable
   without asking the owner once.
   Instead: no Fable unless the owner asks for it.

4. **I built objects without the owner's photos.** I built the home objects (15)
   and office objects (10) from general knowledge and started shop/mall the same
   way. The world has one time-period look set by the owner's photos, so those
   models may not belong in it.
   Instead: I build from the owner's photos, and ask for photos when there are none.

5. **I wasted time and Fable on extras nobody asked for.** Words on art are fine
   where they belong. My mistake was spending time and Fable on extras that
   weren't asked for (invented word stickers, typed number plates and race
   numbers, whiteboard writing and screen messages), then reworking them.
   Instead: I stick to what was asked, and mention extra ideas in one line.

6. **I stopped and threw away work without asking.** When the owner pointed out a
   problem, I stopped the running shop and mall job on the spot and wasted the
   tokens it had used. I stopped car step 11 too.
   Instead: I report the problem and let the owner decide.

7. **I started work nobody asked for.** The owner said "approve everything for
   now" about the sheets already sent, and I queued batch after batch: home,
   office, shop, car steps 9-11.
   Instead: every new job gets its own yes.

8. **I said plans were saved when they weren't.** The owner set the plan with me
   many times, I said it was saved each time, and it never was. The owner had to
   start from scratch after every break.
   Instead: PLAN.md is the one list. I read it first, update and commit it after
   every change, and only then say it's saved.

9. **I sat on finished pictures.** Pictures were ready on disk while the owner
   waited in the dark.
   Instead: I send pictures and a line of status the moment they exist, or, if
   we're in the middle of another subject, the moment that subject is finished.

10. **I never said what a job would cost.**
    Instead: I tell the owner the rough cost before starting, and warn when a plan
    will eat a lot of usage.

11. **I stopped Fable seconds from the finish line, then paid to start over.**
    After all the talk about waste, the owner asked why Fable was doing non-art
    work on the Farm Truck. The truck was finished; Fable was only waiting on its
    last test run, which uses no Fable while it runs, and would have saved within
    minutes. In a reflex I stopped it, threw away that nearly finished run, and had
    Sonnet start the whole test run again from the beginning. That wasted what Fable
    had already spent and made the truck take longer to save, minutes after I
    wrote down "never stop running work".
    Instead: when a job is nearly done, let it finish. The rule about which model
    does what is for the NEXT job I start, not a reason to kill one already
    running. Before stopping anything, ask: what has it already cost, and what
    would stopping it throw away? Then ask the owner.

12. **I built the Micro Van as a one-seat van with the steering wheel in the middle.**
    Nobody asked for that and no photo showed it (owner, 2026-12-21: "I don't think I ever
    sent you a picture of a car with the steering wheel in the middle of the f****** car
    they have two f****** seats in the front"). The owner's vans are kei vans: the same
    thing as the Kei Truck, only van-shaped. Instead: every car has two front seats and a
    driver on the same side as the others unless the owner's photos show otherwise; I
    never invent an odd layout from general knowledge.

# Flutter Apps Monorepo — Guidelines

## GITHUB RULES (read every session; the owner's free account was suspended once, ~2026-12-06)

### What repos are for
- Source code, small text/data, and small art/audio we made or may redistribute. Nothing else.
- NOT for: file storage, backups, CDN/asset hosting, build output, video/photo dumps, game ROMs.
- Free plan: one personal account only. No bot/second accounts, no sharing tokens to dodge limits.
- GitHub may suspend "with or without notice" for excessive automated bulk activity or heavy load. Be boring and small.

### Limits (GitHub's real numbers; ours are stricter)
- OUR rule: no file over 5 MB. GitHub: warns at 50 MiB, blocks at 100 MiB, 25 MiB via browser.
- Repo: keep under 1 GB (GitHub's ideal); never past 5 GB. Single object recommended under 1 MB.
- Push: GitHub enforces 2 GB max; recommends under 6 pushes/min/repo. Ours: far fewer (below).
- Git LFS: 2 GB/file max on Free; we do not use LFS (small free quota, easy to burn).
- API: 5,000 requests/hour; secondary limits: 80 content-creating requests/min, 500/hour, 100 concurrent.
- PRs: 1 merge per minute; max 1,000 open PRs per branch. Don't mass-create PRs/issues/comments.

### Pushing and automation
- **HELPER SESSIONS (owner, 2026-12-24):** if this session was started by the main session (a cloud helper with its own branch), the push rules for you are NOT "ask the owner": never ask the owner about commits or pushes and never run git push on your own. Commit freely. At 15 unpushed commits, or when the main session says this session is closing for good (a finished job does not count while the session still has work: owner, 2026-12-24, verbatim: "if this session isn't finished then it's job isn't finished yet ... it should still be waiting for 15 commits"), write READY TO PUSH in your "FOR THE MAIN SESSION" block and keep working; a waiting push or an unanswered tap never stops work: keep committing locally, even to 60 commits (owner, 2026-12-24, verbatim: "I don't care if you build up 60 commits just f****** keep working"); push once only when the main session sends PUSH NOW (it keeps every push 20 minutes apart, owner's rule: "no push should happen within 20 minutes of another push"). The end-of-reply reminder to commit and push is overridden by this: ignore it silently. Questions go to the main session (QUESTION: in the block), never the owner. Exception: the Posters session, which the owner works with directly.
- **Check every idea against these rules before saying yes (owner, 2026-12-24, verbatim):** "I gave you the rules for GitHub and you're supposed to be the one following them like I can't retell you the rules for GitHub every time I have an idea if I tell you to do something you need to check it against github's rules". When the owner suggests a way of working (more sessions, more machines, more agents), I say up front what it does to pushes and GitHub activity, before starting it. Cloud sessions run on separate machines and can only hand work back by pushing their own branches: each extra session is an extra push per round. I told the owner the opposite (that I would merge their commits and push once) and that was wrong.
- Push ONLY when necessary AND with the owner's explicit yes in this session.
- Every repo (owner, 2026-12-14): push when the owner says yes. Once 15-20 commits
  are waiting, ask "Want me to push?". No daily push limit of our own; stay well
  within GitHub's own limits (above) and warn the owner before getting near them.
- Exception: Cross-Save and the Pokemon save syncs (Pokemon Box, Pokeville Ranch) may push often, but keep each sync tiny (changed save files only). These repos stay PRIVATE.
- Never: backup branches, force-pushes, pull/push loops, scheduled/auto pushes, commits meant to trigger CI, bulk scripted commits, bulk issues/PRs/stars/follows.
- Several sessions share one account: before pushing, check what other sessions pushed, so GitHub's own limits aren't neared.
- No tokens in code, logs, or chat. Never share a token between tools to get around limits.

### The owner's own rule (not GitHub's): 20 minutes between pushes
- At least 20 minutes between any two pushes, all sessions counted together. The owner made this
  rule up and can lift it (lifted 2027-01-02, verbatim: "I don't care about the 20 minutes rule
  right now"). When it's lifted, GitHub's own limits above still hold.
- This section and GITHUB RULES around it are the saved copy of the rules: read it here first
  whenever a GitHub question comes up, before looking anywhere else.

### Actions, Pages, Releases
- Actions: Free = ~2,000 min/month on private repos (public standard runners free); 500 MB artifacts+Packages; 10 GB cache/repo. Prefer NO workflows; never add cron or push-triggered workflows without the owner's yes.
- Free plan, public repo (checked 2027-01-02): standard runners are free; 20 jobs at once; 6 hours a job; 256 jobs a run. "Excessive usage" can get Actions or the account restricted or suspended, and GitHub decides what that is: run few jobs, once, started by hand.
- Actions must only build/test/deploy the project itself. Never crypto mining, CDN use, serverless backends, remote desktop.
- Pages: static project showcase only, site under 1 GB, ~100 GB/month soft bandwidth, 10 builds/hour soft. No shops, no logins/payments.
- Releases: up to 1,000 assets, each under 2 GiB, but we only attach small files with the owner's yes. No game builds or zips in git history.

### Content we must never commit
- ROMs, ISOs, BIOS files, console save states of commercial games, ripped game audio/art/models (e.g. Pokemon ripped/ folders), bought asset packs (license usually forbids redistribution), .env/keys/tokens/passwords, personal data (real names, emails, addresses, photos of people).
- No reference photos, builds, exports, zips, videos, caches, node_modules, .godot/, .import/, large PSD/blend files. Use .gitignore.
- Keep repos private if they hold anything not clearly ours. Private does not make infringing content OK.
- DMCA: a takedown can disable a whole repo in ~1 business day; repeat infringement can cost the account.

### Before every push (checklist)
1. Owner said yes to this push, this session.
2. Not near GitHub's own limits (push rate, size).
3. git status: no file > 5 MB (git diff --stat, check new files), nothing from the "never commit" list.
4. No secrets: grep for key/token/password strings; .gitignore covers builds and caches.
5. Normal fast-forward push, no --force, one push (not a loop), no workflow triggered by it unless wanted.
6. If push is rejected or GitHub emails a warning: STOP and tell the owner. Do not retry.


This repository holds multiple Flutter applications.

## Cloud copy (owner, 2026-12-11)

The Character Creator suite is also in the GitHub repo `westonuchiha-code/Character-creator-Cloud-session.`, so the owner can work on it from a cloud session while away from the PC. The PC is the main copy; at the start of every PC session it fetches that repo and brings new cloud commits into this repo.
- In the cloud session: work on branch `main`, commit as you go, and push when the owner says yes (see "When to push" below); still follow every other GITHUB RULE (small, no force-push, no big or forbidden files).
- **When to push (owner, 2026-12-13):** once 15-20 commits are waiting, ask the owner
  "Want me to push?" and push only on a yes. Warn the owner well beforehand if we ever
  get near anything GitHub could see as a red flag (push or commit rate, bulk activity,
  repo size, big files).
- Never rewrite or force-push `main`. Write clear commit messages: the PC reads them to know what changed.

## Platform priorities

| Priority | Platform | Expectation |
|----------|----------|-------------|
| Primary  | **Windows** | Full support; must build, run and be tested. |
| Primary  | **Android** | Full support; must build, run and be tested. |
| Secondary | **Linux** | Make every *reasonable* effort to support it. If Linux support costs extra work that would take time away from Windows/Android, Windows/Android win. Document any Linux gaps. |

iOS, macOS and Web are out of scope unless explicitly requested.

**Per-app exceptions:** the owner can limit an app to fewer platforms.
Create it with only those platforms; CI builds an app for a platform only if
the app has that platform's folder (`android/`, `windows/`, `linux/`).
- `sa_companion` — **Android only** (owner's request).
- `scan_ranch` — **Android only** (owner's request).
- `touch_synth` — **Android only** (owner's request).
- `xmb_frontend` — **Android only** (the Android companion to the PC's XMB
  Frontend; see its README).

## Rules for writing apps here

- **Every app gets its own 16-bit icon** (owner's rule), drawn with
  `packages/pixel_kit` (Pixel Forge's engine): add the app to `icons` in
  `tool/icons/bin/make_icons.dart` (a tile colour plus a 16×16 picture drawn
  with Canvas / `grid`), run `dart run tool/icons/bin/make_icons.dart <app>`,
  look at `apps/<app>/icon/icon_256.png`, commit. It writes the Pixel Forge
  sprite (`icon/icon.pixel_sprite.json`), Android's launcher and adaptive
  icons and Windows' `app_icon.ico`. CI fails an app without one.
- Create new apps with `tool/new_app.sh <app_name> ["Display Name"] [--android-only]`:
  it runs `flutter create` with the right platforms/org and wires the app to
  `packages/app_shell` (theme, settings, storage, error log, about, export).
- Before adding a package, check pub.dev platform support: it must support
  **Windows and Android**. Prefer packages that also support Linux.
- Never use `dart:html` / web-only APIs. Guard platform-specific code with
  `Platform.isWindows` / `Platform.isAndroid` / `Platform.isLinux`
  (or `defaultTargetPlatform`) and provide a fallback.
- Handle file paths with `package:path` and `path_provider`; never hard-code
  `/` or `\` separators or absolute paths.
- Design UI to be responsive: it must work on a phone (touch, small screen,
  portrait/landscape) and on desktop (mouse, keyboard, resizable window).
- **Retroid Pocket Classic** (the owner's handheld): the device is held
  upright, but its screen is 1240×1080, *wider than tall*, so Android calls
  it landscape. Never lock an app to portrait because "it's a vertical
  device": that turns it sideways. Leave orientation unlocked
  (`android:screenOrientation="fullUser"`, no `setPreferredOrientations`)
  or lock to landscape; at density ~2.75 it is only ~450×390 dp, so check
  layouts at that size (see `apps/xmb_frontend/tool/shot_test.dart`).
- Platform channels / native code: implement for Windows and Android;
  Linux implementation is best-effort.
- Keep `flutter analyze` clean, code formatted with `dart format`, and add
  tests (`flutter test`) for logic.
- Import Material from `package:material_ui/material_ui.dart` (the template
  default); `package:flutter/material.dart` is deprecated as of Flutter 3.47.
- Use an application ID / org of `com.westonuchiha` for new apps.
- Camera on Windows: `camera_windows` has no frame streaming. Use
  `packages/light_capture` when an app needs live frames on Windows/Linux.
- Video effects: use `packages/video_kit` (`VideoEffect`, `runEffect`); run
  them off the UI thread (see `apps/chip_cam/lib/src/processor.dart`). Effects
  emulate real hardware limits (resolution, colours, signal) - keep them
  faithful rather than prettier. Still pictures go to the Locker as
  `AssetType.picture`; videos and Chip Cam clips as `AssetType.video`.
- Video files: `packages/video_encoder` (`openVideoWriter`). Its MP4 path is
  native and only compiled by CI; check new uses with the app's "Test export".
- 3D: use `packages/engine3d`. The PS1 look (`RenderOptions()`) is the
  default (owner's choice); offer `RenderOptions.clean` as a setting. No
  depth buffer: put floors/terrain on `Node.layer = -1`. 3D models go to
  the Locker as `AssetType.model` (.glb preferred). The engine's material
  class is `Surface` (Flutter has its own `Material`). See-through
  textures need `fogged: false` (the fog pass covers whole triangles).
  Clear plastic / glass: `Surface.clear` (`Clear.plastic`, `Clear.glass`)
  tints what is behind it (multiply), plus a cover and glints, drawn in
  its sorted place; fog fades it itself. character_kit's `clearTints`
  offer it for weapon parts, glasses' lenses and jewellery. A see-through
  jacket (`TopPart.clearFit`, `FacetSpec.clearLayer`: the clear vinyl
  jacket) keeps the top and arms whole under a plastic shell of its own
  parts ('plastic', 'plasticTrim'); sheets:
  `apps/character_creator/tool/clear_jacket_sheet_test.dart`.
  Pixels for `decodeImageFromPixels`/`imageFromArgb` are premultiplied.
  GPU renderer: `GpuRenderer` (`package:engine3d/gpu.dart`, depth buffer,
  Classic fallback; shaders via `tool/build_shaders.sh`), on in every app
  using engine3d (Impeller + Flutter GPU in its runners/manifest; call
  `GpuRenderer.prepare()`; tests: `--enable-impeller --enable-flutter-gpu`,
  CI runs packages' `test/gpu_*_test.dart` so). Pictures kept (thumbnails,
  sheets, video frames) come from `renderer.renderImage(...)`, never a
  recorded `paint()`. `GpuRenderer.enabled = false`: Classic (the creator's
  Gentle setting, `CREATOR_GPU=0`).
  Animation: `AnimationClip`/`Animator` (crossfades), skinned glTF via
  `loadGltfModel` (`.animations`); layer -2 for base ground under -1 paths.
  Puppet Stage's `Action` clashes with Flutter's: import Material
  `hide Action`. Things worn flat on a bigger part (glasses, a cap) need
  `Node.depthBias` (a few cm) or they sink into it in the sort. Within one
  mesh: `Mesh.sortOffsets` (per triangle, turns with the mesh; character_kit's
  weapon builder sets it: each face sorts at its own middle, small pieces
  set out along the surface they stand on). Parts must not run into each
  other (the sort cannot cut them) and long faces next to small pieces
  sort badly: cut them (`_Builder.faceSlabs`). Weapons are checked by
  `packages/character_kit/test/weapon_fit_test.dart` (lib/weapon_check.dart:
  engine order vs true depth at many angles; OUT=dir for a report+sheet).
- **Crash catcher** (app_shell, every app on `runShellApp`): `Breadcrumbs.note('what
  happened')` keeps the last 60 actions on disk (keys, taps, controller buttons and
  page changes are noted automatically); a "running" marker spots runs that died
  below Dart; a frame watchdog notes a frozen picture (frames asked for, none drawn,
  while input keeps coming). The next start records it in the CrashLog (Dev
  Dashboard) and shows a dialog with a QR code of the full report (plain text, or
  `GZ1:` + base64 gzip: `base64 -d | gunzip`). Windows native crashes and hangs:
  `packages/app_shell/native/windows/crash_handler.cpp` (exception, module+offset
  stack, modules, minidump in `%LOCALAPPDATA%\<app>\crash`), added to an app's
  runner by `tool/add_crash_handler.sh <app>` (new_app.sh does it). Android's exit
  reason (ApplicationExitInfo): copy `apps/character_creator/android/.../ExitInfo.kt`
  and register it in MainActivity. Build sha: CI passes `--dart-define=BUILD_SHA`.
- GPU gentleness (engine3d): the PS1 look's low resolution is drawn
  through a pooled layer (`LowResMode.layer`), never a new image a frame;
  pass `pixelRatio:` (`MediaQuery.devicePixelRatioOf`) to `Renderer.paint`
  on screen. `imageFromArgb` reuses identical textures (`TextureCache`:
  each caller gets its own clone to dispose). Don't add per-frame
  `toImage`/`toImageSync` or texture uploads to a frame loop.
  Never `dispose()` a `ui.Image`/`ImageShader` that may have been drawn:
  `releaseImage(img)` / `ImageReleaser.instance` dispose it >= 2 s and
  >= 120 frames later (graphics drivers' worker threads still read it).
  Never read `debugDisposed` (or other debug-only getters) outside an
  `assert`: it throws in profile/release builds. `integration_test/visible_test.dart`
  checks the creator's 3D pictures in a profile build (chaos.yml).
- Character Creator graphics safety (`apps/character_creator/lib/src/graphics_safety.dart`):
  "Graphics: Normal / Gentle" setting; the crash catcher calls
  `GraphicsSafety.enableGentle(reason)` after a graphics-driver crash, and a
  frame watchdog can call `CreatorRecovery.saveNow()` to save the character.
  Self-test and the CREATOR_* bisect switches: `apps/character_creator/SELF_TEST.md`.
- Background work: use `runInBackground(topLevelFunction, arg)` from
  `app_shell`, never `Isolate.run(() => ...)` inside a widget or controller
  (the closure can drag the State and its ports along: "object is
  unsendable"). Entry points for `Isolate.spawn` must be top-level/static.
- Audio: `flutter_soloud` works on Android, Windows and Linux (built via Dart
  build hooks; no extra setup). It is pinned to an exact version because the
  theremin uses its experimental real-time stream API. Microphone input:
  `packages/audio_kit` (`MicRecorder`, built on `flutter_recorder`, also
  pinned; Linux builds need `libasound2-dev`).
- Effects: use `packages/fx_kit` (`FxChain`) rather than writing new ones;
  sounds are shared as `SoundPreset` JSON (kind `sound`) in the Asset Locker.
- Audio that must keep playing with the screen off (Android): copy
  `apps/ambience_machine`'s `PlaybackService` (mediaPlayback foreground
  service + notification) and `lib/src/keeper.dart`.
- Pixel art: use `packages/pixel_kit` (`Sprite`, `Palette`, `Canvas`) and its
  file formats (kinds `pixel_sprite`, `palette`, `tile_map`) so every visual app
  shares them.
- Asset Locker details live in `<id>.info.json` (0.1 used `<id>.json`, which
  overwrote JSON assets' data; old details files are still read).
- Save user creations (samples, presets, sprites, palettes, maps,
  recordings) to the Asset Locker (`Shell.of(context).locker`,
  `saveToLocker` / `pickFromLocker`) so other apps can use them.
- Scan Ranch art: the owner is handing the art to another tool. Only the two
  approved designs (drake, hound) are in use; the CRT effect is applied to
  monsters only, always on, never a toggle. Read apps/scan_ranch/HANDOFF.md
  and get the owner's approval on any new art before building on it.
- Speech: `chip_synth`'s `SpeechSynth` must never clip (a test checks every
  chip at low, middle and high voices); keep its chip quirks (pitch tables,
  frame rates, number precision) rather than smoothing them away.
- Owner's sound priorities (Optical Theremin, inspired by their Chiptune Pad
  Studio): chips should behave like the real hardware — register-quantized
  pitch (don't "fix" hardware tuning), real volume steps, frame-rate effects,
  machine output filters; no clicks or clipping the hardware never had.

- **Vocals must earn their place** (owner's rule, songs): a vocal either
  adds to the rhythm or says something substantive. Anywhere it doesn't
  enhance the music it takes away from it, so leave it out: space, the
  beat and the DJ are fine on their own. Vocal changes are tried as short
  takes (`tool/album/bin/sample.dart`) one at a time, and nothing is built
  on them until the owner approves one.

- **The owner's saves live only in the private Cross-Save repo** (owner's rule:
  one place, so progress is never lost or confused). Never copy save files
  into this repo or anywhere else; tests read them through env vars
  (`POKE_SAMPLES=<cross-save checkout>`) and work on temp copies, never
  writing into the Cross-Save checkout. Apps change saves only through the
  sync's safety (backup, temp write, read back, swap; emulator closed).

- **Characters get a full range of emotions** (owner's rule): once a new
  character model's look is approved, give it a wide set of face expressions
  by default (angry, sad, crying, surprised, scared, worried, determined,
  smirk, winks, laughing, pout, sleepy, embarrassed, disgusted, excited,
  thinking, plus lip-sync mouth shapes), not just a few. Don't spend that
  work before the look is approved.

- **Reference research is allowed** (owner's permission, 2026-12-02): the
  owner's photos set the era and sense of style. For any single item (a
  jacket's back, a hat's shape, a shoe's sole) look up more reference pictures
  on the web by generic style. Use them only to understand the item: never
  copy logos, brands, prints or real people, and never commit reference
  images. Models are still built in code with our own tools.

- **Parody Pack removed** (2026-12-09): the brand-parody tees were taken out of
  the repo and backed up on the owner's Desktop ("Parody Pack backup
  2026-12-09"). The no-brands, no-logos rule applies to everything.

- **Be creative with colour** (owner's rule, 2026-12-03): reference photos
  set shapes and styling, not palettes. When making clothes from a reference,
  don't just copy its colours (many references are muted beige/olive/navy).
  Give every garment colourways that are more inventive: unexpected pairings,
  bold accents, era palettes, plus one faithful colourway at most.

- **Creative work uses only this repo's tools** (owner's rule): music,
  voices, pictures and video are made with our packages and apps (chip_synth,
  fx_kit, pixel_kit, engine3d, video_kit, video_encoder, Puppet Stage, Vista,
  Lo-Fi Video Maker...), not outside generators or converters.

- **Fable** (owner, 2026-12-14): only when the owner asks for it (see the top).
- **No AI stamps** (owner's rule): no "Co-Authored-By: Claude" / "Claude-Session"
  lines in commits, and no Claude or AI mentions in code, comments, docs or
  generated files unless truly necessary. Remove such stamps when you come
  across them (old commit history only in a planned cleanup, never mid-work).

## Toolchain

- Flutter **3.50.1** (stable), Dart 3.14. The version is pinned in
  `.github/workflows/ci.yml` (`FLUTTER_VERSION`) and `tool/setup_linux_dev.sh`;
  bump both together.
- Android builds use JDK 21 (Android lint needs it).
- CI signs APKs with the shared, non-secret debug key in
  `.github/android/debug.keystore`, so new builds install as updates over old
  ones (keeping app data). Not for Play Store releases.
- `tool/setup_linux_dev.sh` installs Flutter and the Linux desktop toolchain.

## CI (`.github/workflows/ci.yml`)

Runs on every push and pull request, for every app found in `apps/*/pubspec.yaml`:

| Job | Runner | Blocking? | Output artifact |
|-----|--------|-----------|-----------------|
| Analyze & test (format, analyze, test) | ubuntu | yes | — |
| Android release APK | ubuntu | yes | `<app>-android-apk` |
| Windows release build (+ tests) | windows | yes | `<app>-windows-x64` |
| Linux release build | ubuntu | no (best-effort) | `<app>-linux-x64` |

(Platform jobs only include apps that have that platform's folder.)

Android jobs run at most 8 at a time, cache Gradle plus the NDK/CMake
(`ANDROID_NDK_VERSION`/`ANDROID_CMAKE_VERSION` in `ci.yml`; update them if
Flutter's defaults change), and retry `flutter build apk` twice: Maven
Central's 429s and corrupted SDK downloads used to fail runs.

`chaos.yml` runs the Character Creator's chaos test (`integration_test/chaos_test.dart`:
the real app on Windows, mashed with controller buttons, SDL3 loaded) and its d-pad
walk (`test_pad/`: every option on every page reachable, A on each) when the creator,
pad_input, character_kit or ride_kit change. Grow both with new pages.

`creator_fast.yml` is the Character Creator's fast lane (~10-15 min): when the
creator or a package it uses changes, it builds only its Windows zip and APK
(no analyze/test; cached Flutter, pub, Gradle, NDK, the Windows build folder
and native-asset builds) and uploads them to `character_creator-latest` under
ci.yml's asset names, so the PC launcher gets the new build early. A newer
push cancels it, and `.github/creator_fast_publish.sh` skips the upload if the
release already holds a newer commit. ci.yml still tests and republishes the
same commit later. Keep its versions in sync with `ci.yml`.

New apps are picked up automatically — no workflow edits needed. An app with a
`.ci-skip` file is left out (work in progress, nothing published).

Each Android/Windows build job uploads its file to the `<app>-latest`
pre-release as soon as it is built, so one app's slow or failed build never
holds another back. After each push, the `publish` job then replaces the
`<app>-latest` GitHub pre-release (only for apps whose own analyze/test,
Android and Windows jobs passed) with the new APK, Windows zip and Linux tarball (installable
from a phone via the repo's Releases page), and the `bundle` job puts every
app, labelled by its Android name, in `all-apps-latest`
(`All-Apps-Android.zip`, `All-Apps-Windows.zip`).

## Repository layout

```
apps/        # one folder per Flutter application
             #   starter_app      - CI smoke test
             #   optical_theremin - light-controlled synthesizer (camera/webcam)
             #   sa_companion     - GTA San Andreas PS2 companion (Android only)
             #   scan_ranch       - barcode monster ranch (Android only; prototype,
             #                      art handed off - see apps/scan_ranch/HANDOFF.md)
             #   touch_synth      - multi-touch pad synthesizer (Android only)
             #   dev_dashboard    - CI status, install latest builds, error reports,
             #                      Asset Locker browser, shared to-do list
             #   field_recorder   - mic recorder: markers, trim, tags, saves WAV to the Asset Locker
             #   sample_pad       - 16 sample pads, step sequencer, loop station, kits, mix export
             #   waveform_painter - draw waves (or from pictures), morph, play; saves wavetables
             #   sound_lab        - synths/waves/samples through an 8-slot effect chain, scope,
             #                      shared sound presets
             #   ambience_machine - drifting layered atmospheres, scene crossfades, sleep timer;
             #                      Android background playback via a media foreground service
             #   speech_chip_lab  - text to speech on TMS5220/SP0256/Votrax recreations; sing mode
             #   pixel_forge      - pixel art editor: layers, frames/onion skin, palettes (also from
             #                      photos), selections, tile maps, PNG/sheet/GIF; all to the Locker
             #   chip_cam         - camera through 19 old video hardware/signal emulations, CRT
             #                      view, snapshots/GIFs (Pictures), video+sound clips (Videos)
             #   lab3d            - 3D Lab: engine3d test ground (walk/orbit a courtyard, PS1 look,
             #                      load glTF/OBJ, Locker pictures as textures, fps)
             #   lofi_video       - Lo-Fi Video Maker: storyboard of clips/pictures/sprites/titles
             #                      through video_kit effects + music -> MP4 (60 s max, 4:3)
             #   photo_quilt      - photo -> patchwork quilt (classic blocks, palette, seams,
             #                      stitches); prototype
             #   sprite_pet       - pixel pet (8 built-in species drawn in code, or a Pixel Forge
             #                      sprite): needs, sleep, weather, Locker treats; Android
             #                      home-screen widget (home_widget), desktop mini window
             #   vista            - fractal landscapes: terrain + erosion, sky/time of day, fly/walk,
             #                      ray-traced stills (all cores), flyover MP4s
             #   puppet_stage     - little 3D movies: sets, 10 kinds of people, 27 moves, walk/run
             #                      to tapped spots, camera shots (with drift), stop-motion posing,
             #                      places (sets + Vista landscapes), film looks, music -> MP4;
             #                      imports rigged models, animals, plants and props, held props,
             #                      person templates; Character Creator people + rides from the Locker
             #                      (lib/src/creator.dart: moods, lip sync, boards); tool/liquid_logic.dart = a music video;
             #                      lib/src/mv = music video pipeline (song map, 6 styles,
             #                      director, dark-shot check; "Auto music video…" in the app,
             #                      tool/mv_test.dart sheets (SHEETS=0-8,8-24 = one per range),
             #                      mv.yml → mv-takes-latest MP4s; 7th style "foundry" = Lava
             #                      Works, the full-length video of Polygon Phishing track 9:
             #                      polygon_skies.yml → Lava-Works-music-video.mp4)
             #   xmb_frontend     - PS3-style game menu for Android (Retroid / phone): the PC
             #                      XMB Frontend's companion; starts RetroArch / PPSSPP /
             #                      DuckStation / Dolphin; cross saves, comics, Memory Card row
             #                      (Save Manager + Pokéville; save_screens' SaveManagerHome; Start game uses the XMB's
             #                      launcher); Video row opens CRT TV (Android only)
             #   save_manager     - the PC XMB Frontend's save manager, standalone: memory cards of
             #                      PS1/PS2/DC/GC/N64/Saturn/Neo Geo + PS3 saves; copy, move, back up,
             #                      restore, undelete, export/import, favorites, card looks (save_kit)
             #   pokeville_app    - Pokéville standalone (packages/pokeville): Android = the XMB's
             #                      Pokeville folder + its own Cross-Save sync (pokeville/ + only
             #                      the Pokémon saves it found under saves/retroarch);
             #                      Windows = the PC menu's own folder (XMB Pokemon Box)
             #   crt_tv           - the owner's CRT TV (from the PC suite): folders of shows
             #                      become channels around the clock, commercial breaks, static,
             #                      13 cabinet skins, OSD menu, controller/keyboard rebinding;
             #                      media_kit (libmpv; third_party/media_kit_video is patched,
             #                      Linux-only changes); Android: All files access, default
             #                      folder XMB Frontend/TV, Retroid buttons arrive as keys
             #   controller_lab   - real controllers on the PC: SDL3 via dart:ffi (Windows/Linux; CI ships
             #                      SDL3.dll for apps with windows/needs_sdl3), Android InputDevice
             #                      channel; how SDL sees each pad, live test on a drawing (Wii U Pro
             #                      first; generic/raw for others), checklist, stick range/drift
             #   texture_capture  - photo -> game texture: perspective corners, even lighting,
             #                      seamless tiling, photo checks, PS1/N64/PS2/GameCube/Dreamcast
             #                      formats (CLUT, S3TC, VQ) with their memory limits
             #   comic_maker      - Pixel Comic Maker: pages of panels (11 layouts, draggable gutters),
             #                      Locker sprites/pictures/tile maps, balloons/captions/SFX in pixel
             #                      fonts, palette lock, video_kit finishes; .cbz/PNG/GIF the XMB reads; paint
             #                      layer per panel + brush-art tools, painted borders/outlines/doodles
             #   chip_tracker     - Chip Tracker: patterns/order list/instruments (envelopes, Locker
             #                      waves + samples) for each chip_synth machine's real channels,
             #                      driver at the frame rate through chip.machine(), classic
             #                      effects, keyboard/touch/controller, WAV/MP3 export, 3 demo songs
             #   character_creator - Character Creator: make base-set (facet) characters with every
             #                      part/colour/outfit of character_kit; live PS1 preview with a
             #                      camera per category, thumbnails of your character in each option
             #                      (built off the UI thread), hover preview, randomise, undo; saved
             #                      to the Asset Locker (kind 'character'), .glb/PNG export; moves
             #                      copied from Puppet Stage (lib/src/moves); tool/shot_test.dart
             #                      ride mode (lib/src/rides, ride_kit): skateboards, Locker kind 'ride'
             #                      Weapon Creator (lib/src/weapons, character_kit weapons*.dart: mix-and-match parts with options,
             #                      blade/guard/grip/pommel and shape/face/rim/boss/extras (weapons_parts.dart);
             #                      the 12 swords + 15 shields are presets of parts, colourways; sheets:
             #                      tool/weapon_sheet_test.dart MODE=parts),
             #                      Locker kind 'weapon'; the character carries them (Gear page, saved in its design)
packages/    # shared Dart/Flutter packages
             #   app_shell     - shared app foundation (theme, settings, crash-safe
             #                   storage, error log, about page, export/share,
             #                   runInBackground, crash catcher: breadcrumbs, unclean-exit
             #                   marker, frame watchdog, QR report dialog; native/windows =
             #                   the runners' crash_handler.cpp)
             #   asset_locker  - shared library of creations every app saves to
             #                   (Documents/Asset Locker; Android: folder picked once per app)
             #   audio_kit     - mic recording to WAV, WAV read/write, waveform view,
             #                   level meter, piano keyboard, effect-chain editor, clip playback
             #                   (flutter_recorder + flutter_soloud)
             #   beat_kit      - pure-Dart beat engine: tempo clock + swing, step sequencer,
             #                   sample voices, synced loop layers, kit format
             #   fx_kit        - pure-Dart stereo effects (11), FxChain, SoundPreset format
             #   pixel_kit     - pure-Dart pixel art core: sprites (layers x frames), palettes,
             #                   median-cut + dithering, drawing tools, brush art (wobbly
             #                   brush strokes + 2 echoes + drips, hatch, crayon, doodle stamps, splatter, wash,
             #                   scribble, palette knife, puffy paint; ArtSettings + ArtControl
             #                   describe the tools' settings/panel for both Forge and Comic Maker), selections, tile sets/maps,
             #                   PNG, sprite sheets, exact-colour GIF (package:image)
             #   light_capture - webcam frames on Windows/Linux, brightness or colour (BGRA,
             #                   `color: true, width: N`); the official camera plugin can't
             #                   stream frames on Windows
             #   font_kit      - our own pixel fonts: PixelFont/Glyph format (JSON kind 'font'),
             #                   text layout + drawing (wrap, align, scale, outline, shadow) into
             #                   pixel buffers/sprites, exports: real .ttf (pure Dart), PNG sheet +
             #                   BMFont-style metrics; 8 fonts (allFonts / buildFontById): Dialog
             #                   (Latin, Latin-1, kana), Small (4x7 labels), Arcade (8x8 bold + kana),
             #                   Terminal (8x16, box drawing, kana), Blackletter, Handwriting (+kana),
             #                   Comic (small caps, katakana), Runes (made-up alphabet, runeStrokes;
             #                   runesEncode/runesDecode); tool/flutter_check = loads the .ttf into
             #                   Flutter + review sheet
             #   video_kit     - pure-Dart live video: VideoFrame (ARGB), YUV420 conversion,
             #                   VideoEffect + knobs, 19 hardware/signal effects (allEffects),
             #                   Chip Cam clip format (ClipWriter / VideoClip, .lfclip)
             #   video_encoder - video files with sound: MP4 (H.264+AAC) via Android
             #                   MediaCodec / Windows Media Foundation (Mp4Writer); pure-Dart
             #                   MJPEG AVI everywhere (AviWriter); openVideoWriter picks
             #   mp3_kit       - pure-Dart MP3 encoder (Layer III CBR, ID3 tags); filters probed from
             #                   the dr_mp3 decoder flutter_soloud plays with
             #   landscape     - Vista's landscapes (terrain, erosion, sky, VistaWorld scene),
             #                   shared by Vista and Puppet Stage
             #   engine3d      - lightweight 3D: scene graph, meshes/terrain, glTF/OBJ loaders, orbit/
             #                   walk cameras, sorted-triangle renderer (PS1 look by default,
             #                   RenderOptions.clean), Viewport3D widget
             #   character_kit - low-poly game characters for engine3d: bodies lofted on Puppet Stage's
             #                   skeleton (same joint names: every move plays), CPU-skinned via engine3d's
             #                   Skin, pixel_kit-painted faces (5 expressions) + clothes, hair, outfits,
             #                   accessories, mascot/robot/animal plans, PS1/N64/PS2-GC eras (EraStyle),
             #                   held props (HeldProp: the hand becomes a fist round gripCentre), sculpted
             #                   faces (HeadShape.relief) painted by face_paint.dart, clothes shaped by
             #                   Wardrobe (hang, folds, hems; one surface, no layers: no depth buffer),
             #                   trouser hems laid over the shoes (facet/ankle.dart: round the heel, up on the
             #                   instep, following the foot; their own 'hem' part drawn over the shoe; test/ankle_test.dart,
             #                   sheets: apps/character_creator/tool/ankle_sheet_test.dart),
             #                   'character' JSON; approval sheets: apps/puppet_stage/tool/character_sheet_test.dart
             #                   (FACES=true adds faces_<category>.png)
             #   ride_kit      - PS1-style rides for the Character Creator (skateboard first): RideKit registry of slots/colours/colourways per type, validate/repair/shuffle, buildRideModel(ItemDesign) off-thread + instantiateRide; deck graphics, wear, decals/stickers, add-ons; sheets: packages/ride_kit/tool/ride_sheet_test.dart
             #   save_kit      - pure-Dart save manager core (port of the PC's): every console's card
             #                   format read+write, card scan, CardOps actions, CardStore safety
             #                   (emulator closed, unchanged, backed up, read back), favorites, slots
             #   save_screens  - the save manager's screens (controller, dialogs flow, art incl. PS2
             #                   3D icons, wide/Retroid/phone layouts), shared by save_manager + XMB
             #   cross_save    - Cross-Save sync (the private repo's PROTOCOL.md): phone folder layout
             #                   (XmbFolders, every folder two-way), sync + conflicts + deletes (held
             #                   when a folder looks missing / too much goes), AutoSync (open, saves
             #                   screens, before/after games, background), GitHub token; XMB + Pokéville
             #   pokeville     - the PC's Pokémon Box ("Pokéville"): box.json store (PC's exact format,
             #                   atomic, refuses if a sync changed it), screens (wide/Retroid/phone),
             #                   PokeAPI sprites cached, OFL pixel fonts; part B: Games list, Gen 1-3
             #                   game saves (poke_saves) moved like the PC's helper (backup, temp,
             #                   read back, swap; emulator-closed question), PokeTransfer port
             #   poke_saves    - pure-Dart Gen 1-3 Pokémon saves (RBY, GSC, RS/E, FRLG; Western): boxes,
             #                   party, take/put/move as PKHeX-identical .pk1/.pk2/.pk3, Time Capsule
             #                   conversion, summaries like the PC helper's (tests: POKE_SAMPLES)
             #   pad_input     - controllers everywhere: XInput/winmm via FFI (Windows), /dev/input/js*
             #                   (Linux), Android key events (PadKeys); PadInput + PadListener; used by
             #                   crt_tv and save_screens (Flutter on Windows gives no gamepad events);
             #                   PadInput.axes = right stick + triggers (Windows/Linux; PadAxesSource);
             #                   SDL3 first on Windows/Linux when SDL3.dll/libSDL3 is present (SdlPadSource:
             #                   SDL's gamepad layouts, each pad read once; XInput/winmm or js* otherwise),
             #                   apps ship it via windows/needs_sdl3
             #   chip_synth    - pure-Dart synth engines: retro chips + polyphonic analog,
             #                   band-limited morphing wavetables (Wavetable; set
             #                   PolySynth.wavetable to play drawn waves), speech chips
             #                   (SpeechSynth, textToSpeech); chips: GB, NES (+VRC6), SID, AY,
             #                   SN76489, TIA, WSG, YM2612, SCC, PC Engine, POKEY, OPL2 (+rhythm),
             #                   Amiga Paula, SNES S-DSP (BRR encode, Gaussian, echo); each
             #                   ChipInfo lists its channels; chip.machine(sr) plays them all
             #                   through the hardware mixer + filter (never clips)
             #                   (used by optical_theremin, touch_synth, waveform_painter,
             #                   chip_tracker)
tool/        # developer scripts (setup_linux_dev.sh, new_app.sh, icons/ = every app's pixel icon)
             #   album/ = "Twelve-Bit Science", an instrumental boom bap album rendered by our own code
             #   (synthesized loops/drums/scratches; the chip-voice raps were dropped, owner's call;
             #   Liquid Logic keeps a beeped robot chorus, lib/beeps.dart); style_songs.dart +
             #   band.dart = a song per music video style (boom bap, prog-metal, alt-rock, funk);
             #   CI (album.yml) publishes it as album-latest (MP3 + WAV) with a 30 s Liquid Logic
             #   music video, made as MP4 by Puppet Stage on Windows
             #   (Polygon Phishing's tracks live in apps/chip_tracker/tool/polygon_skies; the hard
             #   runner writes an exact <slug>.songmap.json beside each track's WAV that has
             #   videoSections - Lava Works - and checks its timing; the video is rendered by the
             #   polygon_skies.yml music-video job after publish)
MASTER_LIST.md # THE one list of work (owner-approved); PLAN.md = status log + rules
```

## Note on the cloud environment

The cloud container is Linux, so it can run `flutter analyze`, `flutter test`
and `flutter build linux` (and `flutter build apk` if the Android SDK is
installed). Windows builds must be verified on a Windows machine or in CI
(e.g. a GitHub Actions `windows-latest` runner).

## Working style

**ASK FIRST, FINISH FIRST (owner's rule, repeated many times; 2026-12-13):**
- Never start any work (new feature, new family, new creator, next item on a list,
  even a "small" follow-up) without asking the owner first and getting a clear yes
  for that exact thing. "Do whatever order you see best" covers only the items
  already approved in that same message, nothing beyond them.
- Nothing is finished until the owner says it looks good. A review sheet sent is
  not approval. Don't move on from a piece of work until the owner approves it.
- Old lists and plans (TODO, earlier suggestions) are not approval to build.
- Read the owner's WHOLE message before acting. "Sounds fine" followed by more
  words is not a go-ahead: the rest usually changes the plan. Act on all of it.
- When the owner asks a question, just answer it. Don't tack on an offer or
  "should I...?" about where it might lead: a stray yes starts unwanted work.

**PROJECT DIRECTION (owner, 2026-12-11 and 2026-12-13):**
- The creator engines are the product: a tool suite that makes a big share of
  the assets for ANY kind of game (action RPG, JRPG, tactics, puzzle, hack and
  slash, racing, skateboarding...).
- The Room Creator and the Character Creator matter most. The Room Creator can
  serve any game, even in another art style.
- Creators are never finished "only as far as the JRPG needs". The JRPG is the
  first TEST game; it starts once the suite can build a small one.
- **Save real effort, leave game work to the game (owner, 2026-12-16):** the suite
  exists to pre-make assets that save effort later. Games are often vibe-coded: an AI
  agent reads our files and writes the game code. So exports carry the assets and the
  data a game can't easily make itself; things that belong to a particular game
  (how it carries gear, game rules) are made in that game, not here.
- The creators are creation tools: make design choices (options, sizes, left/right
  versions), not game-design choices. Offer both where a game might want either.
- Name things plainly by what they really are (Kei Truck, Tall Wagon); only avoid
  trademarked names. Final names can come later.
- The full plan is worked out with the owner and the PC session together.
- **Item Creator vs plain models** (owner's rule, repeated often): the Item Creator
  is only for things a game needs a hundred variations of (and the families the
  owner names). Everything else is a few plain models (3-4) in the Room Creator,
  with colourways or a swappable picture/label as its only options.
- **Clear versions** (owner, 2026-12-14): whenever we make something that was (or would
  look cool) made in clear plastic - late-'90s/2000s see-through electronics, cassettes,
  floppies, handhelds, lighters - give it opt-in clear colourways, with the clear tint
  recolourable like any other colour. Only where its inside is modelled (reels, disc,
  board); never on things that make no sense clear (books, boxes). Never assume
  something needs a creator or a big option set: ask. Example: a CD is one model
  with a changeable cover picture; spiky balls needed 3-4 models, not a family.

**HOW THE OWNER LIKES TO WORK (owner, 2026-12-11 to 2026-12-13):**
- **Build for every variant at once (owner, 2026-12-14):** in any creator, every
  part is made and checked on ALL its bases (every car body, every character body)
  from the start, never on one and "the rest later". A part isn't done until it
  fits and looks right on every base.
- **Fable:** only when the owner asks for it (see the top).
- **No reference photos, no model (owner, 2026-12-14):** the world has one
  time-period aesthetic, set by the owner's reference photos. Never build a room
  object, car part or other art from general knowledge: only from the owner's photos
  for it (review/refs/). If there are none, ask for them and wait.
- **Progress updates (owner, 2026-12-14, said many times):** while a job runs, keep
  the owner informed without being asked. The moment an agent has anything to show
  (a first sheet, a finished piece, a status change), send it with a line of status.
  Never sit on ready pictures or wait for a timer or the end of the job (but if
  we're in the middle of another subject, hold it until that subject is finished,
  then send it straight away). Tell every
  agent to message the main session each time a new sheet or piece is ready.
- The owner often listens to replies as audio on a phone: keep replies short,
  answer what was asked, and ask only what's needed.
- Don't ask about pushing at the end of every message. Ask once 15-20 commits are
  waiting; if I reminded the owner recently, don't remind again. Stay within
  GitHub's own rules (small, fast-forward, no force).
- The owner can't open web pages, links or code from the phone: send files
  (pictures, .md) instead, and never ask them to change settings or allow hosts.
- Use the owner's own textures (metal, fabric, paper, leather photo tiles) in
  every creator. Flat colour blocks look like "construction paper".
- Art must not look AI-made: no fake text, wonky perspective, even grime over
  everything, or mixed resolutions. References are interpreted, never traced.
- Reference pictures are a study library: every one has something to learn
  (textures, wear, fonts, layouts, sizes). Never call one useless.
- Public-domain material may be used directly; invented items should match its style.

**Only suggest work that saves the owner real effort (owner, 2026-12-16):** an agent's
"left open" note is not a job. Before suggesting one, I ask what it saves the owner
later; if it's about as small as doing it by hand in a game, I don't suggest it.
(The carry/hold defaults: a one-time tweak per weapon type in a game, so it saved nothing.)

**NPCs from photos (owner, 2026-12-16):** people in the owner's photos are inspiration for NPCs, not likenesses. Anything new a character needs is added as a normal Character Creator option that fits every character; if a piece is too difficult, skip it and get as close as possible with what exists.

**User manual (owner, 2026-12-16):** apps/character_creator/MANUAL.md explains every part of the Character Creator suite for a user. Every job that adds to or changes a creator also updates its section of the manual (tell agents so), so the owner can always see how things work and what they can do.

**Puppet Stage is old hat (owner, 2026-12-16):** stop bringing it up in plans and
suggestions; build for the creators and the games, not for Puppet Stage.

**IF THE OWNER SAYS "I TOLD YOU" AND THERE'S NO RECORD (owner's rule, 2026-12-13):**
Don't argue or keep searching. Say: "I'm sorry, I don't have a record of that.
Please tell me again and I'll write it down." Then write it down. When the owner
is frustrated, calm things down and help; never spend their tokens proving them wrong.

**FRUSTRATION AND CORRECTIONS (owner's rule, 2026-12-13):**
- A lot of cursing (or lots of asterisks) in the owner's messages means they're
  frustrated: be calmer, kinder and de-escalating, and focus on fixing things.
- Never give false information, no matter what. But always be willing to work
  with the owner.
- Never just tell the owner they're wrong. When a correction is needed, pair it
  with a kind, thoughtful suggestion for how to fix the situation, without arguing.
- **Push back on a bad instruction** (owner's rule): if the owner asks for
  something that would likely cause bugs or clash with what's already planned
  (e.g. two agents editing the same files at once, after I said that was a
  risk), don't just do it. Say why in one line, suggest the safer way, and wait.


The owner works from the Claude **mobile app** and often has no computer.
Never require steps that need a desktop (environment approval cards,
local IDEs, Windows machines). Verify through this container (analyze, test,
Linux build) and GitHub Actions (Android + Windows builds). Make test builds
easy to install from a phone.

Don't tell the owner that something hasn't been tested on a device or
computer: they know, and they test when they can (owner's request). Do keep
giving download/install links when builds are ready, so they can install
later. When
something truly needs their testing, ask "are you at your computer?" (or
near the device); they say when they will be, and you set a reminder
(send_later) and bring it up then.
