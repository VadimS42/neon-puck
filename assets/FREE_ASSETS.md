# Free assets used in Neon Puck

Every asset below allows commercial use. Keep the licence files next to the
assets, and keep the credits in `data/credits.txt` (shown on the Credits screen).

| Asset | Used for | Where in the project | Licence | Source |
|---|---|---|---|---|
| **Monoton** (Vernon Adams) | Neon-tube logo on the title screen | `art/fonts/Monoton-Regular.ttf` | SIL OFL 1.1 (`art/fonts/OFL_Monoton.txt`) | https://fonts.google.com/specimen/Monoton |
| **Rajdhani** Bold and SemiBold (Indian Type Foundry) | Buttons, headings, scores, menu entries | `art/fonts/Rajdhani-*.ttf` | SIL OFL 1.1 (`art/fonts/OFL_Rajdhani.txt`) | https://fonts.google.com/specimen/Rajdhani |
| **Tabler Icons** (Paweł Kuna) | Power icons, including the new steering wheel for Remote Control | `art/ui/powers/*.svg` | MIT (`art/ui/powers/LICENSE_tabler.txt`) | https://tabler.io/icons |
| **Kenney Game Icons** | Menu and shop icons | `art/ui/icons/*.png` | CC0 (`art/ui/icons/LICENSE_kenney.txt`) | https://kenney.nl/assets/game-icons |
| **Kenney Impact Sounds**, **Digital Audio** | Puck hits, walls, goals, powers | `audio/sfx/*.ogg` | CC0 (`audio/sfx/LICENSE_kenney.txt`) | https://kenney.nl/assets/impact-sounds, https://kenney.nl/assets/digital-audio |
| **Kenney Interface Sounds** | Menu hover (`ui_hover`), confirm (`ui_confirm`), back (`ui_back`) | `audio/sfx/ui_*.ogg` | CC0 | https://kenney.nl/assets/interface-sounds |
| **Kenney Sci-Fi Sounds** | Wormhole portals (`portal`), Remote Control (`steer`) | `audio/sfx/portal*.ogg`, `audio/sfx/steer.ogg` | CC0 | https://kenney.nl/assets/sci-fi-sounds |
| Music: Sascha Ende tracks | Lounge and scene themes | `audio/music/` | CC BY 4.0, credit required (in `data/credits.txt`) | https://ende.app |
| Music: Alex McCulloch, "Binary Underwater Village" | Match theme | `audio/music/` | CC0 | Pro Sensory |

## Shortlist for later (checked, not used yet)

- **Kenney UI Pack (Sci-Fi)**, CC0: panel and button sprites, if we move from code-drawn panels to textures. https://kenney.nl/assets/ui-pack-sci-fi
- **Kenney Particle Pack**, CC0: flare and glow sprites for sparks and puck trails. https://kenney.nl/assets/particle-pack
- **Neonderthaw** (OFL): a neon-script face for signs on the 3D room walls. https://fonts.google.com/specimen/Neonderthaw
- **Orbitron** and **Audiowide** (OFL): other display faces in the same arcade family, if Rajdhani ever feels too narrow.

## Drawn in code (no outside files)

- The synthwave floor grid and scanlines behind every screen (`UI._GridFloor`).
- The attract-mode table on the title screen: the real match renderer with two house bots.
- Cut-corner panels and buttons (`UI.box`, `UI.panel`, `UI.button`, `UI.menu_item`).
