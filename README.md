# Overdrive Angels: prototype v0.17.2

An 18+ arcade air hockey game in Godot 4.3, built the same way as Charm
Combo: one `Main.tscn`, every screen built in code, data in JSON, art found
by path with placeholders until it exists.

**The hook:** strip air hockey, told as a dark, deadpan comedy. Celeste, the
three-time national champion, walks into you at the Afterglow, spills your
beer and insults your shirt. There are ten names on the bar's board, so out
of pure spite you beat your way up it one rival at a time, three matches
each, win them over, and then face all ten back to back in the Top Spot
Championship. Everyone is an adult and everyone signed the waiver.

## Run it

Open this folder in Godot 4.3 and press F5. Window is 1280x800 and scales.

## Windows build (the main version)

```
godot --headless --path . --export-release "Windows Desktop" build/windows/OverdriveAngels.exe
```

That makes one self-contained 64-bit .exe with no installer. Create
`build/windows` first. For the game's icon and name to show on the file,
set `export/windows/rcedit` in Godot's Editor Settings to
[rcedit](https://github.com/electron/rcedit/releases) (on Linux and Mac also
`export/windows/wine`). The .exe isn't code-signed, so Windows SmartScreen
warns the first time. Saves are in `%APPDATA%\NeonPuck`; browser saves are
separate and don't carry over.

## Android APK

`export_presets.cfg` has an Android preset (landscape, arm64 + armv7,
package `com.neonpuck.prototype`). On a phone you steer with a
floating joystick or by sliding a finger; tap POWER to use your power.
The back button works like Esc.

```
godot --headless --path . --export-release "Android" build/android/unsigned.apk
python3 tools/sign_apk.py build/android/unsigned.apk build/android/OverdriveAngels.apk
```

`tools/sign_apk.py` signs with APK Signature Scheme v2 (Android 7 and up)
using only Python, for machines without the Android SDK. Godot still wants
an SDK path in Editor Settings; any folder with `platform-tools/adb` and
`build-tools/<ver>/apksigner` files passes the check when the preset is
unsigned. With the real SDK installed you can set `package/signed=true`
instead. Keep the same key file between builds or phones refuse the update.

Controls: the paddle follows the mouse (WASD / arrows / left
stick also work). Click the table, press Space or A, or tap POWER to use
your power when your Heat is full. Esc pauses.

## What's new after v0.17.1: every power comes from a girl

- **You start with no power.** Win all three of a girl's matches and you learn hers; nothing unlocks by level any more. Sticky, Smash, Magnet and Slow-mo are gone from the roster, the level-up rewards and the tutorial. Old saves that had one picked switch to the first girl's power they've won.
- **Smash is gone, Power Strike stays.** They did the same job. Power Strike is Brooke's, and yours hits as hard as Smash did (`STRIKE_YOURS` in `scripts/game/PuckSim.gd`); hers is unchanged.
- Until Mila is won over, the Heat bar and POWER button are hidden in matches, and Energy Drink, Hype Track and Second Wind can't be brought.
- The gear bonus called Smash is now **Shot speed**. It speeds up the powers you fire as a shot, like Power Strike.
- Sticky, Magnet and Slow-mo still exist in `MatchRules.use_power` for the tests (`power=` in `tools/balance_test.gd`).

## What's new in v0.17.2: 3D gear in the Pro Shop

- **All 19 pieces of gear are modelled in 3D**, with real materials and the game's pink and cyan light on them: felt and stitching, carbon fiber, brass, neon tubes. "None" is a key ring with nothing on it.
- **Each item stands in a lit display case.** The light is the color of its stars (one is steel, five is pink), stats are easier to scan, every card is the same height, and the picture grows a little under the mouse.
- `tools/gear3d/render.py` draws `art/ui/gear/*.png` with Blender's Python module; `--draft` is quick. `tools/make_icons.mjs` still draws the other icons.
- Also in this version: Mila's harder last match, Brooke's knockback that stays, every power shot coming from a girl, and no more background seams on wide windows.

## What's new in v0.17.1: the twins are two people

- **Lux and Nyx each have their own dialogue box**, with her name on it: lavender for Lux, dark red for Nyx. In a match they take turns in the bubble too.
- **Buttons, menus and match text say "them"** for the twins ("Challenge them"). Everyone else keeps "her". A heroine with `plural` in `data/heroines.json` gets this; the words are in `PLURAL` in `scripts/UI.gd`, and new match or menu text about a girl should go through `UI.about()`.
- `tools/plural_test.gd` checks the wording: `godot --headless --path . -s tools/plural_test.gd`.

## What's new in v0.17.0: dialogue that sounds like people

- **All the dialogue is rewritten**: the opening, all 30 matches, the championship, the 320 in-match lines and every girl's tagline. The plot, the choices and the running jokes are the same.
- The lines were too short and too clever, and every scene ended on a zinger. Now people ramble, mishear each other and stop mid-thought, and each girl has her own way of talking. There's about 75% more text to read.
- `docs/DIALOGUE_STYLE.md` has the list of AI writing tells, the voices and the sources. `tools/dialogue_test.gd` checks that every line fits and avoids the banned phrases: `godot --headless --path . -s tools/dialogue_test.gd`.

