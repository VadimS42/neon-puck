# Overdrive Angels: art brief for menu icons and tutorial pictures

## The look

Overdrive Angels is an after-hours air hockey game in a neon arcade called the Afterglow. Everything glows against near-black purple.

- **Palette:**
  - Background #0E0A18 and #1A1230
  - Pink #FF4F8B (her side, PLAY)
  - Cyan #3FD7FF (your side)
  - Gold #FFC94F (rewards, highlights)
  - White #F6EEFF
- **Line style:** thick neon-tube outlines with a soft glow. Flat fills only where something needs to read as solid (the puck, a camera body). No gradients beyond the glow, and no photographic texture.
- **Type in the game:** Monoton for the logo and Rajdhani for the UI. Icons carry **no text**, because the game sets the labels.
- **Mood:** playful and a little cheeky. These are chunky, readable game icons, not flat app glyphs. Think arcade cabinet stickers made of neon.

## Main menu icons

The menu is a bar of big tiles along the bottom of the screen, over a live 3D table that plays itself. Each tile shows an icon above its label.

- **Size:** 512 × 512 PNG with a transparent background. Keep the art inside the middle 440 px so the glow isn't cut off.
- **Files:** they replace the placeholders in `art/ui/menu/` under the same names. They go in as soon as they're dropped in. No code changes are needed.

| File | Tile | What to draw |
|---|---|---|
| `play.png` | PLAY (bigger, centre tile) | Two air hockey paddles (mallets) crossed like swords, one cyan and one pink, with a glowing white puck in front of them and motion streaks. This is the hero icon, so make it the most detailed. |
| `gallery.png` | Gallery | An instant camera, or a stack of polaroids with a heart sticker, in cyan and pink. It should hint at "unlocked scenes", not a phone camera. |
| `settings.png` | Settings | A chunky neon gear, with a small air hockey puck as the gear's centre. |
| `howto.png` | How to play | A small air hockey table from above with a dotted gold arrow showing a bank shot off the wall. A "playbook" or chalkboard feel. |
| `credits.png` | Credits | A gold star with a little film-strip or clapperboard tucked behind it. |
| `quit.png` | Quit (desktop builds only) | A neon door, half open, with a glowing EXIT sign above it. Our own design: don't copy any existing game's exit icon. |
| `shop.png` | Pro Shop (roster screen, later) | A shopping bag or cart in gold, with a paddle poking out of it. |

## Tutorial pictures

The first time you play, a paged tutorial shows one picture next to each block of text. The placeholders are screenshots of the game.

- **Size:** 1040 × 660 PNG (16:10). They can be illustrations, or cleaned-up game shots with arrows and callouts drawn on top.
- **Files:** they replace `art/ui/tutorial/<name>.png`.

| File | Page | What to show |
|---|---|---|
| `move.png` | MOVE AND SHOOT | The table from the player's end. Your cyan paddle is near the bottom, with a curved arrow from the mouse or joystick to the paddle. A dotted gold line shows a bank shot off the side wall into her goal. Small callouts read "mouse / joystick" and "bank shots". |
| `heat.png` | HEAT AND POWERS | The Heat bar filling up with sparks, the round POWER button (phone) and a Space bar keycap (PC). A burst of power effect leaves the paddle. |
| `strip.png` | WIN HER OVER | Her card: two pink hearts (Composure), one of them breaking off as a goal goes in, and an outfit-layer row being crossed out. Keep it suggestive at most: this picture shows in the all-ages build too. |
| `tricks.png` | HER TRICKS | Her signature meter filling up, and her power going off on the table: a coloured ring locked onto the puck with a warning "!". |

## Delivery

- Send PNGs with transparent backgrounds for the icons. The tutorial pictures can be opaque.
- Send the layered source files too (PSD, Krita or Figma) so we can make variants.
- Make every icon read at 96 px tall, because that's how small the side tiles get on a phone.
