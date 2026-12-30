# Thursday Group (working title): the script

A script only. Nothing is built until the owner has read it and likes it.
Everybody in it is made up.

1. [The pitch](#1-the-pitch)
2. [Who is in the circle](#2-who-is-in-the-circle)
3. [The script](#3-the-script)
4. [The choices and endings](#4-the-choices-and-endings)
5. [What we have, what is missing](#5-what-we-have-what-is-missing)
6. [What ChatGPT could make](#6-what-chatgpt-could-make)

---

## 1. The pitch

You sit in a circle of chairs, seeing through your own eyes. Five people take
turns telling you their worst night, and the camera cuts to each face as it
talks. A piano mover got stuck in an elevator. A bus driver chatted to a dead
passenger. Then a nurse describes a man somebody dumped outside her hospital.
The driver took off in a green car with one headlight.

That was your car.

Now it's your turn, and she's sitting next to you. Up and down picks an
answer, A says it, letting the bar run out says nothing. Confess, invent a
dead dog, or pass. They ask questions back and remember your answers. Three
endings. Only one tells you what he said about you.

---

## 2. Who is in the circle

Clockwise from your left. You are the sixth chair. You are never shown, so
you can be anyone.

| Who | One line | How the creator makes them |
|---|---|---|
| **Denise**, 66 | Runs the group. Puts vending machine cookies on a plate "so it counts". | Woman, head 13. Short afro in a grey of our own. Big diamond cardigan (Sea glass), loose khakis (Slate), platform clogs (Avocado). |
| **Ollie**, 38 | Moves pianos. Tells everything as a joke until it isn't one. | Man, head 31, Build and Belly up. Close crop, black. Boxy sports jersey (Sky and brick), carpenter jeans (Duck brown), work boots (Slate and orange). |
| **Gene**, 71 | Drove a city bus for 31 years. Still sits like he's driving it. | Man, head 34. Newsboy cap (Moss), a grey close crop under it. Buttoned knit vest over a tee (Brick), pleated trousers (Peacock), moccasins (Tan). |
| **Kit**, 23 | Only here to get a form signed. Has been here nine weeks. | Woman, head 15 (freckles). Short and choppy hair, Cherry. Raglan hoodie (Mint and brick), ripped wide jeans (Smoke), canvas high-tops (Mustard). |
| **Marisol**, 47 | Was a night nurse in an emergency room. Now she answers phones for a dentist. | Woman, head 8. Shoulder-length hair with a parted fringe, dark brown. Fitted roll-neck (Teal), straight jeans (Ecru), plain leather trainers (Cream and forest). |

Marisol is on your right, Denise on your left. The stories go Ollie, Gene,
Kit, Marisol, you.

**What the player knows, and when.** You start by reading one text message.
You learn the rest from Marisol's story, at the same moment as everyone else
in the room, except that you recognise it. Eleven months ago your friend
Danny fell off a porch roof at a party. You had been drinking. You drove him
to the emergency room, helped him to the doors, and drove off.

---

## 3. The script

**How to read it.** One row is one shot. *Face* is a mood picture
(`mood_<name>` in the character's file); `+` adds where the eyes look. While
someone talks their mouth plays the words' own mouth shapes over that face.
*Move* is a clip from `catalogue/moves.md`; nobody named in the row stays in
`benchIdle` or `benchListen`. **★** marks a beat that plays with the clip
written here but would be better with a seated move we don't have (section 5).
**[NAME]** is what you said your name was: Alex, Chris, or New.

Lines appear in a speech window with the speaker's name on a tag, a letter at
a time, with a voice blip for each letter. A goes to the next line.

### Scene 1. The phone

Black screen. Rain on a window (`place_rain_window_loop`). A bell
(`ui_notify`). A flip phone's screen fills the picture:

> **RUTH (DANNY'S MOM)**
> Alex, the headstone goes in Saturday at 10. I'd like you there. You were
> his best friend.

A closes the phone. A door opens (`world_door_open`).

### Scene 2. Sitting down

The room, from the doorway: strip lights, six chairs that don't match, a
whiteboard on a stand, a vending machine. Everybody looks round. The view walks
to the empty chair and sits (`body_sit`).

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Denise | Come in, come in. That one's yours. Don't lean back in it. | `contentment` | `benchTalk` | Your eyes, walking in |
| Ollie | I leaned back in it. | `embarrassment` | `benchIdle` | Ollie, chest up |
| Denise | I'm Denise. It's Thursday, it's seven, and those are cookies. They're from the vending machine, but I put them on a plate, so it counts. | `amusement` | `benchTalk` | Denise, chest up |
| Gene | It doesn't count. | `deadpan` | `benchIdle` | Gene, close |
| Denise | Gene. | `unimpressed` + eyes left | `benchIdle` | Denise, close |
| Denise | You say as much as you want. Nobody writes anything down. Nobody fixes anybody, we tried that, it was a terrible month. What do we call you? | `contentment` | `benchTalk` | Denise, close |

**CHOICE 1. Your name** (section 4). Then one of:

| You picked | Line | Face | Move | Camera |
|---|---|---|---|---|
| "Alex." | **Denise:** Alex. Good. Hi, Alex. | `contentment` | `benchListen` | Denise, close. Then a silent shot: **Marisol** looks up from the floor at you, `suspicious` |
| "Chris." | **Denise:** Chris. Good. Hi, Chris. | `contentment` | `benchListen` | Denise, close |
| *(nothing)* | **Denise:** That's fine. We'll call you New. | `contentment` | `benchListen` | Denise, close |
| *(nothing)* | **Ollie:** I was New for a month. | `pride` | `benchIdle` | Ollie, close |

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Denise | Ollie, go ahead, before you eat all of those. | `amusement` | `benchTalk` | Denise, with the plate in the shot |

### Scene 3. Ollie

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Ollie | Okay. So I move pianos. | `spirited` | `benchTalk` | Ollie, chest up |
| Ollie | Two years ago, August, it's me and a baby grand in a freight elevator, and it stops. Between four and five. | `spirited` | `benchTalk` | Ollie, chest up |
| Ollie | Nine hours. | `deadpan` | `benchIdle` | Ollie, close |
| Kit | With the piano. | `disbelief` | `benchListen` | Kit, close |
| Ollie | With the piano. I'm a big guy. It's a big piano. One of us had to be on top. | `amusement` | `benchTalk` | Ollie, chest up |
| Gene | Who was on top? | `curiosity` | `benchListen` | Gene, close |
| Ollie | We took turns, Gene. | `smug` | `benchIdle` | Ollie, close |
| *all* | *(they laugh)* | `laughter` | `benchLaugh` (Ollie, Denise); the rest `benchIdle` | The whole circle, from your chair. `voice_laugh_human` |
| Ollie | The fire department gets the door open, and the first thing the guy says is, "Is the piano okay?" | `joyTears` | `benchTalk` | Ollie, chest up |
| Ollie | But, uh. I had one bar on my phone. So I called my wife. And she laughed at me for about ten minutes. | `nostalgia` | `benchIdle` | Ollie, close, and it stays close |
| Ollie | And then she could hear I wasn't laughing. So she put the phone down next to the TV and turned it up. | `nostalgia` + eyes down | `benchIdle` | Close |
| Ollie | We watched a whole game show. I got four right. | `longing` | `benchIdle` | Close |
| Ollie | She died in March. It was quick. It was her heart. | `sadness` + eyes down | `benchIdle` ★ *hands between the knees* | Closer |
| Ollie | So now I carry refrigerators up the stairs. Because if I get stuck again, who do I call? | `nervousSmile` | `benchIdle` | Closer |
| *nobody* | *(three seconds of rain and strip light)* | Denise `sadness`, Kit `worry` + eyes down, Gene `sadness` | `benchListen` | A cut to each face, one second each |
| Gene | You can call me. | `resolve` | `benchListen` | Gene, close |
| Ollie | You go to bed at eight. | `joyTears` | `benchIdle` | Ollie, close |
| Gene | So get stuck early. | `deadpan` | `benchIdle` | Gene, close |

### Scene 4. Gene

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Denise | You want to go, Gene, since you're talking? | `tease` | `benchTalk` | Denise, chest up |
| Gene | I drove the 14. Thirty-one years. There was a fella who rode it every night in the winter, end to end. I never charged him. He slept in the back, where the heater is. | `nostalgia` | `benchTalk` | Gene, chest up |
| Gene | One night there's nobody else on. So I'm talking to him. I told him all about my knee. | `contentment` | `benchTalk` | Gene, chest up |
| Ollie | We know about the knee. | `amusement` | `benchListen` | Ollie, close |
| Gene | Everybody knows about the knee. | `annoyance` | `benchIdle` | Gene, close |
| Gene | We get to the end of the line and I say, "Last stop." Nothing. I say it again. Third time, I got smart with him. I said, "You want me to carry you?" | `amusement`, fading to `blankStare` on the last words | `benchTalk` | Gene, close |
| Gene | He'd been gone a while. They figured since about the river. | `blankStare` | `benchIdle` | Closer. Hold |
| Gene | That's two laps. I did two laps telling a dead man about my knee. | `guilt` + eyes down | `benchIdle` | Closer |
| Kit | What was his name? | `worry` | `benchListen` | Kit, close |
| Gene | See, that's it. That's the thing. Four winters. I never asked him. | `shame` | `benchIdle` ★ *takes his cap off, holds it* | Gene, very close |

### Scene 5. Kit

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Denise | Kit? You can pass. | `contentment` | `benchTalk` | Denise, chest up |
| Kit | You say that every week and then you look at me like that. | `unimpressed` | `benchIdle` ★ *arms crossed* | Kit, chest up |
| Kit | Fine. I was on nights at a gas station. This guy comes in with a hammer. Like from a kitchen drawer. It still had the price on it. | `deadpan` | `benchTalk` | Kit, chest up |
| Kit | And he goes, "Can I have the money, please." Please. So I gave him the money. | `disbelief` | `benchTalk` | Kit, chest up |
| Kit | And he says "Thank you," and I say, "Have a good night." | `embarrassment` | `benchIdle` | Kit, close |
| Ollie | *(a laugh gets out)* Sorry. Sorry. | `strainPucker` | `benchIdle` | Ollie, close. `voice_giggle_human` |
| Kit | No, it's funny. There's a video. My manager showed it at the Christmas party. | `nervousLaugh` | `benchIdle` | Kit, close |
| Kit | Everyone's crying laughing. And I'm watching my own hands on the video. They're doing this. | `blankStare` + eyes down | `benchIdle` ★ *holds up a shaking hand* | Kit, close |
| Kit | I didn't know they were doing that. | `hollowDread` | `benchIdle` | Kit, very close |
| Kit | So I can't do doors that go *ding* now. That's my whole thing. I'm scared of a ding. | `nervousSmile` | `benchIdle` | Kit, close |

The vending machine clunks and dings (`thing_microwave_real`, the bell at its end). Kit flinches: `startled`, one
second. She sees that you saw.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Kit | What? | `glower` | `benchIdle` | Kit, close, straight down the lens |

**CHOICE 2. Kit** (section 4). Then one of:

| You picked | Line | Face | Move | Camera |
|---|---|---|---|---|
| "I jumped too." | **Kit:** ...Okay. | `relief` | `benchIdle` | Kit, close. She keeps looking a second longer |
| "It's just a vending machine." | **Kit:** Wow. Thanks. Cured. | `contempt` | `benchIdle` | Kit, close |
| *(nothing)* | **Kit:** Yeah. That's what people do. | `sulk` + eyes right | `benchIdle` | Kit, close |

### Scene 6. Marisol

She is beside you, so this is the closest anyone gets. The rain is louder.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Denise | Marisol. You said maybe this week. | `hope` | `benchTalk` | Denise, chest up |
| Marisol | I said maybe. | `nervousSmile` | `benchIdle` | Marisol, chest up |
| Marisol | I did nineteen years in the ER. People think it's the blood. You get used to blood. I used to eat lunch. | `deadpan` | `benchTalk` | Marisol, chest up |
| Marisol | Last January, a Friday, ten after two. I'm outside, I'm not supposed to be smoking. And a car comes up the ramp too fast. | `thinking` + eyes down | `benchTalk` | Marisol, close |
| Marisol | Somebody gets a guy out, sits him down against the doors. Gently. I remember that. And I'm walking over, and they look right at me. | `thinking` | `benchTalk` | Marisol, close |
| Marisol | And they get back in and go. | `anger` | `benchIdle` | Marisol, closer |
| Kit | They just left him? | `aghast` | `benchListen` | Kit, close |
| Marisol | Green car. One headlight. | `glower` | `benchIdle` | Very close. The rain stops dead |

Black. White letters, no voice, one line for each press of A:

> That was your car.
>
> You fixed the headlight in February.

Back to the room. The rain comes back.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Marisol | He'd come off a porch roof. Broken rib, and the rib was in his lung. He was twenty-nine. He talked to me till almost four. | `sadness` | `benchIdle` | Marisol, close, from your chair |
| Ollie | What'd he say? | `worry` | `benchListen` | Ollie, close |
| Marisol | He said something about the driver. | `longing` | `benchIdle` | Marisol, close |
| Marisol | I'm keeping that. It's not for the group. It's for them. | `resolve` | `benchIdle` | Marisol, close |
| Marisol | I look at headlights now. Every night, driving home. Eleven months. I'm forty-seven years old and I'm chasing a headlight. | `exhaustion` | `benchTalk` | Marisol, close |
| Denise | Thank you, Marisol. | `sadness` | `benchListen` | Denise, close |

If you said your name was **Alex**, one more silent shot: Marisol, eyes down,
then left, at you. `suspicious`. Two seconds.

### Scene 7. Your turn

One slow turn of the view round the circle, left to right. Every face is
looking at you: Denise `hope`, Ollie `contentment`, Gene `curiosity`, Kit
(`curiosity` if you said you jumped, `unimpressed` if not), Marisol
`exhaustion`.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Denise | So. [NAME]. You don't have to. | `contentment` | `benchTalk` | Denise, close |

**CHOICE 3. Your turn.** It goes to 7A, 7B or 7C.

#### 7A. "I drove a friend to the ER."

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| You | I drove a friend to the ER. Last winter. I'd had five beers. I got him to the doors. | | | Marisol, close. She is not looking at you yet |
| You | I didn't go in. | | | Marisol's eyes come up: `shock` |
| Ollie | Oh, no. | `aghast` | `benchIdle` | Ollie, close |
| Marisol | What color was the car? | `blankStare` | `benchIdle` | Marisol, very close |

**CHOICE 4. The car.** "Green." goes to **ending 1**. "I don't remember.", or
nothing:

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Marisol | You don't remember. | `contempt` | `benchIdle` | Marisol, very close |
| Marisol | Okay. | `drained` + eyes down | `benchIdle` | The same shot. Hold two seconds. Go to **ending 3** |

#### 7B. "My dog died."

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| You | My dog died. | | | The whole circle |
| Ollie | Oh, *buddy*. | `crying` | `benchIdle` | Ollie, close. He means it |
| Gene | How old? | `sadness` | `benchListen` | Gene, close |
| You | Thirteen. | | | Gene, close |
| Gene | That's a good long dog. What was his name? | `contentment` | `benchTalk` | Gene, close |

**CHOICE 5. The dog's name.**

| You picked | Line | Face | Move | Camera |
|---|---|---|---|---|
| "Rex." | **Gene:** Rex. That's a real dog's name. | `contentment` | `benchListen` | Gene, close. Go to **ending 2** |
| *(nothing)* | **Kit:** You forgot your dog's name? | `suspicious` | `benchIdle` | Kit, close |
| *(nothing)* | **Denise:** Kit. People go blank. | `annoyance` | `benchIdle` | Denise, close. Go to **ending 2** |
| "Danny." | *(nobody speaks)* | Marisol: `blankStare`, then `shock` | `benchIdle` | Marisol, very close. Three seconds |
| "Danny." | **Marisol:** That's not a dog. | `glower` | `benchIdle` | The same shot |
| "Danny." | **Marisol:** What color was the car? | `glower` | `benchIdle` | The same shot. Go to **choice 4** |

#### 7C. Pass, or nothing

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Denise | That's allowed. | `contentment` | `benchListen` | Denise, close |
| Gene | I passed for six weeks. | `pride` | `benchIdle` | Gene, close |
| Kit | He talked about his knee for six weeks. | `tease` | `benchIdle` | Kit, close. Go to **ending 3** |

### Ending 1. Parking the car

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| You | Green. | | | Marisol, very close |
| Marisol | *(nothing. She breathes out)* | `shocked`, then `joyTears`, then `anger`, a second each | `benchIdle` | Very close. `voice_sigh_human` |

By the name you gave:

| Name | Marisol's line | Face |
|---|---|---|
| Alex | He told me your name. When you sat down and said it, I thought, there's a lot of Alexes. | `disbelief` |
| Chris | It's not Chris. He told me your name. It's Alex. | `glower` |
| New | He told me your name. It's Alex. | `resolve` |

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Marisol | I have been so angry at you. I had a whole speech. I practiced it in the shower. | `frustration` | `benchTalk` | Marisol, close |
| Ollie | Do you want us to go? | `anxiety` | `benchIdle` | Ollie, close |
| Marisol | Sit down, Ollie. | `annoyance` | `benchIdle` | Marisol, close |
| Marisol | I asked him who brought him in. And he wasn't mad. He said, "That's Alex. Alex is just parking the car." | `nostalgia` | `benchTalk` | Marisol, very close |
| Marisol | Every time the doors opened he looked. He said, "Give it a minute. Alex can't park." | `joyTears` | `benchIdle` | Marisol, very close |
| Marisol | I went out and checked the lot. Twice. | `crying` | `benchIdle` | Marisol, very close. `voice_sob_human`, once, small |
| Gene | Where'd you go? | `sadness` | `benchListen` | Gene, close |
| You | Around the block. Then around again. Then home. | | | Gene, close. He nods (`benchListen`). He knows about laps |
| Denise | *(she holds out the plate)* | `sadness` | `benchIdle` ★ *reaches out with the plate* | The plate comes into your view |
| Marisol | These are awful. | `joyTears` | `benchIdle` | Marisol, close. `voice_munch_human` |
| Denise | It's the plate that counts. | `contentment` | `benchIdle` | Denise, close |

The phone's screen again: Ruth's message. You type, one letter for each press
of A, whatever you press: **I'll be there.** The view comes up from the phone.
Marisol has read it over your shoulder.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Marisol | What time Saturday? | `resolve` | `benchListen` | Marisol, close. Cut to black on her face |

### Ending 2. Good dog

Everyone is kind to you, and it is horrible. They stand up (`benchUp`), and
the view stands with them.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Ollie | I had a beagle. I still can't walk past the leash. You call me, okay? Any time. | `love` | `handToHeart` | Ollie, close, looking down at you |
| Gene | Eight at the latest. | `deadpan` | `talkCalm` | Gene, chest up |
| Denise | I'm glad you came, [NAME]. That took guts. | `pride` | `talkCalm` | Denise, close |

Kit is by the door (`standArmsCrossed`). What she says depends on choices 2
and 5:

| You | Kit's line | Face |
|---|---|---|
| Said "I jumped too", dog was Rex | Sorry about Rex. | `sadness` |
| Said "I jumped too", forgot the name | When you remember the dog's name, tell me. I won't tell them. | `worry` |
| Anything else | There's no dog, is there. | `suspicious` |

Marisol holds the door for you.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Marisol | I'm sorry about your dog. | `sadness` | `handToHeart` | Marisol, very close |
| Marisol | Drive safe. It's raining. | `contentment` | `nodSmall` | The same shot |

Outside. The door shuts (`world_door_close`). Rain. The phone: Ruth's message,
an empty reply under it, and the cursor blinking. You can press A. Nothing
types. Black.

### Ending 3. The last chair

They stand (`benchUp`) and go one at a time (`walk`, `world_door_open`). You
stay in your chair.

**If you passed:**

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Ollie | See you Thursday, [NAME]. Take the rest of the cookies. Please. I can't be alone with them. | `nervousSmile` | `talkCalm` | From your chair, looking up |
| Gene | Knee says it'll rain till Sunday. | `contentment` | `nodSmall` | From your chair, looking up |
| Denise | Lights are on the left when you go. Take your time. | `contentment` | `talkCalm` | From your chair, looking up |
| Kit | *If you said "I jumped too":* I didn't say anything till week five. | `shyness` | `shrug` | Kit at the door |
| Kit | *If not: nothing. She goes* | `unimpressed` | `walk` | Kit at the door |

**If you said you didn't remember:** nobody jokes.

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Ollie | *(he starts to say something, and doesn't)* | `worry` | `walk` | From your chair, looking up |
| Gene | You know where we are. | `sadness` | `nodSmall` | From your chair, looking up |
| Denise | Lights are on the left. | `sadness` | `talkCalm` | From your chair, looking up |
| Kit | *If you said "I jumped too":* You could still say it. | `worry` | `shrug` | Kit at the door |
| Kit | *If not:* You remember. | `contempt` | `standArmsCrossed` | Kit at the door |

Only Marisol is left, by the door. She stops with her back to you. She turns
round.

| How you got here | Marisol's line | Face |
|---|---|---|
| You said "I don't remember" | It was green. In case it comes back to you. | `contempt` |
| You passed | If I ever meet that driver, I'll tell them what he said. I'd want to know. Wouldn't you? | `exhaustion` |

| Who | Line | Face | Move | Camera |
|---|---|---|---|---|
| Marisol | Goodnight, [NAME]. *(If it was Alex, she stops for a second before she says it)* | `sadness` | `nodSmall` | From your chair, across five empty ones |

The door shuts. The strip light buzzes (`place_neon_loop`). Six chairs, and
you can turn your head and look at all of them for as long as you like. A
stands up. Black.

After any ending: **Play again** and **Quit**. Nothing tells you what you
missed.

---

## 4. The choices and endings

Up and down pick, A says it. A bar runs down over eight seconds; when it is
empty you have said nothing. (The bar can be switched off; then "Say nothing"
is on the list.)

| Choice | What you can say | Who reacts, and how | What is remembered |
|---|---|---|---|
| **1. Your name** | "Alex." (true) / "Chris." (a lie) / nothing | Alex: Marisol looks up. Chris: nobody blinks. Nothing: Denise names you New. | The name. Everyone uses it all night. In ending 1 Marisol already knows your real one. |
| **2. Kit catches you staring** | "I jumped too." / "It's just a vending machine." / nothing | Relief / contempt / she looks away. | Whether Kit is on your side. It changes her face on your turn and her last words to you in endings 2 and 3. |
| **3. Your turn** | "I drove a friend to the ER." / "My dog died." / "Pass." or nothing | Marisol's head comes up / Ollie tears up over the dog / Denise says that's allowed. | Which way the night goes. |
| **4. "What color was the car?"** | "Green." / "I don't remember." or nothing | She knows, and tells you / "Okay." and she stops looking at you. | Whether you owned up. |
| **5. "What was the dog's name?"** | "Rex." / "Danny." / nothing | Gene approves / Marisol says "That's not a dog" and asks choice 4 / Kit asks how you forgot. | Whether Kit saw through you. "Danny" is the way back to the truth. |

**The three endings**

1. **Parking the car.** You say "Green." Marisol tells you what Danny said:
   he wasn't angry, he told her you were just parking the car, and he watched
   the doors for you. She went out and checked the lot, twice. You text his
   mom that you'll be there. Marisol asks what time.
2. **Good dog.** The lie works. Everyone is lovely about a dog that never
   lived, Marisol holds the door for you, and you can't answer Danny's mom.
3. **The last chair.** You passed, or said you didn't remember. They leave one
   by one. Marisol stops at the door and nearly tells you.

**How big it is.** Eight to ten minutes at a relaxed reading speed (a guess
from the word count, not a timed run). Five choices, three endings, one room, five people. Four
things to remember: the name, Kit, the car, the dog.

```
1 name -> 2 Kit -> 3 your turn -+- ER ----------------> 4 car -+- Green --------> ENDING 1
                                |                        ^     +- don't remember -> ENDING 3
                                +- dog -> 5 name - Danny +
                                |            +- Rex / nothing --------------------> ENDING 2
                                +- pass / nothing --------------------------------> ENDING 3
```

---

## 5. What we have, what is missing

Looked up in `catalogue/`, `EXPORTS.md` and the code on 2026-12-30. Nothing
was run or built for this.

### We have it

| Need | What there is |
|---|---|
| Faces | Every mood used above, on every non-anime person, in the exported file, each blinking and talking. The men also have a halfway picture for every expression. |
| Lips | Better than open and shut: 16 English mouth shapes (P/B/M, F/V, TH, L, "oo", "ee"...) that go over any mood, with a note of which sound each is for (`faces.speech.en`). `chip_synth`'s `textToSpeech` already turns written words into sounds, so mouths can follow the real words. |
| Eyes | Look left, right, up and down as pictures of their own, so people can glance without a new move. |
| Sitting | `benchSit`, `benchIdle`, `benchTalk`, `benchListen`, `benchLaugh`, `benchUp`. Made for a bench 45 cm high "or any seat of that height: a chair". |
| Standing, for the endings | `talkCalm`, `handToHeart`, `standArmsCrossed`, `nodSmall`, `shrug`, `walk`. |
| Chairs that don't match | `chair`, `ktSchoolChair`, `ktWoodChair`, `skChair`, `apOfficeChair`, `skStool`. |
| The room | Room Creator: carpet, mint walls, ceiling tiles, windows, doors. `ofWhiteboardStand`, `grVending`, `ofWaterCooler`, `hmRadiator`, `hmWallClock`, `apNoticeBoard`, `ktKettle`, `mug`, `ckChip` cookies. |
| Light | `fluorescent` for the room, `portrait` for the close-ups. |
| Sound | Rain on a window, room tone, a buzzing strip light, doors, sitting down, a laugh, giggle, sob, sigh and munching, voice blips in low, middle and high. |
| Screens | Speech window and tail, name tag, "more" arrow, picked-row bar, pointing hand, time bar, the Dialog font. |
| The phone | `flipPhone`. |

### Missing, the ones that matter first

| Missing | Why it matters | Without it |
|---|---|---|
| **A way to pick a face.** The kit has 40 heads (20 women, 20 men, several old), skin tones and a skin-age setting, and they export. The Creator's Face page only offers beard, moustache, eyes and teeth. | The five people above are cast from those heads. | The heads can be set in the design file by hand, as the ready-made gun people's are. Rows on the Face page would fix it for every game. |
| **Talking while sitting and facing forward.** `benchTalk` and `benchListen` are turned to someone beside you on the left, on the same bench. | In a circle people talk to the middle. | The game turns the head and chest back towards whoever is being looked at. Close-ups hide most of it. |
| **Seated moods.** All 84 mood moves are standing or on the floor. The ★ beats want arms crossed, hands between the knees, a shaking hand held up, and a cap taken off or a plate held out. | Five people in `benchIdle` for ten minutes would look stiff in the wide shots. | The faces carry it, and wide shots stay short. The first two help any game with a chair in it. |

### Missing, smaller

| Missing | What to do |
|---|---|
| Grey hair as a ready colour for non-anime people | Hair takes a colour of your own, so grey can be set. |
| A folding or stacking chair | Not needed: the chairs don't match on purpose. |
| Chairs at an angle | Rooms turn objects in quarter turns only. The game places the six chairs itself. |
| A three-row choice box (ours has two rows) | Use the plain window with the picked-row bar. |
| A plain plate, a blank whiteboard | `ofWhiteboardStand` comes with "Bar chart" or "Brainstorm" on it; "Brainstorm" suits the room. For the plate, `bkTray` is the nearest thing. |
| A phone buzzing | `ui_notify` stands in. |
| Spoken voices | Not planned: voice blips and text. |

### Not known until it is tried

- **How the faces hold up very close.** A non-anime face picture is 128 x 128
  dots, and this demo lives in close-ups. First test: one head, one line, very
  close, lips moving. If that doesn't look good, nothing else matters yet.
- **Whether each chair's seat matches `benchIdle`** on these five bodies,
  Ollie above all.

---

## 6. What ChatGPT could make

Pictures only, one prompt each, delivered in one zip. Useful in this order:

1. **A mood picture of the room**: a community room at night, six chairs that
   don't match, strip lights, rain on the window, our early-2000s console
   look. It settles the colours before anyone builds the room.
2. **A face sheet for each of the five**, drawn from the descriptions in
   section 2: at rest, talking, and their hardest moment (Ollie's "who do I
   call?", Marisol's "Green car"). A guide for picking heads and moods, not
   something to paste on.
3. **Flat things for the walls**: three or four notices for the board (a lost
   cat, a bake sale, a rota) and a "please stack the chairs" sign. Any words on
   them get read letter by letter before use.
4. **A cold read of this script**: ask it to mark every line a real person
   wouldn't say, and to guess Marisol's secret from scene 6 alone. If it
   guesses "parking the car", she gives away too much.

Not from ChatGPT: voices, music and models. Those are made with our own tools.
