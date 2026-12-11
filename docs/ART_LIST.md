# Neon Puck: art list

Every piece of art the game looks for, with its exact path, size and a brief
for the artist. Drop a PNG at the path and the game uses it on next launch;
nothing else needs to change (see `scripts/ArtAssets.gd`). Anything missing
falls back to the placeholder you see now, so art can arrive piece by piece.

This file is generated from the game data: `python3 tools/gen_art_list.py`.

All characters are adults (25, 27, 24, 29, 23, 22, 23, 26, 30). Sizes are recommended export
sizes; keep the aspect ratio. Use transparent backgrounds for characters,
paddles and the puck.

## Priority order

1. **Strip stages** for each heroine (36 images). The match is where players
   spend their time, and the portrait changing is the core reward.
2. **Story scenes** (54 CGs). One per story match win, 6 per heroine.
3. **Table, puck and paddles** (12 images). Cheap, and they lift the whole look.
4. **Dialogue expressions** (up to 63). Start with `vn_neutral` per heroine;
   every missing expression falls back to it.
5. **Cup and championship scenes** (4 CGs). Rewards for side content and the ending.
6. **Backgrounds and logo** (3 images).

Minimum set for a good-looking demo: items 1, 3, the first two scenes per
heroine, and `vn_neutral` for each heroine (75 files).

## Per heroine

Replace `<id>` with `mila`, `brooke`, `twins`, `roxie`, `ada`, `lily`, `hana`, `vesper`, `celeste`.

| File | Size | Shown where | Notes |
| --- | --- | --- | --- |
| `art/heroines/<id>/stage_0.png` | 1024x1440 | Match card, roster, results | Fully dressed, standing, facing the player. Same pose for all four stages so swaps read as clothes coming off. |
| `art/heroines/<id>/stage_1.png` | 1024x1440 | Match card after the first layer | Outer layer off (see her layer list). Flustered expression. |
| `art/heroines/<id>/stage_2.png` | 1024x1440 | After the second layer | Second layer off. |
| `art/heroines/<id>/stage_3.png` | 1024x1440 | After the third layer | Last layer off. In the placeholder she is down to underwear; how far the final stage goes is your call. |
| `art/heroines/<id>/vn_<expression>.png` | 1024x1440 | Dialogue | Expressions: neutral, happy, shy, surprised, teasing, sad, angry. Dressed (stage 0 outfit). |
| `art/heroines/<id>/card.png` | 700x600 | Roster card (optional) | Falls back to stage_0. |
| `art/table/paddle_<id>.png` | 256x256 | Her paddle | Round, top-down, in her colour. |
| `art/scenes/<id>_1.png` ... `<id>_6.png` | 1920x1080 | Reward after each story match | See scene briefs below. The last one is her romance scene: a good candidate for animation later. |

### Mila Reyes (25), `mila`, colour #FF4F8B

Biker. Number one on the board for two years, and she'll tell you about it. She starts out hating you: you walked into her arcade and said you'd take her spot. Plays a speed style; her signature shot is the Burnout.

Layers, in the order they come off: **Leather jacket**, **Tank top**, **Riding jeans**.

Scenes (her mood goes from hostile to in love across them):

1. **Glitch** (`art/scenes/mila_1.png`): Mila sits on the edge of the table in her tank top, leather jacket thrown over the scoreboard, glaring at you like she wants to set you on fire.
2. **Kickstand** (`art/scenes/mila_2.png`): Mila leans on her matte-black motorcycle outside the arcade in her tank top and riding jeans, arms folded, refusing to move it.
3. **Not Terrible** (`art/scenes/mila_3.png`): Mila in her tank top on the arcade's back steps, helmet on her knee, pretending she isn't waiting for you to come out.
4. **Can't Stand You** (`art/scenes/mila_4.png`): After closing, Mila pins you against the claw machine with one finger to your chest, nose to nose, mid-argument, neither of you backing down.
5. **One Slot** (`art/scenes/mila_5.png`): Mila in her riding jeans and sports bra, leather jacket around your shoulders, both of you breathless and furious, foreheads almost touching under the scoreboard.
6. **Number One** (`art/scenes/mila_6.png`): Mila's adult scene in the arcade's back room, all rivalry and heat: she asks, you both say yes, and the fight turns into something else. Consensual throughout. Adult scene: write to your content plan.

### Brooke Steele (27), `brooke`, colour #FF9F43

Gym coach and ex-rugby captain. Thinks air hockey is cardio and you're the warm-up. She starts out hating you: she trained six months to take Mila's spot. You took it first. Plays a power style; her signature shot is the Power Strike.

