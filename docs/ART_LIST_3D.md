# Overdrive Angels: 3D table art list

The match is now a 3D scene: a lounge floor, back and side walls with a neon
sign, the air hockey table, two paddles and the puck. Players can switch any
time between a **top view** (straight down, you on the left) and a **player
view** (standing behind your own goal, looking down the table). Everything
must read in both.

Placeholders for every texture are in `art/3d/` (drawn by
`tools/make_3d_placeholders.py`). Replace a file with one of the same name and
size and the game picks it up; no code changes. Phase 2 (models) needs a small
code change to load them instead of the built-in shapes.

## Look

- Neon arcade lounge after closing: near-black purples, glowing tubes, light
  that comes from the neon itself.
- Two team colours: **you are cyan** (`#3DE0FF`), **she is her own colour**
  (Mila `#FF4F8B`, Juno `#4FE3B0`, Kat `#FF9F43`, Sable `#B98CFF`, Rin
  `#4F7BFF`, Tess `#A8E04F`, Ivy `#E8506A`). The game tints rails, goals and
  paddles at run time, so paint tintable parts in **white/greys**.
- The game draws materials **unshaded** (no lighting): paint the light into the
  texture. Bright neon parts are pushed past white in code so the glow pass
  makes them bloom; keep everything that should not glow dark.
- Web build: keep sizes as listed, PNG, sRGB. Seamless where it says tiling.

## Phase 1: textures (replace the placeholders)

| File | Size | Tiling | What it is | Notes |
| --- | --- | --- | --- | --- |
| `art/3d/table_top.png` | 2048x1152 | no | The playing surface, seen from above. Left edge = your goal, right edge = hers. | Dark surface with a grid of air holes, neon centre line and centre circle, goal creases (half circles) at both ends. Exact 16:9: the table is 2.4 x 1.35 m. Centre line at x = 1024. Goal crease radius ~256 px. Left crease cyan, right crease near-white (it reads as "hers" next to her tinted goal). Keep the middle readable: the puck is small and white. |
| `art/3d/floor.png` | 512x512 | yes, 10x over 16 m | Lounge floor tile. | Dark rubber or polished concrete with neon seams on the tile edges. Repeats a lot: avoid obvious unique marks. |
| `art/3d/wall.png` | 1024x512 | yes, 4x horizontally | Back and side walls. | Dark brick or panelling with faint pink/cyan neon spill. Only the lower half is usually on screen. |
| `art/3d/table_body.png` | 512x256 | yes | The sides of the table cabinet below the rails. | Arcade cabinet panel: dark, a neon stripe top and bottom, maybe a small "AFTERGLOW LEAGUE" decal. |
| `art/3d/rail.png` | 512x64 | yes, along the rail | Top of the rails around the table. | Brushed dark metal with one bright **white** neon strip down the middle (the game tints it cyan on your end, her colour on hers). |
| `art/3d/paddle_top.png` | 512x512, transparent | no | Top face of a mallet, seen from above. | **White/greys only** (tinted per side). Outer rim, a raised ring, centre where the handle sits. Transparent outside the circle. |
| `art/3d/puck_top.png` | 512x512 | no | Top face of the puck. | White with a subtle ring and maybe a tiny Afterglow logo. It is tinted gold when your power shot is flying and her colour for hers. |

Optional, nice to have:

- **Neon sign** for the back wall (currently a text "AFTERGLOW" in code): a
  2048x512 transparent PNG of the lounge logo as neon tubing, white tubes on
  transparent so it can glow. Path: `art/3d/sign.png` (needs a one-line code
  hook).
- **Per-heroine paddle tops** (`art/3d/paddle_top_<id>.png`, same spec) if you
  want each girl's mallet to have its own decal.

## Phase 2: models (glTF 2.0 `.glb`, optional)

The scene is built from boxes and cylinders today. Real models would replace
them; each one should be **real-world scale in metres, Y up, origin as listed**,
low poly (web), one material each using the textures above.

| File | Origin | Size | Notes |
| --- | --- | --- | --- |
| `art/3d/table.glb` | centre of the playing surface | playing area 2.40 x 1.35 m, surface 0.80 m above the floor, rails 0.05 m high and 0.07 m wide | Goal mouths 0.575 m wide centred on both short ends, open so the puck can drop in. Cabinet, legs, a neon underglow strip. Keep the playing surface a separate flat mesh using `table_top.png`. |
| `art/3d/paddle.glb` | centre of the base, on the table | radius 1.0 (the game scales it to the paddle's size, about 0.095 m) | Base disc + handle knob. Tintable material (white). |
| `art/3d/puck.glb` | centre of the bottom face | radius 0.0425 m, 0.012 m tall | Simple. |
| `art/3d/lounge.glb` | room centre on the floor | about 12 x 9 m, 4 m high | Optional room dressing: walls, a bar, arcade cabinets, neon signs, kept dark so the table stays the brightest thing. The table sits at the origin, long side along X; the player view camera stands at x = -2.15 looking toward +X. |

## Hand-off checklist

- Same file names and sizes as above; PNG; sRGB.
- Tintable parts painted in white/greys.
- Look at both camera views: press V in a match to switch.
