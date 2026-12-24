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

Biker, tenth place, married twice. Her pitbull hasn't mauled any children yet. She starts out hating you: you called her the easy one. Plays a speed style; her signature shot is the Burnout.

Layers, in the order they come off: **Leather jacket**, **Tank top**, **Riding jeans**.

Scenes (her mood goes from hostile to in love across them):

1. **I Got Surprised** (`art/scenes/mila_1.png`): Mila sits on the edge of the table in her tank top, leather jacket thrown over the scoreboard, glaring at you like you broke into her house. Through the window behind her, a pitbull watches from a parked car.
2. **Medium** (`art/scenes/mila_4.png`): Mila leaning back against an animal control van at night, arms folded, trying to look bored with you and failing.
3. **Not a Coupon** (`art/scenes/mila_6.png`): Mila's adult scene in her apartment above the bar: she asked, you both said yes, and the ex next door can hear all of it. Consensual throughout. Adult scene: write to your content plan.

### Brooke Steele (27), `brooke`, colour #FF9F43

Personal trainer. One client died, and her bookings went up. She starts out hating you: you brought up Craig. Plays a power style; her signature shot is the Power Strike.

Layers, in the order they come off: **Zip hoodie**, **Compression top**, **Gym shorts**.

Scenes (her mood goes from hostile to in love across them):

1. **Client of the Month** (`art/scenes/brooke_1.png`): Brooke in her compression top and gym shorts, towel over her shoulders, chugging water and glaring at you over the bottle. On the wall behind her, a framed photo of a sweaty, smiling middle-aged man.
2. **Nine Eggs** (`art/scenes/brooke_4.png`): Brooke across a diner booth from you with nine eggs in front of her, laughing with her mouth full, two fingers on her own pulse.
3. **Everyone Signs the Waiver** (`art/scenes/brooke_6.png`): Brooke's adult scene at her place: she carried you to the car, she asked, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Lux & Nyx Moreau (24), `twins`, colour #3DE8FF

Lux does dinner. Nyx does your apartment. You used to own a TV. She starts out hating you: you ate bread through a whole date. Plays a two paddles style; her signature shot is the Pull & Push.

Layers, in the order they come off: **Matching jackets**, **Matching crop tops**, **Matching skirts**.

Scenes (her mood goes from hostile to in love across them):

1. **Material** (`art/scenes/twins_1.png`): Lux and Nyx in matching neon jackets, back to back on the air hockey table. One's holding a breadstick, the other's holding your TV remote.
2. **Group Lamp** (`art/scenes/twins_4.png`): The twins on either side of you in your almost empty apartment, lit by one very nice lamp that isn't yours.
3. **Friday and Sunday** (`art/scenes/twins_6.png`): Two separate adult scenes, one with Lux and one with Nyx, on different days in different buildings: each asks, each hears yes. The twins are never in a scene together. Consensual throughout. Adult scene: write to your content plan.

### Roxie Blake (29), `roxie`, colour #FF5E7A

Party girl. Her car won't start unless a stranger blows into it. She starts out hating you: you wouldn't blow into the car. Plays a chaos style; her signature shot is the Last Round.

Layers, in the order they come off: **Sequin jacket**, **Party top**, **Mini skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Pour Femme** (`art/scenes/roxie_1.png`): Roxie cross-legged on the floor behind the closed bar in her sequin jacket, proudly holding up a glass of something very blue with a comb in it. Around her: a bottle of vanilla extract, a perfume bottle, a wrung-out bar mat, and you, holding the funnel.
2. **Before Noon** (`art/scenes/roxie_4.png`): Roxie on a bench in early morning light with a coffee, wide awake, watching old people walk very fast.
3. **One Chair** (`art/scenes/roxie_6.png`): Roxie's adult scene in her new room, both of you completely sober: she asked, you both said yes, and there's only one chair. Consensual throughout. Adult scene: write to your content plan.

### Ada "Glitch" Kim (23), `ada`, colour #7CFF4F

Hacker. The AI girlfriend app broke in April, so it's just her typing. She starts out hating you: you asked her to be your Discord kitten. With your mouth. Plays a tricks style; her signature shot is the Ghost Pucks.

Layers, in the order they come off: **Oversized hoodie**, **Band tee**, **Plaid skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Four Percent** (`art/scenes/ada_1.png`): Ada in her oversized hoodie in the dark corner of the bar, laptop on her knees, chat windows reflected in her glasses, glaring up at you.
2. **Block Him** (`art/scenes/ada_4.png`): Ada on the bar's back step in daylight, squinting, one hand held up flat as if she could block the sun.
3. **With Both Boosts** (`art/scenes/ada_6.png`): Ada's adult scene in her neon-lit apartment full of monitors, every screen switched off for once: she asked, you both said yes, and nobody says meow. Consensual throughout. Adult scene: write to your content plan.

### Lily Hart (22), `lily`, colour #FF6FD8

Works at the DMV. Has your address, your photo and your spare key. She starts out hating you: none. She loves you. That's the problem. Plays a obsession style; her signature shot is the Out of Sight.

