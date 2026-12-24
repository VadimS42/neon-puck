# Overdrive Angels: art list

Every piece of art the game looks for, with its exact path, size and a brief
for the artist. Drop a PNG at the path and the game uses it on next launch;
nothing else needs to change (see `scripts/ArtAssets.gd`). Anything missing
falls back to the placeholder you see now, so art can arrive piece by piece.

This file is generated from the game data: `python3 tools/gen_art_list.py`.

All characters are adults (25, 27, 24, 29, 23, 22, 23, 26, 28, 30). Sizes are recommended export
sizes; keep the aspect ratio. Use transparent backgrounds for characters,
paddles and the puck.

## Priority order

1. **Strip stages** for each heroine (40 images). The match is where players
   spend their time, and the portrait changing is the core reward.
2. **Story scenes** (30 CGs). One per story match win, 3 per heroine.
3. **Table, puck and paddles** (13 images). Cheap, and they lift the whole look.
4. **Dialogue expressions** (up to 70). Start with `vn_neutral` per heroine;
   every missing expression falls back to it.
5. **Cup and championship scenes** (4 CGs). Rewards for side content and the ending.
6. **Backgrounds and logo** (3 images).

Minimum set for a good-looking demo: items 1, 3, the first two scenes per
heroine, and `vn_neutral` for each heroine (83 files).

## Per heroine

Replace `<id>` with `mila`, `brooke`, `twins`, `roxie`, `ada`, `lily`, `hana`, `vesper`, `nova`, `celeste`.

| File | Size | Shown where | Notes |
| --- | --- | --- | --- |
| `art/heroines/<id>/stage_0.png` | 1024x1440 | Match card, roster, results | Fully dressed, standing, facing the player. Same pose for all four stages so swaps read as clothes coming off. |
| `art/heroines/<id>/stage_1.png` | 1024x1440 | Match card after the first layer | Outer layer off (see her layer list). Flustered expression. |
| `art/heroines/<id>/stage_2.png` | 1024x1440 | After the second layer | Second layer off. |
| `art/heroines/<id>/stage_3.png` | 1024x1440 | After the third layer | Last layer off. In the placeholder she is down to underwear; how far the final stage goes is your call. |
| `art/heroines/<id>/vn_<expression>.png` | 1024x1440 | Dialogue | Expressions: neutral, happy, shy, surprised, teasing, sad, angry. Dressed (stage 0 outfit). |
| `art/heroines/<id>/card.png` | 700x600 | Roster card (optional) | Falls back to stage_0. |
| `art/table/paddle_<id>.png` | 256x256 | Her paddle | Round, top-down, in her colour. |
| `art/scenes/<id>_1.png` ... `<id>_3.png` | 1920x1080 | Reward after each story match | See scene briefs below. The last one is her romance scene: a good candidate for animation later. |

### Mila Reyes (25), `mila`, colour #FF4F8B

Biker. Number ten on the board. Owns a pitbull called Kevin, and there's a petition about it. She starts out hating you: you're on a napkin, and you want her slot. Plays a speed style; her signature shot is the Burnout.

Layers, in the order they come off: **Leather jacket**, **Tank top**, **Riding jeans**.

Scenes (her mood goes from hostile to in love across them):

1. **The Table's Crooked** (`art/scenes/mila_1.png`): Mila sits on the edge of the table in her tank top, leather jacket thrown over the scoreboard so she can't see the number, glaring at you. Through the window behind her, a pitbull watches from a truck.
2. **The Bear** (`art/scenes/mila_4.png`): Mila by the claw machine after closing, soap to the elbow, holding a cheap plush bear by the neck like a fish and trying very hard not to look touched.
3. **Slot Ten** (`art/scenes/mila_6.png`): Mila's adult scene in the room above the bar: she asked, you both said yes, and the insults don't stop. Kevin is at the hospital until ten. Consensual throughout. Adult scene: write to your content plan.

### Brooke Steele (27), `brooke`, colour #FF9F43

