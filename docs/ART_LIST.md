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
2. **Story scenes** (12 CGs). One scene per heroine, after her last match.
3. **Table, puck and paddles** (13 images). Cheap, and they lift the whole look.
4. **Dialogue expressions** (up to 70). Start with `vn_neutral` per heroine;
   every missing expression falls back to it.
5. **Cup and championship scenes** (4 CGs). Rewards for side content and the ending.
6. **Backgrounds and logo** (3 images).

Minimum set for a good-looking demo: items 1, 3 and
`vn_neutral` for each heroine (63 files).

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
| `art/scenes/<id>_6.png` | 1920x1080 | Reward for winning her last match | Her romance scene, see the briefs below. A scene told in several pictures lists its own file names there. A good candidate for animation later. |

### Mila Reyes (25), `mila`, colour #FF4F8B

Rides a motorcycle, got divorced twice, and is in some trouble over her pitbull. She starts out hating you: you told her Gary said she was the easy one. Plays a speed style; her signature shot is the Burnout.

Layers, in the order they come off: **Leather jacket**, **Tank top**, **Riding jeans**.

Scene: **Not a Coupon** (`art/scenes/mila_6.png`): Mila's adult scene in her apartment above the bar: she asked, you both said yes, and the ex next door can hear all of it. Consensual throughout. Adult scene: write to your content plan.

### Brooke Steele (27), `brooke`, colour #FF9F43

Personal trainer. One of her clients died, and now there's a waiting list. She starts out hating you: you brought up Craig. Plays a power style; her signature shot is the Power Strike.

Layers, in the order they come off: **Zip hoodie**, **Compression top**, **Gym shorts**.

Scene: **Everyone Signs the Waiver**, 3 pictures in this order:

- `art/scenes/brooke_6_1.png` (1536x1024): Just before. Brooke on her bed with the pink drapes, in nothing but her green stockings.
- `art/scenes/brooke_6_2.png` (1536x1024): During. Same bed, same angle: the two of you having sex, both into it.
- `art/scenes/brooke_6_3.png` (1536x1024): Just after. Same bed, same angle, both of you worn out and happy.

### Lux & Nyx Moreau (24), `twins`, colour #3DE8FF

Lux takes you to dinner while Nyx is at your apartment taking the TV. She starts out hating you: you didn't talk for the whole date, so Lux had to. Plays a two paddles style; her signature shot is the Pull & Push.

Layers, in the order they come off: **Matching jackets**, **Matching crop tops**, **Matching skirts**.

Scene: **Friday and Sunday** (`art/scenes/twins_6.png`): Two separate adult scenes, one with Lux and one with Nyx, on different days in different buildings: each asks, each hears yes. The twins are never in a scene together. Consensual throughout. Adult scene: write to your content plan.

### Roxie Blake (29), `roxie`, colour #FF5E7A

Party girl. She needs somebody to blow into her car so it'll start. She starts out hating you: you wouldn't blow into her car. Plays a chaos style; her signature shot is the Last Round.

Layers, in the order they come off: **Sequin jacket**, **Party top**, **Mini skirt**.

Scene: **One Chair** (`art/scenes/roxie_6.png`): Roxie's adult scene in her new room, both of you completely sober: she asked, you both said yes, and there's only one chair. Consensual throughout. Adult scene: write to your content plan.

### Ada "Glitch" Kim (23), `ada`, colour #7CFF4F

Runs an AI girlfriend app. The AI stopped working in April, so she answers them herself. She starts out hating you: you asked her to be your Discord kitten, out loud, in front of everyone. Plays a tricks style; her signature shot is the Ghost Pucks.

Layers, in the order they come off: **Oversized hoodie**, **Band tee**, **Plaid skirt**.

Scene: **With Both Boosts** (`art/scenes/ada_6.png`): Ada's adult scene in her neon-lit apartment full of monitors, every screen switched off for once: she asked, you both said yes, and nobody says meow. Consensual throughout. Adult scene: write to your content plan.

### Lily Hart (22), `lily`, colour #FF6FD8

Works at the DMV. She took your photo in March and has been around ever since. She starts out hating you: she doesn't have one. She's really happy you're here. Plays a obsession style; her signature shot is the Out of Sight.

Layers, in the order they come off: **Frilly cardigan**, **Ribbon blouse**, **Pleated skirt**.

Scene: **It's the Number** (`art/scenes/lily_6.png`): Lily's adult scene at her apartment, blinds down: she asked, she checked with herself, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Hana Mori (23), `hana`, colour #9F8CFF

911 dispatcher. She's been sitting there since they opened. She starts out hating you: you were standing on her coat. Plays a defence style; her signature shot is the Come Back.

Layers, in the order they come off: **Long coat**, **Knit sweater**, **Long skirt**.

Scene: **Two Mugs** (`art/scenes/hana_6.png`): Hana's adult scene in her quiet apartment, lamps on, a canoe leaning in the hall: she asked out loud, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Vesper Nightshade (26), `vesper`, colour #B04FFF

Sells curses online for forty dollars, or sixty if he's got a boat. She starts out hating you: you found out her name's Madison. Plays a curses style; her signature shot is the Hex.

Layers, in the order they come off: **Velvet coat**, **Lace corset top**, **Black tulle skirt**.

Scene: **In an Order** (`art/scenes/vesper_6.png`): Vesper's adult scene in her bedroom, a white canopy bed under black velvet, with a very serious row of stuffed animals turned to face the wall: she asked, you both said yes. Consensual throughout. Adult scene: write to your content plan.

### Dr. Nova Lindqvist (28), `nova`, colour #4F8BFF

Built a portal for the military and keeps it at the bar. Kyle's still in there. She starts out hating you: you nearly put your drink on it. Plays a physics style; her signature shot is the Remote Control.

Layers, in the order they come off: **Lab coat**, **Turtleneck**, **Pleated skirt**.

Scene: **That's Also a Result** (`art/scenes/nova_6.png`): Nova's adult scene at her place, notes left in her coat pocket: she asked, you both said yes, and Kyle is somewhere else. Consensual throughout. Adult scene: write to your content plan.

### Celeste Vale (30), `celeste`, colour #F2F2FF

Three-time national air hockey champion. She spilled your beer and didn't apologize. She starts out hating you: you were standing where she walks. Plays a purist style; her signature shot is the Flash Step.

Layers, in the order they come off: **Team jacket**, **Champion's polo**, **Pleated tennis skirt**.

Scene: **Off the Clock** (`art/scenes/celeste_6.png`): Celeste's adult scene at her apartment lined with trophies: nobody's paying her, she asked properly, you both said yes. Consensual throughout. Adult scene: write to your content plan.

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
| Story scenes | 12 |
| Cup and championship scenes | 4 |
| Dialogue expressions | 10 to 70 |
| Paddles, puck, table | 13 |
| Backgrounds and logo | 3 |
| **Total** | **82 to 142** |