## What's new in v0.16.1: one scene per girl, at the end

- **A girl's scene only comes after her third and last win.** The scene cards after the first and second wins are gone (20 of them). Those wins play their dialogue and go back to the roster.
- The gallery, roster, result screen, How to play and the art list follow: one scene per girl, `art/scenes/<id>_6.png`. Cup scenes and the championship picture are unchanged.
- `tools/scene_test.gd` wins all 30 story matches through the real screens and checks this: `godot --headless --path . -s tools/scene_test.gd`.

## What's new after v0.16.0: Mila's last match

- **Mila's third story match is a real fight.** She moves faster, reacts sooner, misreads fewer shots, swings harder and aims at the side you leave open more often. Her first two matches, and Mila in cups, pickup games and the championship, play as before.
- The test player (60 matches each, Normal) won 78% with a mouse and 63% on a phone before; now 50% and 48%, about the same as Brooke's last match.
- The numbers are `story_stats` in `data/heroines.json`: one entry per story match, and any girl can have them. `tools/rules_test.gd` checks they stay out of the other modes.

## What's new in v0.16.0: report a problem

- **F8 opens "Report a problem"** on any screen, and so do a button on the title screen and one in the pause menu. The player picks Bug, Text mistake or Idea, writes, and presses Send. A running match pauses first.
- A report is the player's text, a picture of the game, the end of the log, the version and the kind of computer. It arrives as an email through the server in the bug report kit. The PRIVACY part of the Credits screen says so.
- **It is off until `ADDRESS` at the top of `autoload/BugReport.gd` is filled in** with the address the kit's `deploy.cmd` shows, plus `/report`. Until then the buttons and F8 do nothing.
- The Android build now asks for internet access, for these reports only.
- `tools/report_test.gd` checks it against a stand-in server on your own computer: `godot --headless --path . -s tools/report_test.gd`.

## What's new in v0.15.6: passives that grow

Each girl's passive gets stronger in her second and third matches (the championship uses the third). A banner names it while the match counts in, and its hover card lists what each match adds.

- **Nova, Wormhole**: from match 2 the walls beside the goals are portals too, so a miss at one end comes back in from the other. In match 3 every trip also speeds the puck up 15%.
- **Brooke, Shoulder Check**: 1.6x, then 2.2x as hard, with a shock wave and a shake to match. Your paddle stays where the push leaves it and the mouse or finger moves it on from there (`tools/knockback_test.gd` checks it).
- **Roxie, Tipsy**: the table tips from side to side and the puck rolls to the low side.
- **Ada, Glitch**: lag spikes. The puck freezes on screen, then jumps to where it really is. Never when it's close to your paddle.
- **Lily, Clingy**: a stronger pull, with a visible beam from her paddle to the puck.
- **Hana, Third Wheel**: Lily's paddle on your side gets bigger and faster.
- **Vesper, Withering**: your Heat drains faster, with a beam to show it, and in match 3 some of it fills her meter.
- The twins stay as tuned in v0.15.5. Mila and Celeste have no passive.
- The numbers are `passive_by_match` in `data/heroines.json`, the texts `passive_grows`. `tools/passive_test.gd` checks them.

## What's new in v0.15.5: harder twins, puck colors, meters

- **The puck shows which twin hit it**: white after Lux, black after Nyx, with a white ring and a glow so it stays easy to see. Lux's caught-and-fired shot is white too; it used to be cyan, your color.
- **The twins are harder and smarter.** They stopped chasing the puck into their own net (from about 0.9 to 0.3 own goals a match), read and react better, and Nyx stays out of Lux's shots. When Lux catches the puck she fires at whichever side you leave open, straight or off a wall. A little easier on the touch joystick.
- **Her meter fills faster** for girls later in the game and in each girl's later matches (`power_meter` in `data/heroines.json`).
- **Last Round** only turns the puck at your goal. It no longer changes what Space does.
- **Girls you haven't reached** show ??? for their powers on the roster and the power strip.

## What's new in v0.15.4: the twins use their powers with sense

- **Never both at once**: Pull and Push used to fight over the puck. Now one waits until a second after the other has ended.
- **Only when it helps**: Lux keeps her Pull for a shot that is about to beat her. Nyx keeps her Push for a shot passing her on its way in, or for a puck in front of her with an open lane to your goal. A full meter waits for its moment.
- `tools/twins_test.gd` plays the twins against a human-like bot, checks the powers never overlap, and with `dud=1` shows what each one changes.

## What's new in v0.15.3: the twins in black and white, a clear floor

- **Lux plays white and Nyx plays black**: their mallets, power meters, sparks and power waves. Nyx's black mallet has a light rim so it stands out on the dark table.
- **Nothing stands behind the table any more**, in every match: the walls, the mural and the AFTERGLOW sign are gone, and the grid floor runs off into the dark.

