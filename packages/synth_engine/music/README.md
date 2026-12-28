# The sheet music library

Old music that nobody owns any more, played by our own sounds. Only the notes
come from outside: every recording made here is ours, and no one else's
recording is in it.

- `scores/`: the notes as they were printed (`synth-score/1`). Each one says
  which edition it is from, where the file was found and why it is free.
- `tunes/`: how they are played (`synth-tune/1`): which bars, how fast, which
  sound plays what, and the drums we added.
- `sounds/`: sounds made for the tunes. They work anywhere a sound does.

| tune | made from | free because |
|---|---|---|
| `haul_away_joe` | Haul Away, Joe, a sea shanty in R. R. Terry's *The Shanty Book, Part I*, London 1921 (Project Gutenberg 20774) | printed in 1921 |
| `queen_of_sheba` | Handel, *The Arrival of the Queen of Sheba*, 1748 (Project Gutenberg 30156) | Handel died in 1759; the file is marked public domain in the USA |
| `beethoven_quartet_4` | Beethoven, String Quartet no. 4 in C minor, first movement, about 1800 (Project Gutenberg 12695) | Beethoven died in 1827; the file is marked public domain in the USA |
| `johnny_come_down_to_hilo` | Johnny Come Down to Hilo, a shanty of Black American origin, in the same 1921 book (20774) | printed in 1921 |
| `lowlands` | Lowlands, a shanty from the cotton ports of the American South, in the same 1921 book (20774) | printed in 1921 |
| `beethoven_hymn` | Beethoven, String Quartet no. 15 in A minor, start of the slow movement, 1825 (Project Gutenberg 13153) | Beethoven died in 1827; the file is marked public domain in the USA |

Play one, from this package's folder:

    dart run synth_engine:score music/tunes/haul_away_joe.tune.json --out joe.wav

In the Modern Synth app they are under Menu > Old music, played by this
instrument.

The WAVs stay out of git: they can always be made again.

## Adding a piece

1. **Is it free?** In the USA, music printed in 1930 or earlier is (from 1
   January 2027, 1931 or earlier). A new arrangement of an old piece is not,
   and neither is a recording. The note file must be free too: look for its
   own terms. If they are missing or say "not for commercial use", leave it.
2. Read it in. It won't do it without the source and the reason:

       dart run synth_engine:score --read piece.mid --out music/scores/piece.score.json \
           --name "..." --composer "..." --source "..." --free "..."

3. Write the tune. `GUIDE.md`, "Sheet music", has all it can hold.