Layers, in the order they come off: **Frilly cardigan**, **Ribbon blouse**, **Pleated skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **You Blinked** (`art/scenes/lily_1.png`): Lily in her frilly cardigan, sitting on the air hockey table, smiling a little too sweetly and holding up your driver's license photo. Your eyes are closed in it.
2. **The Same Table** (`art/scenes/lily_4.png`): Lily across a booth from you with a menu she isn't reading, thrilled to be on this side of it.
3. **It's the Number** (`art/scenes/lily_6.png`): Lily's adult scene at her apartment, blinds down: she asked, she checked with herself, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Hana Mori (23), `hana`, colour #9F8CFF

911 dispatcher nobody can hear. She's been standing right there. She starts out hating you: you stood on her coat. Plays a defence style; her signature shot is the Come Back.

Layers, in the order they come off: **Long coat**, **Knit sweater**, **Long skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **This Is the Face** (`art/scenes/hana_1.png`): Hana, a woman in her twenties in a long coat with a dispatcher's headset round her neck, looking at you with no expression whatsoever. Lily beams beside you with a spare paddle.
2. **Plaque** (`art/scenes/hana_4.png`): Hana holding a small brass plaque like it might go off, while a man behind her holds an elevator.
3. **Two Mugs** (`art/scenes/hana_6.png`): Hana's adult scene in her quiet apartment, lamps on, a canoe leaning in the hall: she asked out loud, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Vesper Nightshade (26), `vesper`, colour #B04FFF

Sells curses online. Forty dollars, sixty if he has a boat. She starts out hating you: you found out her name's Madison. Plays a curses style; her signature shot is the Hex.

Layers, in the order they come off: **Velvet coat**, **Lace corset top**, **Black tulle skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Bucket** (`art/scenes/vesper_1.png`): Vesper in her velvet coat in the bar's darkest corner, black lipstick, candlelight on her face, holding a small jar with your name on it.
2. **No Hood** (`art/scenes/vesper_4.png`): Vesper on the bar's back steps with her hood down for once, half annoyed, half smiling, a pumpkin candle beside her with the price sticker still on.
3. **In an Order** (`art/scenes/vesper_6.png`): Vesper's adult scene in her bedroom, a white canopy bed under black velvet, with a very serious row of stuffed animals turned to face the wall: she asked, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Dr. Nova Lindqvist (28), `nova`, colour #4F8BFF

Built a weapon, hid it in a bar, and left a coworker in the wall. She starts out hating you: you touched it. Plays a physics style; her signature shot is the Remote Control.

Layers, in the order they come off: **Lab coat**, **Turtleneck**, **Pleated skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Do You Lean?** (`art/scenes/nova_1.png`): Nova in her lab coat at the back table, safety goggles pushed up into her hair, one arm out to keep you from touching anything. A hand is waving from inside the table's portal.
2. **I Don't Know** (`art/scenes/nova_4.png`): Nova outside a brand new building at night, delighted, pointing at you. Behind her stands a statue of a man pointing at nothing.
3. **That's Also a Result** (`art/scenes/nova_6.png`): Nova's adult scene at her place, notes left in her coat pocket: she asked, you both said yes, and Kyle is somewhere else. Consensual throughout. Adult scene: write to your content plan.

### Celeste Vale (30), `celeste`, colour #F2F2FF

Three-time national champion of something nobody watches. Walked into you on purpose. She starts out hating you: you were in the way. Plays a purist style; her signature shot is the Flash Step.

Layers, in the order they come off: **Team jacket**, **Champion's polo**, **Pleated tennis skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Nobody Turned On the Radio** (`art/scenes/celeste_1.png`): Celeste in her team jacket, medals peeking from the collar, perfectly still at the table, staring at the score as if it's written in another language.
2. **On a Sunday** (`art/scenes/celeste_4.png`): Celeste lying flat on her back on the bar's front steps in her team jacket, trying very hard to do nothing, ranking the clouds.
3. **Off the Clock** (`art/scenes/celeste_6.png`): Celeste's adult scene at her apartment lined with trophies: nobody's paying her, she asked properly, you both said yes. Consensual throughout. Adult scene: write to your content plan.

## Cup and championship scenes

| File | Title | Brief |
| --- | --- | --- |
| `art/scenes/cup_bronze.png` | Bronze Cup Night | The three regulars, mid-celebration in their league jerseys and not much else, crowd around you and the bronze trophy at the bar. |
| `art/scenes/cup_silver.png` | Silver Cup Afterparty | Afterparty in the lounge: the heroines in lingerie and party hats, a pile of silver confetti, everyone a little tipsy. |
| `art/scenes/cup_gold.png` | Gold Cup Champions | Group romance scene on the championship table after the Gold Cup. Adult scene: write to your content plan. |
| `art/scenes/finale.png` | Marketing | After the championship: you and all ten of them crowded round the table under the board, your name in every slot. A pitbull asleep on the table, a very old man standing up with both arms raised, and Gary counting money in the corner. Celebration art, not an adult scene. |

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