Gym coach, ex-rugby captain and eleven thousand dollars deep in a powder. She starts out hating you: you called it a pyramid scheme. It's a triangle of opportunity. Plays a power style; her signature shot is the Power Strike.

Layers, in the order they come off: **Zip hoodie**, **Compression top**, **Gym shorts**.

Scenes (her mood goes from hostile to in love across them):

1. **Proprietary Blend** (`art/scenes/brooke_1.png`): Brooke in her compression top and gym shorts, towel over her shoulders, chugging a grey shake and glaring at you over the bottle. One eyelid is twitching.
2. **Progressive Overload** (`art/scenes/brooke_4.png`): Brooke at a red light at night, holding your gym bag over her head with one arm so everyone can see it's a choice. White powder leaks from the zip.
3. **Closed** (`art/scenes/brooke_6.png`): Brooke's adult scene in the locker room after hours: she asked, you both said yes, no follow-up email. Consensual throughout. Adult scene: write to your content plan.

### Lux & Nyx Moreau (24), `twins`, colour #3DE8FF

Twin sisters with one podcast, one driver's license and eleven listeners. She starts out hating you: you came on the show. The show got worse. Plays a two paddles style; her signature shot is the Pull & Push.

Layers, in the order they come off: **Matching jackets**, **Matching crop tops**, **Matching skirts**.

Scenes (her mood goes from hostile to in love across them):

1. **Local Man Loses** (`art/scenes/twins_1.png`): Lux and Nyx in matching neon jackets, back to back on the air hockey table with a podcast microphone between them, identical glares aimed at the guest.
2. **Mic Off** (`art/scenes/twins_4.png`): The twins on either side of your booth, each holding one half of the unplugged microphone cable, each looking anywhere but at you.
3. **Two Zip Codes** (`art/scenes/twins_6.png`): Two separate adult scenes, one with Lux and one with Nyx, on different nights in different places: each asks, each hears yes. The twins are never in a scene together. Consensual throughout. Adult scene: write to your content plan.

### Roxie Blake (29), `roxie`, colour #FF5E7A

Party girl. Has had two drinks. They were pitchers. She starts out hating you: she put her whole tab on Brooke beating you. Plays a chaos style; her signature shot is the Last Round.

Layers, in the order they come off: **Sequin jacket**, **Party top**, **Mini skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Greg Says Yes** (`art/scenes/roxie_1.png`): Roxie standing on a bar stool in a sequin jacket, one shoe missing, pointing an accusing finger at you. Behind her a man in a party hat is asleep in his birthday cake.
2. **Blue Door** (`art/scenes/roxie_4.png`): Roxie sober and steady under the neon signs, delighted, pointing at her own car under a drift of parking tickets.
3. **One Month** (`art/scenes/roxie_6.png`): Roxie's adult scene at her apartment, both of you completely sober: she asked, you both said yes, and she'll remember it. Consensual throughout. Adult scene: write to your content plan.

### Ada "Glitch" Kim (23), `ada`, colour #7CFF4F

Hacker. Moderates forty thousand strangers and has never met one. She starts out hating you: you asked her to be your Discord kitten. Out loud. In a building. Plays a tricks style; her signature shot is the Ghost Pucks.

Layers, in the order they come off: **Oversized hoodie**, **Band tee**, **Plaid skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Muted** (`art/scenes/ada_1.png`): Ada in her oversized hoodie on the bar floor with a laptop wired into the scoreboard, glaring up at you through her glasses. The board behind her says ELEVEN (DERIVATIVE).
2. **I Didn't Write That** (`art/scenes/ada_4.png`): Ada asleep on her keyboard in the bar's back office in her band tee and plaid skirt, you draping her hoodie over her shoulders, the scoreboard spelling THANKS.
3. **Twelve Months** (`art/scenes/ada_6.png`): Ada's adult scene in her neon-lit apartment full of monitors, every screen switched off for once: she asked, you both said yes, and nobody says the word. Consensual throughout. Adult scene: write to your content plan.