## What's new in v0.15.2: a smoother, tougher Brooke

- **The girls' pictures move smoothly** on the pause card and result screen. Godot snaps controls to whole pixels, so the slow breath came out as 1 px hops. A small shader in `scripts/HeroinePortrait.gd` now moves the picture inside its frame: chest and shoulders breathe, the head sways a little, the waist stays put.
- **Brooke plays better**: faster paddle, quicker reactions, better reads and aim, a shorter wind-up (her `stats` in `data/heroines.json`).
- **Her power meter fills about twice as fast.**
- **Shoulder Check hits harder in each of her matches**: normal in the first, 1.5x in the second, 2x in the third and the championship (`passive_by_match`).

## What's new in v0.15.1: hover to learn, her meter in view

- **Point at a power icon and a card explains it** straight away: its name, whose it is, and what it does. It works for a girl's power and passive (roster, loadout, pause card), your own powers on the power strip and loadout, and the power-ups in a match. Code: `scripts/InfoTip.gd`.
- **Her power meter stays on screen** during the match, in the top left corner of the table, and pulses when her power is ready. The twins have one each. Celeste has none until the match where she uses her power.

## What's new in v0.15.0: new icons

- **Every icon is redrawn** in one style, from the menu tiles and app icon down to the button glyphs, tips coin, hearts and cups. All of it is original vector art in `tools/icons/`; `node tools/make_icons.mjs` turns it into the PNGs (it needs Playwright).
- **Every power has its own icon** (`art/ui/powers/`), including Lux's Pull and Nyx's Push. New ones: the girls' passives (`art/ui/passives/`) and all 19 pieces of gear (`art/ui/gear/`).
- **They show up in more places**: bigger on the power strip, on every girl's roster and pause card, on the loadout, in the match announcements, and on the result screen when you learn a power. The power-ups you brought are icons in the match's top bar; hover for what they do.
- Icons import with mipmaps and the project's default texture filter uses them, so large files stay clean at small sizes.

## What's new in v0.14.1: Back works in the Pro Shop

- **Back and Esc leave the Pro Shop when you opened it from the loadout screen.** They did nothing there before. You return to the same match with your power-ups still picked.
- `tools/back_test.gd` checks every way into the shop: `godot --headless --path . -s tools/back_test.gd`.

## What's new in v0.14.0: Smash hits back, first to 3

- **Smash knocks her paddle away.** Get it on target and her paddle is flung back and out of control for 0.6 seconds while the puck glances past. Blocking a Smash no longer gives her Heat, and it leaves your paddle faster. Tune it with the `SMASH_*` constants in `scripts/game/PuckSim.gd`.
- **Every match is first to 3**: story, pickup games, cups and the championship (`target` in the two data files).
- **Hearts fit the shorter match.** Her first two layers have 1 heart each and the last has 2 (`LAYER_HEARTS` in `scripts/game/MatchRules.gd`), so a plain 3-goal win takes two layers and the last needs a power goal or the Spotlight power-up.
- **Girls' powers show how to get them.** They still unlock only by beating all three of her story matches; the locked buttons now count your wins (0/3).
- `tools/rules_test.gd` checks these rules: `godot --headless --path . -s tools/rules_test.gd`.

## What's new in v0.13.0: Windows desktop version

- **A Windows game** instead of a browser page: the "Windows Desktop" preset exports a single .exe. The browser and Android presets are still there.
- **Fullscreen from the start.** F11 or Alt+Enter switches to a window and back, and the choice is remembered.
- **Follows your monitor's refresh rate.** The 60 fps cap now only applies to phones and the browser.
- **Mouse stays in the game** during a fullscreen match, so a fast swing can't slip onto a second monitor. Alt-Tab pauses the match.
- **Touch-screen laptops get the mouse layout**, and the touch settings are hidden on desktop.

## What's new in v0.12.3: her card is in the pause menu

- **The match screen is just the table.** Her picture, hearts, outfit and signature meter moved to the pause menu, and the table fills the space they left. The warning when she readies her signature stays.
- What she says in a match shows in the score bar, or in its own line above the table on upright phones.

## What's new in v0.12.2: Roxie's drinking scene

- **After you beat Roxie the first time**, Gary cuts her off and the two of you drink your way through the cabinet under the sink: three "cocktails", three sobriety tests you win by failing, and a choice in the middle. Her second match picks up from that night.
- Her first gallery picture is now "Pour Femme" (`art/scenes/roxie_1.png`, not drawn yet); the new brief is in `docs/ART_LIST.md`.

## What's new in v0.12.1: silhouettes and skipping

- **Locked girls are silhouettes.** On the roster, a girl you haven't unlocked shows only as a dark outline edged in her colour (`silhouette` in `scripts/HeroinePortrait.gd`). Her first gallery picture stays locked too. Girls who turn up in someone else's story before that, like Celeste in the opening, are still drawn normally there.
- **Skip scene.** The skip button in dialogue is now finger-sized, also on upright phones, and jumps past the whole conversation, open choices included.
- **Story dialogue: on / always skip** in Settings goes past every conversation without showing it.