Layers, in the order they come off: **Zip hoodie**, **Compression top**, **Gym shorts**.

Scenes (her mood goes from hostile to in love across them):

1. **Double Session** (`art/scenes/brooke_1.png`): Brooke in her compression top and gym shorts, towel over her shoulders, chugging water and glaring at you over the bottle.
2. **Fifty** (`art/scenes/brooke_2.png`): Brooke mid push-up beside the air hockey table, hoodie tied around her waist, looking up at you with pure competitive spite.
3. **Research** (`art/scenes/brooke_3.png`): Brooke on a bench in the arcade, replaying your matches on her phone, scowling at the screen and not at all embarrassed you caught her.
4. **Carry** (`art/scenes/brooke_4.png`): Brooke with your gym bag slung over her shoulder outside the arcade at night, pretending to be furious, clearly having fun.
5. **Spot Me** (`art/scenes/brooke_5.png`): Brooke on a weight bench behind the arcade in her sports top and shorts, you spotting the bar, both glaring, faces close, the tension thick.
6. **Final Rep** (`art/scenes/brooke_6.png`): Brooke's adult scene in the arcade's empty locker room after hours, all rivalry and heat: she asks, you both say yes, and neither of you backs down. Consensual throughout. Adult scene: write to your content plan.

### Lux & Nyx Moreau (24), `twins`, colour #3DE8FF

Twin sisters. Two paddles, one meter. They finish each other's insults. She starts out hating you: you knocked them out of the board's top three and laughed. It was a nervous laugh. They don't care. Plays a two paddles style; her signature shot is the Pull & Push.

Layers, in the order they come off: **Matching jackets**, **Matching crop tops**, **Matching skirts**.

Scenes (her mood goes from hostile to in love across them):

1. **Both Copies** (`art/scenes/twins_1.png`): Lux and Nyx in matching neon jackets, sitting on the air hockey table back to back, arms crossed, identical glares.
2. **Darts** (`art/scenes/twins_2.png`): The twins at the dartboard in crop tops and skirts, one mid-throw, one pointing at you, both smirking.
3. **Split** (`art/scenes/twins_3.png`): Lux and Nyx arguing nose to nose in front of the claw machine about which of them said it, while you try very hard not to laugh.
4. **Who First** (`art/scenes/twins_4.png`): The twins on either side of your booth, each stealing your fries, each pretending they can't stand you.
5. **Agree** (`art/scenes/twins_5.png`): Lux and Nyx on the arcade's rooftop at night in matching crop tops, sharing one jacket between them, waiting for you.
6. **Two Nights** (`art/scenes/twins_6.png`): Two separate adult scenes, one with Lux and one with Nyx, on different nights: each asks, each hears yes, and each finally drops the act. The twins are never in a scene together. Consensual throughout. Adult scene: write to your content plan.

### Roxie Blake (29), `roxie`, colour #FF5E7A

Party girl. Plays three drinks deep and still wins. Calls it a strategy. She starts out hating you: your win streak cost her a bar bet. A big one. Plays a chaos style; her signature shot is the Last Round.

Layers, in the order they come off: **Sequin jacket**, **Party top**, **Mini skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Tab** (`art/scenes/roxie_1.png`): Roxie perched on a bar stool by the air hockey table in a sequin jacket, cocktail in hand, pointing an accusing finger at you.
2. **Pinball** (`art/scenes/roxie_2.png`): Roxie on top of a pinball machine in her party top and mini skirt, mid-dance, sticking her tongue out at you.
3. **Soda Water** (`art/scenes/roxie_3.png`): Roxie in a booth with a glass of soda water and a straw, sequin jacket off, scowling at you over the rim and clearly enjoying herself.
4. **Nemesis** (`art/scenes/roxie_4.png`): Roxie walking you home under the neon signs, sober and steady, bumping your shoulder, still insulting you.
5. **Clear** (`art/scenes/roxie_5.png`): Roxie on the arcade's back steps at dawn in her party top and skirt, sober, fiddling with a bottle cap, actually looking at you.
6. **Last Round** (`art/scenes/roxie_6.png`): Roxie's adult scene at her apartment, both of you completely sober: she asks clearly, you both say yes, and the rivalry burns into something better. Consensual throughout. Adult scene: write to your content plan.

### Ada "Glitch" Kim (23), `ada`, colour #7CFF4F