### Lily Hart (22), `lily`, colour #FF6FD8

Works in a flower shop. Owns a binder. You're the binder. She starts out hating you: you held a door for her in March. You held it for other people too. Plays a obsession style; her signature shot is the Out of Sight.

Layers, in the order they come off: **Frilly cardigan**, **Ribbon blouse**, **Pleated skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Tabs** (`art/scenes/lily_1.png`): Lily in her frilly cardigan, sitting on the air hockey table hugging an enormous binder with coloured tabs and smiling at you a little too sweetly. There's a leaf in her hair.
2. **The Whole Milkshake** (`art/scenes/lily_4.png`): Lily sharing a milkshake with you in a neon booth, listening to you like it's breaking news, honestly happy. An empty binder sits in the bin behind her.
3. **The Front Door** (`art/scenes/lily_6.png`): Lily's adult scene at your apartment: you hold the door, she asked, she waited, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Hana Mori (23), `hana`, colour #9F8CFF

Denies insurance claims in a whisper. The meanest person here, if you lean in. She starts out hating you: you thought she was a coat. Plays a defence style; her signature shot is the Come Back.

Layers, in the order they come off: **Long coat**, **Knit sweater**, **Long skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Not Covered** (`art/scenes/hana_1.png`): Hana, a woman in her twenties in a long office coat, peeking at you over the table with a sulky glare while Lily beams at your side with a spare paddle.
2. **Page Three** (`art/scenes/hana_4.png`): Hana holding out a page folded six times with her eyes shut, in a knit sweater, office lanyard still on. Lily leans in, trying to read it.
3. **Outside Voice** (`art/scenes/hana_6.png`): Hana's adult scene in her quiet apartment, lamps low: she asked out loud, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Vesper Nightshade (26), `vesper`, colour #B04FFF

Goth. Works in a funeral home. It says Kaylee on her parking permit. She starts out hating you: you cheered next to her candle, and you know the dog. Plays a curses style; her signature shot is the Hex.

Layers, in the order they come off: **Velvet coat**, **Lace corset top**, **Black tulle skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Pre-Cursed** (`art/scenes/vesper_1.png`): Vesper in her velvet coat in the bar's darkest corner, black lipstick, candlelight on her face, holding up a tape measure in your direction.
2. **Harold** (`art/scenes/vesper_4.png`): Vesper walking with you between old stones under a full moon, unexpectedly smiling, a one-eyed cat with no tail trotting ahead of you both.
3. **Ducks in Little Hats** (`art/scenes/vesper_6.png`): Vesper's adult scene in her candlelit apartment full of velvet and old books: she asked, you both said yes, and the bed's a normal bed. Consensual throughout. Adult scene: write to your content plan.

### Dr. Nova Lindqvist (28), `nova`, colour #4F8BFF

Physicist. Told the government this table is a weapon. She starts out hating you: your elbow wiped three months of data and annoyed Martin, twice. Plays a physics style; her signature shot is the Remote Control.

Layers, in the order they come off: **Lab coat**, **Turtleneck**, **Pleated skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Subject Two** (`art/scenes/nova_1.png`): Nova in her lab coat at the back table, safety goggles pushed up into her hair, holding out a clipboard for you to sign and glaring over her glasses.
2. **Zero Days** (`art/scenes/nova_4.png`): Nova in her lab at night, blue light on her face, proudly showing you the portal rig under a safety sign that reads 0 DAYS. A phone on speaker lies on the bench.
3. **Not Writing This Down** (`art/scenes/nova_6.png`): Nova's adult scene in her lab after hours, all blue light and whiteboards, the clipboard face down: she asked, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Celeste Vale (30), `celeste`, colour #F2F2FF

Three-time national champion. Attendance: thirty-one. She made fun of your towel. She starts out hating you: none. She doesn't remember you. Plays a purist style; her signature shot is the Flash Step.