## What's new in v0.12.0: new story

- **The whole story is new**: a dark, deadpan comedy told in short lines, with about 1,340 lines of dialogue (it was 237) and 320 new in-match taunts. No narrator: people just talk.
- **The plot:** Celeste shoulder-checks you, spills your beer and insults your shirt, so you pay sixty dollars to beat your way up a ten-name board. Mila is tenth, Celeste is first. Each girl's story runs across her three matches, and side characters (Gary, Brandon the pitbull, Craig, Kyle in the wall) carry over between them.
- **Choices.** The opening and every girl's second match have a choice with its own lines. It changes the conversation, not the outcome. In `data/heroines.json` a choice is a line with `"who": "choice"` and `options`; side characters are `"who": "extra"` with a `name`.
- **Nova plays in the championship.** She was missing from the rounds even though it was billed as all ten.
- Existing saves see the new opening once. Matches you already won don't replay their dialogue; reset progress in Settings to read everything from the start.
- Every character is an adult and every romance scene is asked for and agreed to. All-ages mode stars out the swearing, but the jokes themselves stay adult.
- Scene ids and art paths are unchanged; their titles and briefs follow the new story.

## What's new in v0.11.0: the girls' art

- **Drawn art for everyone except Ada** on the roster, loadout, dialogue, match and result screens. Mila's picture is a new cut-out without the yellow outline. Ada keeps her placeholder.
- **Two faces each** (Mila has one): a calm or cross one and a smile. Expressions that aren't drawn yet use the closest one (`EXPRESSION_STANDINS` in `scripts/ArtAssets.gd`). In a match she smiles for a moment when she scores.
- **Same outfit at every strip stage**, as with Mila so far, until `stage_0..3.png` exist.
- **One picture per expression.** Cards and match portraits are framed from the dialogue art, so `card.png` is optional.
- **`tools/cut_girls.py`** cuts out the artist's files. `CAST` at the top says which drawing is which girl.

## What's new in v0.10.2: slide to steer

- **Two touch controls.** Settings and the pause menu have **Touch control: Joystick / Slide finger**. Joystick is the floating stick from before, and stays the default. With Slide finger, the paddle copies your finger's movement from anywhere on the screen, so your thumb never has to cover it; lift and put it down somewhere else and the paddle doesn't jump.
- **Slide speed** (Slow to Very fast) sits next to it in Settings. The paddle moves at full mouse speed with this control, so the girls don't slow down for you the way they do for the joystick.
- **Fixed:** lifting your thumb while the game was paused made the first touch after it do nothing.
- **Fixed:** the pause menu sat in the top-left corner; it is centred over a dimmed table again.

## What's new in v0.10.1: new name

- **The game is now called Overdrive Angels** (it was Neon Puck). The window and tab title, app name, age check, credits, menu sign and docs all use it. The menu sign is still switched off (`SHOW_TITLE` in `scripts/screens/MenuScreen.gd`).
- **Old saves keep working.** Two internal names stay as they were on purpose: the save folder (`config/custom_user_dir_name="NeonPuck"` in `project.godot`) and the Android package (`com.neonpuck.prototype`). Changing either would make players start over.

## What's new in v0.10.0: smarter girls, livelier table

- **New AI** (`scripts/game/AIBrain.gd`). Each shot you hit gets one honest misread from her, bigger for fast shots and banks, instead of a perfect prediction. She goes round the puck rather than through it, winds up before a big hit (watch her paddle rear back), aims at the side you leave open and sometimes fakes. New per-girl stats in `data/heroines.json`: `read`, `strike`, `craft`, `windup`, `fake`.
- **A real difficulty curve.** Before, Mila beat an average player as badly as Celeste did. Now the story climbs from Mila to Celeste. On the touch joystick she matches your slower paddle, she eases off a little when she is far ahead, and after two or more losses in a row to the same match she loosens up. None of that applies on Hard.
- **Fairer goals.** A shot that goes in off her paddle is your goal (it used to say "own goal"), and a power shot she only half stops still counts as a power goal. The same goes for her.
- **New look** (`scripts/TableFX.gd`): moulded paddles and puck, light from the puck, paddles and rails on the table, ripples from hits, rails that run from your colour to hers and flash where the puck hits, one smooth trail. All of it is drawn in the table's own shaders, so it shows on Low graphics too.
- **New animation:** paddles lean, pop and flash; the puck spins, stretches, tips into the goal and drops back in; the camera follows the puck and punches in on power shots; the hardest hits freeze for an instant; the winning goal gets confetti and a camera push while the house sign goes dark; her portrait breathes and reacts to goals.
- **Fixed:** the Silver and Gold cups asked for story matches that no longer exist since the cut to three per girl.
- **Test tools:** `tools/balance_test.gd` plays a human-like bot (`tools/HumanBot.gd`: phone, mouse or expert) against every girl; `tools/playthrough_test.gd` plays the whole game with it. `tools/pack_web.py` packs the web export for the playable page.

