# Poster lessons

The owner, 2026-12-17: the ad posters are background art kept as a file
of assets to pull from, not things to redo. So instead of polish rounds,
the mistakes found on the sets (the six vape ads, the six magic-wand
ads and the eleven food ads, all now **Ready-made** in the Poster
maker) are written down here, each with what to do instead the next
time a poster is made.

## Mistakes and what to do instead

1. **Plain posters** (Fruitwave Carts, Polar Circuit: wands in a row on a
   pale counter, little else).
   Instead: every poster gets one strong idea besides the product: a
   person, an effect, a pattern, a splash, packaging. A row of products on
   a plain ground needs a bold ground (a pattern, a deep colour) or a
   bigger hero product to carry it.

2. **Hard-to-read lettering** (Tapioca Cloud's handwriting brand, Dragon
   Draw's first blackletter brand in capitals).
   Instead: script and gothic faces only for short words typed in mixed
   case (Hexhale works, Dragon Draw did not); long or all-capital brands go
   in Comic or Arcade. Look at the brand at sheet size (a third of the
   poster) before calling it done: if a letter has to be guessed, change
   the font.

3. **A hand at the poster edge** (Velvet Haze: the wand hand cut by the
   left edge; Mana Mist's first draft too).
   Instead: check where the arms and the held product end up, not only
   the body; keep every hand and product at least a hand's width inside
   the edge. The studio ad now stands the person further in behind three
   or four wands; Velvet Haze was left as it was.

4. **Blobby clouds** (the vector vapour clouds, the dark spell's impact
   at its first frame).
   Instead: use the Effects library's real smoke and spells (they have
   rims, flames, shards, sparks) and pick the frame where the shape reads
   (Dark: the shards flying, not the ball before them). A drawn cloud
   needs light and shade and a broken edge, never a pile of soft circles.

5. **A cloud covering the caster** (Mana Mist, first draft: the person
   behind the wands, the cloud over the face).
   Instead: a face is never covered, by a product, a cloud or lettering.
   Place the figure first, then send the effect away from the face, over
   empty space.

6. **A too-pale effect** (Frostbite: a pale ice burst behind a pale wand
   on a pale-blue ground).
   Instead: an effect needs contrast with what is behind it: a light
   effect on a deep ground, or a dark rim round it, or its glow. Check the
   effect against the ground colour, not only on the dark preview.

7. **Comic's "!" reads as "I"**.
   Instead: no exclamation marks in Comic lettering (badges and slogans
   do without), or set that word in another font.

8. **Arcade's S reads as 8**.
   Instead: brands with an S go in another font (Comic reads well big);
   Arcade only for words without S (Zappo, Volt Puff).

9. **Kana that read as other kana** (the food ads, 2026-12-17: カラアゲ
   came out as カラアデ, ビール as ビーハ, ザルソバ as ザハンバ).
   Comic's, Dialog's and Handwriting's ゲ reads as デ; every pixel font's
   ル reads as ハ; Terminal's ク reads as ウ; Handwriting's モ looks like
   hiragana も.
   Instead: look at each kana word big before using it. The food layouts
   pick a font that draws the word well (poster_food.dart's `_misread`),
   but a word with ル reads badly in all of them: choose another real
   word (フライドチキン for カラアゲ, モリソバ for ザルソバ, ドリンクセット
   for ビールセット). The fonts have no kanji: dishes go in katakana.

10. **Comic's 8 reads as 0** (¥480 read as ¥400, ¥1,080 as ¥1,000).
    Instead: prices and numbers in Dialog (bold), never Comic or Arcade
    (Arcade has no ¥ at all).

11. **Letters and their edge in one colour** (Bacon Egg Burger's first
    title: dark letters with a dark edge on a light ground, EGG read as
    EOO).
    Instead: an outline must differ from the letters (white round dark
    letters on a light ground), and bold fonts need less weight when
    outlined.

12. **A foot so full it pushed text off the poster** (the burst ad's
    small print under the set line; the set card's slogan over the
    English name).
    Instead: give each line a height it may not pass (cap the dot size
    by height, not only by width), and check the last small line is
    inside the edge.

13. **Text over the side dish** (Tendon's kana over the miso soup's
    ring).
    Instead: cap the big kana's height so it ends above whatever sits
    beside the dish.

## Checks before a poster is called done

- Read every word at sheet size; nothing to guess.
- No hand, product or face cut by an edge or covered.
- The effect or cloud stands out from its ground.
- The poster has one idea besides the product.
- Every kana word read big, letter by letter; every price read at sheet
  size (no 8 that looks like 0).
