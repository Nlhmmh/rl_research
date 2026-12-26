# Living Himavanta Forest — visual overhaul notes

Presentation-only overhaul of `godot-game/`. The deterministic simulator
(`scripts/environment.gd`), policies, rewards, observations and training are
untouched; every effect consumes env snapshots/transitions from
`scripts/forest.gd` and uses its own RNGs (`scripts/fx_config.gd`).

## Components

| File | Role |
| --- | --- |
| `scripts/fx_config.gd` | Quality tiers (Low/Medium/High, default Medium, `user://settings.cfg` key `effects_quality`), counts, colours, decorative RNG |
| `scripts/fx_textures.gd` | Procedural glow/spark/mist/petal/frond textures (cached, no new binary art) |
| `scripts/forest_ambience.gd` | Fireflies, leaves/petals, mist bands, sun rays, cloud wisps, waterfall overlays, butterflies/birds |
| `scripts/hero_fx.gd` | Run dust, jump/land bursts, skid, trail, staff glow/sparks, landing ring, sprite squash |
| `scripts/stone_fx.gd` | Philosopher's Stone halo, orbit sparks, celebration ring |
| `scripts/platform_decor.gd` | Roots, grass tufts, mushrooms, flowers from `Sim.GROUND` (no collision) |
| `scripts/foreground.gd` | Parallax2D 1.12 fern silhouettes below the play corridor |
| `scripts/forest.gd` | Camera look-ahead/landing feedback, transition detection, victory/defeat audio staging |
| `scripts/main.gd` | Skippable ~2 s chapter intro (once per run, never under Reduced motion/headless), quality wiring |

Existing assets reused: separated parallax layers (below),
grass-platform tiles, Zawgyi/victory/defeat sheets, stone sheet, pickup +
`zawgyi_victory_magic_sparkle.mp3` + `zawgyi_victory_fanfare.mp3`
(pre-existing, previously unreferenced). No new audio files were added;
ambient forest/wind/waterfall loops remain a documented gap below.

## Real parallax layers (implemented)

Supplied in `zawgyi-rl-platformer/raw_assets/`, processed into
`assets/backgrounds/parallax/` (full-frame 2172x724 sheets, alpha fringe
eroded 1px, sky forced opaque) and stacked in `scenes/forest.tscn`:

| Layer | Speed | Source |
| --- | ---: | --- |
| Sky | 5% | Pastel Pixel Sky Panorama-2 |
| Snowy range | 15% | Pixel-Art Snowy Himalayan Range |
| Mountains + temple + waterfall | 30% | Misty Mountain Monastery Waterfall Panorama |
| Misty canopy | 50% | Misty Layered Forest Canopy |
| Teal canopy | 65% | Misty Teal Forest Canopy |
| Jungle + waterfalls | 78% | Pixel Jungle Forest with Waterfalls |
| Platforms/character | 100% | grass-platform tiles (unchanged) |
| Foliage frame (foreground) | 115% | Pixel Foliage Frame with Vines and Flowers |

Three sideways copies per layer keep wide windows seamless. Not used:
`Vibrant Forest Waterfalls Parallax Layer` (neon-green fringe baked into
the art) and `Pixel-Art Panorama Sky with Cotton Candy Clouds` (opaque,
near-duplicate sky). The old flattened `himavanta-forest.png` remains on
disk but is no longer in the forest scene. Quality tiers could later drop
the 50%/65% canopy sheets on Low.

## Asset requirements for genuine multi-layer parallax

The backdrop is a single flattened 2172x724 painting, so it cannot be split
into sky/mountains/forest layers without visible seams. Keep it at 0.78 as
one layer (no duplicated copies at other speeds). For true Ori-style depth,
commission/separate with alpha:

1. `sky.png` (clouds + gradient, seamless horizontally) — 5%
2. `mountains_far.png` (snow range silhouette) — 15%
3. `mountains_near.png` — 30%
4. `forest_far.png` (canopy tops, transparent below) — 50%
5. `forest_near.png` (mid trees/vines) — 75%
6. Gameplay strip stays procedural/current tiles — 100%
7. `foreground_ferns.png` (large dark fronds, bottom band) — 110–120%

Waterfall overlays currently target the two painted cascades in level space
(approx. x=150/y=352 and x=1075/y=330 on the 1550x540 stage). If the backdrop
is re-exported at a different scale, re-measure these two points.

## Performance choices

CPUParticles2D pools only (Compatibility/Web-safe), no per-frame allocation,
bounded counts per tier, Watch-AI 4x divides emission budget by speed,
Reduced motion cuts ambience/decor/wildlife and disables look-ahead/squash.
No full-screen shaders, no dynamic lights.