Hacker. Runs the arcade's scoreboard server, and edits it when she's bored. She starts out hating you: your name keeps overwriting her edits on the board. She takes it personally. Plays a tricks style; her signature shot is the Ghost Pucks.

Layers, in the order they come off: **Oversized hoodie**, **Band tee**, **Plaid skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Patch** (`art/scenes/ada_1.png`): Ada in her oversized hoodie on the arcade floor with a laptop wired into the scoreboard, glaring up at you through her glasses.
2. **Feature** (`art/scenes/ada_2.png`): Ada leaning on the scoreboard cabinet in her band tee, panel open, cables everywhere, smirking.
3. **Outlier** (`art/scenes/ada_3.png`): Ada in a booth surrounded by printouts of your matches, highlighter in her mouth, hoodie off.
4. **Crash** (`art/scenes/ada_4.png`): Ada asleep on her keyboard in the arcade's back office in her band tee and plaid skirt, you draping her hoodie over her shoulders.
5. **Ping** (`art/scenes/ada_5.png`): Ada on the rooftop with her laptop closed for once, plaid skirt and band tee, neon reflecting in her glasses, waiting.
6. **Root Access** (`art/scenes/ada_6.png`): Ada's adult scene in her neon-lit apartment full of monitors, every screen switched off for once: she asks, you both say yes, and the rivalry finally reboots. Consensual throughout. Adult scene: write to your content plan.

### Lily Hart (22), `lily`, colour #FF6FD8

Sweet smile, frightening eyes. Decided on day one that you belong to her. She starts out hating you: you smiled at someone else. Once. Plays a obsession style; her signature shot is the Out of Sight.

Layers, in the order they come off: **Frilly cardigan**, **Ribbon blouse**, **Pleated skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Forever** (`art/scenes/lily_1.png`): Lily in her frilly cardigan, sitting on the air hockey table, hugging her knees and smiling at you a little too sweetly.
2. **Present** (`art/scenes/lily_2.png`): Lily by the lockers in her ribbon blouse and pleated skirt, a heart-shaped note behind her back, pouting.
3. **Normal** (`art/scenes/lily_3.png`): Lily on the arcade steps, cardigan round her shoulders, small and serious for once, holding out candy as a peace offering.
4. **Progress** (`art/scenes/lily_4.png`): Lily sharing a milkshake with you in a neon booth, ribbon blouse and pleated skirt, her eyes still intense but her smile honest.
5. **Asking** (`art/scenes/lily_5.png`): Lily on the rooftop at night in her ribbon blouse, holding her own hands to stop herself reaching for you, waiting for an answer.
6. **Found You** (`art/scenes/lily_6.png`): Lily's adult scene in her pastel apartment: she asks, waits, hears yes, and lets go of all the hostility at once. Consensual throughout. Adult scene: write to your content plan.

### Hana Mori (23), `hana`, colour #9F8CFF

Barely speaks above a whisper. Best win rate in the arcade, after you. She starts out hating you: you took the spot she spent two years working up the nerve to challenge Mila for. Plays a defence style; her signature shot is the Come Back.

Layers, in the order they come off: **Long coat**, **Knit sweater**, **Long skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Two Against One** (`art/scenes/hana_1.png`): Hana in her long coat, hood half up, peeking at you over the table with a sulky glare while Lily clings to your arm.
2. **Eventually** (`art/scenes/hana_2.png`): Hana in her knit sweater in the corner booth, mumbling insults into her sleeve, refusing to make eye contact.
3. **Observation** (`art/scenes/hana_3.png`): Hana on the arcade's back steps in her long skirt and sweater, hood down for once, cheeks red, glaring at her shoes.
4. **Page Three** (`art/scenes/hana_4.png`): Hana clutching a crumpled notebook to her chest in her knit sweater, Lily trying to peek over her shoulder, you laughing.
5. **Loud** (`art/scenes/hana_5.png`): Hana on the rooftop in her long coat, hood down, fists balled, having just shouted something embarrassing into the night.
6. **Come Back** (`art/scenes/hana_6.png`): Hana's adult scene in her quiet apartment, lamps low: she asks in a whisper, you both say yes, and all that shy fury finally comes out. Consensual throughout. Adult scene: write to your content plan.

### Vesper Nightshade (26), `vesper`, colour #B04FFF

Goth. Haunts the arcade's darkest corner and curses anyone who wins too loudly. She starts out hating you: you celebrated a goal next to her corner. Loudly. Plays a curses style; her signature shot is the Hex.

