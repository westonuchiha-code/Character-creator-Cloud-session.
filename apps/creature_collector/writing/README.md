# The demo's writing: drafts

Owner, 2027-01-02: "all the descriptions and dialogue and stuff is pretty bad so
we're going to have to rewrite all that stuff". These are drafts to choose
from. **Nothing here is in the demo**: the demo keeps its placeholder words in
`lib/` until the owner picks.

| | |
|---|---|
| `WRITING.md` | For the owner: three voices on the same five moments, then name ideas. |
| `warm.md`, `eerie.md` | The two full drafts, made readable (written by `tool/render.py`). |
| `data/warm/`, `data/eerie/` | The two full drafts as data. These are the drafts. |
| `data/current/` | The demo's own placeholder words in the same shape (written by `tool/extract.py`; never edited by hand). |
| `tool/check.py` | Checks a draft: every key, every speaker, and that each page fits its box. |

## The data files

Each draft folder has the same files with the same keys:

- `words.json`: everything said, by the name of its constant in
  `lib/src/world/words.dart` (`intro`, `momsCall`, `offer`...). A list is said
  page by page; a draft has the same number of pages and the same speaker
  before each colon. `townsfolk` is `{id: {name, says}}`, `wardenWords` is
  `{id: {name, before, beaten, after}}`, as in the demo.
- `things.json`: `{place: {thing: [pages]}}`, as `things` in
  `lib/src/world/things.dart`.
- `items.json`, `moves.json`, `monsters.json`: `{id: {name, about}}` for
  `items` (`battle/team.dart`), `moves` (`battle/moves.dart`; `charges` too
  where a move has it) and `kinds` (`battle/monsters.dart`).
- `life.json` (more than the demo says now; nothing in the demo reads it yet):
  - `people`: `{id: {name, start, partner, parcel, journal, night, again}}`:
    what one says before you have a monster (`!story.offered`), once you have
    one, while you carry the parcel (`story.parcel`), after the Journal
    (`story.journal`), at night (`Clock.partOf`), and when talked to a second
    time running. A missing one falls back to the one before it, then to
    `townsfolk` in `words.json`. `professor`, `mom` (the phone, looked at
    again) and `sister` are there too.
  - `healing house`, `shop`: what the attendant and the clerk say each time: a
    list of several to take one from.
  - `signs`, `books`, `tv` (by the time of day), `notes`: more for things that
    are looked at, by place and by the thing's own name; several to take one
    from where there is a list of lists.

## Putting a draft in the demo

The demo's words are Dart constants, so a picked draft is written into them:
each key is the constant's (or the row's) name, so it is a plain replacement,
`about`/`name` for a row of `items`, `moves` and `kinds`. A game that would
rather read them when it starts can load the five files as they are: every
blank (`{you}`, `{rival}`, `{mine}`, `{theirs}`, `{it}`, `{wild}`, `{out}`,
`{much}`, `{where}`) is filled in as the demo fills it in now.

The three things a monster is caught with are named "Catcher", "Better
Catcher", "Best Catcher" in the drafts: stand-ins, since what it is has not
been settled (not a ball). No draft names or describes it anywhere else.

## Checking

    python3 writing/tool/extract.py            # after the demo's words change
    python3 writing/tool/check.py writing/data/warm
    python3 writing/tool/render.py writing/data/warm "The demo in the warm voice"

The checker lays every page out with the Dialog font's own letter widths
(`packages/font_kit`) in the text box's 280 dots (`lib/src/game/hud.dart`):
three rows when walking about, two in a fight and for an item or a move,
with the longest names put in the blanks. It leaves kerning out, so it is a
little stricter than the game. It was not run in the game itself.