## What's new in v0.9.0

- **Mila's art everywhere:** her match portrait, the result screen and scene views now use her art instead of the grey placeholder figure (any girl without match art falls back to her card or dialogue art).
- **Calmer match screen:** her outfit is one short row of names (hover for what each layer does), the signature explanation moved to a tooltip and to the hint bar when she arms it, idle tips fade after the first 8 seconds, and phones show only the round POWER button. Her portrait is bigger. The open-world joke in Mila's first match is unchanged.

## What's new in v0.8.9

- **Loads about a third faster.** The phone now downloads about 20 MB instead of 32 MB. The five music tracks are re-encoded at a lighter quality (12 MB down to 5 MB). Mila's art and two tutorial pictures use lossy compression. The game data went from 16.4 MB to 7.8 MB. The rest is the Godot engine itself (about 10 MB), which every Godot web game carries.

## What's new in v0.8.8

- **Mila's art on her roster card** (`art/heroines/mila/card.png`) over a small sunset in her colour, and on the loadout screen.
- **Chrome shouts:** GO!, GOAL!, SMASH GOAL!, BANK SHOT GOAL! and YOU WIN! pop in as big slanted 80s chrome.

## What's new in v0.8.7

- **Music works on phones again.** v0.8.6 added an audio bus with an analyser at run time, and phone browsers went silent. The bus is gone. The beat pulse still follows the synthwave tracks by their tempo, and the classic tracks just glow steadily.
- **Mila's first real art:** her dialogue sprite (`art/heroines/mila/vn_neutral.png`), cut out from the artist's file. It shows for every one of her expressions until more arrive.

## What's new in v0.8.6

- **The table pulses with the music.** The rails, goal ends and the neon strip under the table flash on every beat. The synthwave tracks use their exact tempo (100 and 120 BPM). The classic tracks follow the bass level from a small analyser on the new Music bus. It only changes a few material colours each frame, so it costs nothing extra on phones.

## What's new in v0.8.5

- **Three matches per girl.** Each story keeps its first match, its turning point and its finale (scenes included); match levels and cup requirements were rescaled to fit, and her mood ("Hates you" ... "Yours") now spreads over three wins.
- **Synthwave skybox.** The title-screen table now stands out in the open under a synthwave sky: striped sun, wire mountains, a neon city, palms and a grid floor running to the horizon (`tools/make_sky_panorama.py`, all static). The loading screen got the same treatment (`tools/make_loader.py`).
- **Twins rework.** Lux (Pull) keeps goal and Nyx (Push) plays up the table, and each has her own power meter on the HUD.
- **Puck after a goal** waits still on its spot (paddles stop against it instead of shoving it) and play resumes sooner (1.1 s).
- **Mila is a little easier**: slower, reacts later, aims looser.

## What's new in v0.8.4

- The title block on the main menu (sunset, NEON/PUCK sign, tagline) is hidden while its look is reworked. It's still in the code: set `SHOW_TITLE` in `scripts/screens/MenuScreen.gd` to bring it back.

## What's new in v0.8.3: floating joystick

- **On phones the joystick appears wherever you put your thumb**, centred under it, and disappears when you lift it. The POWER button, Pause and the view button still work as normal, and a second finger doesn't move the stick.

## What's new in v0.8.2: smoother on phones, story order

- **Phone performance.** The frame rate is capped at 60 (phones with 120-185 Hz screens were drawing two or three times as many frames). The synthwave backdrop is now drawn once instead of every frame. New **Graphics: High / Low** setting: Low renders the 3D at half resolution without glow and keeps the backdrop still. Phones start on Low.
- **Girls in order.** Each girl opens only after you win over the one before her (all of her matches). Test mode still opens everyone, and a girl you'd already started on stays open.

## What's new in v0.8.1: synthwave

- **Original synthwave soundtrack.** Two new tracks, composed and synthesized for the game in code (`tools/make_synthwave.py`), so they need no licence: "Afterglow Drive" (100 BPM, menus and story) and "Overdrive Hearts" (120 BPM, matches), with gated-reverb snares, galloping bass, detuned pads and arps. Settings has a **Soundtrack: Synthwave / Classic** switch to go back to the old tracks.
- **Retrowave look.** A striped sunset sun, wireframe mountains, swaying palm silhouettes and stars behind every screen; the title screen puts the sun behind the sign and turns PUCK into slanted 80s chrome; the 3D lounge has a sunset mural on the back wall.
- **Free synthwave music shortlist** in `assets/FREE_ASSETS.md` (licences checked) for tracks to try next.

## What's new in v0.8.0