Layers, in the order they come off: **Velvet coat**, **Lace corset top**, **Black tulle skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Candle** (`art/scenes/vesper_1.png`): Vesper in her velvet coat in the arcade's darkest corner, black lipstick, candlelight on her face, glaring at you through the gloom.
2. **Doll** (`art/scenes/vesper_2.png`): Vesper on the arcade steps in her lace corset top, holding a little handmade doll out to you, pretending not to care.
3. **The Lovers** (`art/scenes/vesper_3.png`): Vesper in a booth with tarot cards spread out, one card held up to you, scowling, cheeks very slightly pink.
4. **Midnight** (`art/scenes/vesper_4.png`): Vesper walking with you between old stones under a full moon, coat around her shoulders, unexpectedly smiling.
5. **Uncursed** (`art/scenes/vesper_5.png`): Vesper on the rooftop in her corset top and tulle skirt, a black candle between you, neon purple behind her.
6. **Black Candle** (`art/scenes/vesper_6.png`): Vesper's adult scene in her candlelit apartment full of velvet and old books: she asks, you both say yes, and all the hostility finally burns down. Consensual throughout. Adult scene: write to your content plan.

### Celeste Vale (30), `celeste`, colour #F2F2FF

Three-time national champion. Plays pure air hockey. Thinks powers are for people who can't. She starts out hating you: your name is on top of a board that runs power-ups. To her, that's a stain. Plays a purist style; her signature shot is the Flash Step.

Layers, in the order they come off: **Team jacket**, **Champion's polo**, **Pleated tennis skirt**.

Scenes (her mood goes from hostile to in love across them):

1. **Nationals** (`art/scenes/celeste_1.png`): Celeste in her team jacket, champion's medals peeking from the collar, standing perfectly still at the table, looking down at you.
2. **Three Hundred** (`art/scenes/celeste_2.png`): Celeste alone at the table after hours in her champion's polo, a perfect line of chalk marks behind her, ignoring you on purpose.
3. **Form** (`art/scenes/celeste_3.png`): Celeste standing behind you at the table, adjusting your elbow, her tennis skirt and polo, very focused, very close.
4. **Busy** (`art/scenes/celeste_4.png`): Celeste on the arcade steps with her team jacket over her knees, a national team letter unopened beside her.
5. **Best** (`art/scenes/celeste_5.png`): Celeste on the rooftop in her polo and skirt, trophy in one hand, looking at it like it's suddenly not the most important thing.
6. **Champion** (`art/scenes/celeste_6.png`): Celeste's adult scene in her apartment lined with trophies, medals on a shelf for once forgotten: she asks properly, you both say yes, and the champion finally lets go. Consensual throughout. Adult scene: write to your content plan.

## Cup and championship scenes

| File | Title | Brief |
| --- | --- | --- |
| `art/scenes/cup_bronze.png` | Bronze Cup Night | The three regulars, mid-celebration in their league jerseys and not much else, crowd around you and the bronze trophy at the bar. |
| `art/scenes/cup_silver.png` | Silver Cup Afterparty | Afterparty in the lounge: the heroines in lingerie and party hats, a pile of silver confetti, everyone a little tipsy. |
| `art/scenes/cup_gold.png` | Gold Cup Champions | Group romance scene on the championship table after the Gold Cup. Adult scene: write to your content plan. |
| `art/scenes/finale.png` | Top Spot | Dawn after the championship: you and all nine of them crowded round the table under the board, your name in every slot, everyone exhausted and grinning. Celebration art, not an adult scene. |

## Shared

| File | Size | Notes |
| --- | --- | --- |
| `art/table/table.png` | 1920x1080 | Top-down playfield, exactly 16:9. Goals are on the left and right short edges, centred, 43% of the height wide. Centre line and circle. Neon arcade style. |
| `art/table/puck.png` | 128x128 | Light grey or white: the game tints it gold for your smash and her colour for her signature. |
| `art/table/paddle_player.png` | 256x256 | Your paddle, cyan. |
| `art/bg/lounge.png` | 1920x1080 | The after-hours arcade lounge. Used behind most screens (dimmed). |
| `art/bg/menu.png` | 1920x1080 | Title screen. Keep the left 40% calm: the menu buttons sit there. |
| `art/ui/logo.png` | 1200x450 | "Neon Puck" logo (working title), transparent. |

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
| Strip stages | 36 |
| Story scenes | 54 |
| Cup and championship scenes | 4 |
| Dialogue expressions | 9 to 63 |
| Paddles, puck, table | 12 |
| Backgrounds and logo | 3 |
| **Total** | **118 to 172** |