Layers, in the order they come off: **Team jacket**, **Champion's polo**, **Pleated tennis skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Beginning to Form an Impression** (`art/scenes/celeste_1.png`): Celeste in her team jacket, medals peeking from the collar, perfectly still at the table, looking at you properly for the first time.
2. **There Aren't Any Dishes** (`art/scenes/celeste_4.png`): Celeste on the steps outside the bar at night with her team jacket over her knees and an unopened letter beside her, laughing with her hand over her mouth.
3. **Sorry About Your Beer** (`art/scenes/celeste_6.png`): Celeste's adult scene at your apartment, next to a box with a towel on it: she asked properly, you both said yes. Consensual throughout. Adult scene: write to your content plan.

## Cup and championship scenes

| File | Title | Brief |
| --- | --- | --- |
| `art/scenes/cup_bronze.png` | Bronze Cup Night | The three regulars, mid-celebration in their league jerseys and not much else, crowd around you and the bronze trophy at the bar. |
| `art/scenes/cup_silver.png` | Silver Cup Afterparty | Afterparty in the lounge: the heroines in lingerie and party hats, a pile of silver confetti, everyone a little tipsy. |
| `art/scenes/cup_gold.png` | Gold Cup Champions | Group romance scene on the championship table after the Gold Cup. Adult scene: write to your content plan. |
| `art/scenes/finale.png` | Everybody Else | Dawn after the championship: you and all ten of them crowded round the table under the board, your name in every slot and a napkin taped underneath. A pitbull with one ear and a cat with one eye asleep on the table. Celebration art, not an adult scene. |

## Shared

| File | Size | Notes |
| --- | --- | --- |
| `art/table/table.png` | 1920x1080 | Top-down playfield, exactly 16:9. Goals are on the left and right short edges, centred, 43% of the height wide. Centre line and circle. Neon arcade style. |
| `art/table/puck.png` | 128x128 | Light grey or white: the game tints it gold for your smash and her colour for her signature. |
| `art/table/paddle_player.png` | 256x256 | Your paddle, cyan. |
| `art/bg/lounge.png` | 1920x1080 | The after-hours arcade lounge. Used behind most screens (dimmed). |
| `art/bg/menu.png` | 1920x1080 | Title screen. Keep the left 40% calm: the menu buttons sit there. |
| `art/ui/logo.png` | 1200x450 | "Overdrive Angels" logo, transparent. |

## Shop icons (optional, later)

The Pro Shop and loadout screens use text only for now. If you want icons,
these are the items (256x256 each, transparent): gear Felt-rim paddle, Carbon paddle, Tournament paddle, Neon Crown, Cotton glove, Leather glove, Pro glove, Midnight glove, Canvas sneakers, Court sneakers, Air sneakers, Bottle-cap pin, Neon keychain, Gold token, Champion's ring; power-ups Energy Drink, Grip Tape, Spotlight, Hype Track, Distracting Wink, Sugar Rush, Second Wind. Tell
me when they exist and I'll wire them in.

## All-ages versions (optional)

Settings has an All-ages mode, for the separate SFW build the research
recommends. With it on, every lookup tries `<name>_sfw.png` first (for
example `art/heroines/mila/stage_3_sfw.png`, `art/scenes/mila_6_sfw.png`)
and falls back to the normal file. Commission SFW variants only for the
images that need them: usually stage_2, stage_3 and the scenes.

## Sound (optional, same drop-in rule)

`audio/sfx/<name>.ogg` for: hit, wall, goal, goal_against, smash, strip, warn,
click, win, lose. Missing files play a synthesized blip.

## Counts

| Group | Files |
| --- | --- |
| Strip stages | 40 |
| Story scenes | 30 |
| Cup and championship scenes | 4 |
| Dialogue expressions | 10 to 70 |
| Paddles, puck, table | 13 |
| Backgrounds and logo | 3 |
| **Total** | **100 to 160** |