- Loading screen: a bouncing neon puck over a glowing floor line, with a progress bar (web/loader_head.html, set as the web export's head include).
- Main menu: big icon tiles in a slanted bar along the bottom over the live table, with PLAY raised in the middle. The icons are in art/ui/menu/, and the artist brief is docs/ART_BRIEF_MENU.md.
- First-play tutorial: a paged panel (picture plus text, 4 pages) before your first match. You can open it again from How to play.
- First story match against Mila only: a deliberately over-the-top open-world HUD. It has a compass strip, a minimap with question marks and fog, a quest tracker ("Defeat the Girl", "Use spacebar power 0/67", "Collect Neon Feathers"...), XP popups on every touch and a stream of pointless notifications.

## What's new in v0.7.1

- Portrait phones: the table stands on end (your goal at the bottom) and fills the screen in both views. Her info becomes a strip across the top, the joystick and POWER button sit in the bottom corners, and turning the phone mid-match re-lays the screen out.
- The top view now fits the whole table at any screen shape.

## What's new in v0.7.0

- New girl: Dr. Nova Lindqvist, a physicist, between Vesper and Celeste.
  - Passive, Wormhole: the top and bottom walls are portals. The puck leaves through one and comes back through the other at the same speed, and she aims shots through them.
  - Signature, Remote Control: for 5 seconds whoever uses it steers the puck itself instead of their paddle, and paddles barely push it. Win her over to learn it.
- The finale is now all ten girls.
- Menu redesign:
  - The title screen is an attract mode, with the real table playing itself behind a flickering neon sign.
  - The main menu is a lit list, and PLAY shows who is next.
  - Panels and buttons have cut corners, there's a synthwave grid behind every screen, and menus have hover and confirm sounds.
- Free assets: the Monoton and Rajdhani fonts (OFL) and more Kenney sounds (CC0). They are listed in assets/FREE_ASSETS.md.

## What's new in v0.6.6

- Power Strike is weaker: her paddle gets knocked back less and the shot bends more on contact.
- Hex lasts 4.5 seconds (was 3) and slows the paddle much more.
- Out of Sight: the puck stays hidden from her, but you see a faint cyan ghost of it.
- Touch: the power list has bigger buttons, arrow buttons and finger-drag scrolling.
- The table fills more of the screen in both camera views.

## What's new in v0.6.5

- Touch: the joystick is bigger and sits at thumb height on the left side of the table view, and a big round POWER button sits on the right side.
- Settings: "Test: unlimited power" keeps your power meter full.

## What's new in v0.6.4

- Touch joystick is slower and smoother: how far you push sets the speed, it accelerates gently, and Settings has a Touch joystick speed choice (Slow, Normal, Fast, Very fast). Normal is under half of full paddle speed.

## What's new in v0.6.3

- Widescreen: wide windows and phones fill the screen. In a match the table gets wider; other screens sit centred.
- Bigger touch joystick that floats: its base jumps to wherever your thumb lands in the bottom-left corner, with a softer response curve for small moves.

## What's new in v0.6.2

- Real sound effects from Kenney's CC0 packs (Impact, Interface, Digital Audio, Sci-Fi), with random variants for hits and walls.
- Neon sparks in the hitting paddle's colour fly off every hit, the puck glows and trails in the last hitter's colour, and fast or powered shots leave embers.

## What's new in v0.6.1

- Power effects: waves flow in to a paddle that pulls (Magnet, Lux's Pull, Come Back) and out from one that pushes (Repel, Nyx's Push). Hits throw sparks, goals burst, power shots and goals shake the screen.
- New sound effects for every power, made in code by tools/make_sfx.py. To replace one, drop a real file with the same name into audio/sfx/ (.ogg or .wav).
- Power icons (replaced by our own in v0.15.0).
- Paddles on the same half now bump into each other instead of overlapping (the twins, and you and Lily).
- Touch screens get a joystick in the bottom-left of the HUD.
- Test mode (Settings): play any girl's match straight away.

## What's new in v0.6

- The full roster: ten girls. After Mila come Brooke (sport), the twins Lux & Nyx, Roxie (party girl), Ada (hacker), Lily (yandere), Hana (shy), Vesper (goth), Nova (scientist) and Celeste (purist champion).
- Every girl has a passive rule and an active power: Shoulder Check / Power Strike, Two Paddles / Pull & Push, Tipsy / Last Round, Glitch / Ghost Pucks, Clingy / Out of Sight, Third Wheel (Lily plays on your side against you) / Come Back, Withering / Hex, and Celeste's Flash Step, which she only uses in her last match.
- Win a girl over and you learn your version of her power (the twins teach Repel).
- Finale is now the Top Spot Championship: all nine, back to back, at level 20.

## What's new in v0.5

- New setup: you walk into the Afterglow and Mila, a biker who has held
  number one on the high-score board for two years, mocks you. You vow to
  take her spot. Mila is rewritten as that arrogant biker (hostile to a
  consensual hookup across her six matches). The other six girls are
  unchanged for now and still carry the old "night manager" story.
- Starter power **Sticky** (costs a third of the Heat meter): Space turns
  your paddle sticky, the puck sticks on contact, Space again launches it.
  Smash now unlocks at level 2, Magnet at 3, Slow-mo at 5.
- Mila's signature is **Burnout**: for 6 seconds her goal shrinks and yours
  widens (the sim's goal mouths and the 3D rails both change).

## What's new in v0.4

- The match table is 3D (`scripts/Table3D.gd`): lounge floor, walls and a
  neon sign, the table, paddles and puck, all neon. Switch any time between
  a top view and a player view (standing behind your goal) with V, C, Tab or
  the VIEW button; the choice is saved. Mouse and touch steer the paddle in
  both views (a ray from the camera onto the table top), and the arrow keys
  turn with the view. The physics is unchanged: `PuckSim` is still 2D.
- Placeholder textures in `art/3d/` (`tools/make_3d_placeholders.py`);
  `docs/ART_LIST_3D.md` is the brief for the artist.

## What's new in v0.3

- Clicking now advances dialogue (the screen host swallowed clicks before).
- A slower table: lower puck top speed, more friction, slower power shots
  and a longer pause after goals; her paddle slows to match.
- Three new heroines: Rin (DJ, Stutter), Tess (bouncer, Knuckleball) and
  Ivy (head office's closer, Phantom). The roster scrolls sideways and the
  championship is now all seven back to back, first to 5.
- Two powers only you get, unlocked by level (Magnet at 3, Slow-mo at 5,
  in `progression.json` "powers"). Pick one on the roster in place of your
  smash; Space with full Heat fires it. MAGNET pulls the puck to your
  paddle and holds it (Space again flings it); SLOW-MO slows the puck and
  her paddle for 3.5 seconds while you keep full speed.
- `export_presets.cfg` has a Web preset (no threads, so it runs without
  special server headers).

## How it plays

- **Pure physics, zero dice.** Where and how hard you hit is where the puck
  goes. Her only randomness is which spot of your goal she aims at.
- **Heat → Power.** Hits, saves and goals fill your Heat (bank goals most).
  Full Heat fires the power you learned from a girl.
- **Composure → layers.** She has 2 Composure per layer. Each goal you score
  knocks off 1; a smash that scores knocks off a whole layer. Her goals win
  back 1 Composure, never a layer.
- **Stripping weakens her.** Every layer carries a stat (paddle speed,
  paddle size or reactions), shown on her card. Landing smashes early makes
  the rest of the match easier, so the reward and the strategy are the same
  thing.
- **Signature shots.** Each heroine has one (Mila: Bullet, Juno: Ricochet,
  Kat: Slingshot, Sable: Hook). It's announced when she arms it, it's always the same shot,
  and her card tells you how to stop it. Block it for Heat; let it in and
  your Heat drains.
- **Hostile-to-love story.** Ten rivals, 3 matches each, from "Hates you" to
  "Yours", shown on her roster card. They open in order, and winning over all
  ten opens the Top Spot Championship: all ten back to back, then the epilogue.
  A prologue sets it up, dialogue plays before and after every match, and
  she taunts or reacts in a speech bubble during play (hostile lines in
  her first match, warmer ones after).
- **Learn their shots.** Win a heroine over completely and she teaches you
  her signature shot; pick it as your power shot on the roster.
- **Light grind.** Matches pay XP and tips.
  Levels gate only the *next story match*; her scene unlocks the moment
  you win her last one. Story wins earn most of the XP you need, and the last
  few gates ask for a pickup game or a cup.
- **Pro Shop.** Four gear slots (paddle, glove, sneakers, lucky charm), up
  to 5 tiers each, adding speed, size, hit power, Heat gain and smash speed.
- **Power-ups.** Seven one-match boosts (full Heat start, bigger paddle,
  she strips faster, Heat fills faster, her signature charges slower,
  speed and power, a Heat refill at her match point). 1 to 3 slots by level,
  picked on the loadout screen before each match.
- **Pickup games.** First to 3 against anyone you've unlocked, with a win
  streak bonus.
- **Cups.** Bronze, Silver and Gold: pay the entry, win 3 or 4 rounds in a
  row as opponents sharpen, take the prize and a cup scene.
- **Short matches.** Every match is first to 3.
- **All-ages mode** in Settings for a separate SFW build (uses `*_sfw.png`
  art when present).

## What it fixes from the Tennis Angels research

| Complaint | Here |
| --- | --- |
| Luck-based matches, "slot machine" shots | Deterministic physics; no hidden rolls on your shots |
| AI returns everything | She sees the puck late (`reaction`), has a capped paddle speed and acceleration, and gets weaker per layer |
| 30-minute matches | First to 3 |
| Grind gates scenes | Levels gate only the next story match, never a scene; her scene unlocks at once on her last win |
| Finished too fast / not enough to do | About 2.5 to 3 hours of story alone (28 story matches), plus a shop, power-ups, cups and pickup games |
| Story hidden in the gallery | Dialogue plays before and after every match, in the main flow |
| Too few scenes, too short | 3 strip stages per match plus a scene at the end of each girl's story: 14 scenes (10 story, 3 cups, 1 finale) and 40 strip stages across 10 heroines, easy to add more in JSON |
| Unappealing protagonist | Faceless player; the camera stays on the heroines |
| Non-consensual framing | They hate you, but everyone signed the league rules; the hostility is comedic and consensual |
| Liked: girls who dislike you at first | Every heroine starts hostile with her own grudge and is won over across 4 matches |
| Liked: each girl plays differently | Speed, banks and curves styles, each with a signature shot and a counter-tip |
| Liked: depth to learn | Learn each girl's signature shot when you win her over |
| Liked: shop, gear, tournaments | Pro Shop with 4 gear slots and 5 tiers, power-ups, three cups |
| Liked: comedy | Rewritten dialogue plus in-match taunts and reactions |
| Liked: separate all-ages build | All-ages mode switch |
| Difficulty | Story / Normal / Hard any time, plus a Story-difficulty rematch button after a loss and an unlock-all gallery |

## Files

| Path | What |
| --- | --- |
| `data/heroines.json` | Heroines, stats, outfit layers and their effects, signature shots, match targets and levels, all dialogue, scene briefs and the finale. Edit freely. |
| `data/progression.json` | XP curve, rewards, gear, power-ups, cups. Edit freely. |
| `scripts/game/PuckSim.gd` | The table as plain math (no nodes): puck, paddles, walls, goals, Heat, power shots |
| `scripts/game/AIBrain.gd` | Her paddle: defend, attack, banks, signature arming |
| `scripts/game/MatchRules.gd` | Score, Composure, stripping and stat drops |
| `scripts/screens/*.gd` | Age gate, menu, how to play, roster, loadout, Pro Shop, cups, dialogue, match, results, scene viewer, gallery, settings |
| `scripts/ArtAssets.gd` | Every art path the game looks for |
| `scripts/HeroinePortrait.gd` | Her art, or the placeholder figure |
| `scripts/Table3D.gd` | The 3D table, cameras and mouse-to-table mapping |
| `docs/ART_LIST_3D.md` | Textures and models for the 3D table, with sizes and the look |
| `docs/ART_LIST.md` | Everything to commission, with paths, sizes and briefs (regenerate with `python3 tools/gen_art_list.py`) |
| `tools/sim_test.gd` | Headless balance check (bot vs every heroine at every difficulty) |
| `tools/touch_test.gd` | Headless check of the joystick and slide touch controls |
| `tools/playthrough_test.gd` | Headless playthrough: a bot plays the whole game and it prints the time |

## Balance check

```
godot --headless --path . -s tools/sim_test.gd -- games=12 bot=weak
```

`bot=weak|normal|strong` sets how good the stand-in player is.

```
godot --headless --path . -s tools/playthrough_test.gd -- bot=normal side=0
```

plays the whole story (`side=0`: story only, ignoring level gates; `side=1`:
respects gates, buys gear, plays cups and pickup games) and prints the time
with 4.5 s per dialogue line and 25 s per scene. It's a bot,
not a person, so treat it as a sanity check; real playtests should set the
final numbers. Tuning knobs: her stats and layer values in
`heroines.json`, the difficulty table at the top of it, `GOAL_W`,
`FRICTION` and `HEAT_MAX` in `PuckSim.gd`.

## Debug launch options

After `--` on the command line: `screen=menu|roster|vn|match|result|scene|gallery|settings|howto`,
`screen=shop|cups|prematch` too, `id=mila|juno|kat|sable`, `m=0..5` (match), `all=1 lv=12` (unlock everything, no save), `stage=0..3`, `autoplay=1` (a bot
plays you), `speed=4` (fast-forward), `shot=out.png delay=2` (screenshot
and quit).

## Assets from Charm Combo

Brought over with their licences checked (credits on the in-game Credits
screen, from `data/credits.txt`):

| Path | What | Licence |
| --- | --- | --- |
| `art/ui/` icons, `icon.png` | Drawn for Overdrive Angels by `tools/make_icons.mjs` (no licence to track) | Ours |
| `audio/music/lounge.ogg`, `scene.ogg` | Sascha Ende, "Sexy Scene Instrumentals Vol. 4" and "Sexy Scene Vol. 3" | CC BY 4.0, credit required |
| `audio/music/match.ogg` | Alex McCulloch, "Binary Underwater Village" | CC0 |

Left behind on purpose: Charm Combo's menu theme and ending track (no licence
recorded), the forest and underwater themes (wrong mood), the fantasy-style icons
and gems, the voice lines and character art (they belong to that game's cast).
Replace any track by dropping a file with the same name into `audio/music/`.

## Not in yet

Real SFX, original music, a Live2D or frame-animated scene pipeline (Charm Combo's
`FrameAnimation.gd` / `LiveSprite.gd` could be reused), translations,
Steam achievements, and an all-ages build switch.
