# Zawgyi: Quest for the Philosopher's Stone — Project Context

Current-state description of the whole project: the Godot game, the Python
training system, and the preserved browser baseline. This document describes
what the project **is now**; design rationale is consolidated in
[Key decisions](#17-key-decisions), current problems in
[Known issues](#18-known-issues), and last-run test results in
[Tests and verification status](#16-tests-and-verification-status).
Paths are relative to `zawgyi-rl-platformer/` unless prefixed with `/`
(repository root).

## Phase 4.3.3 · opt-in terrain preview

The campaign descriptions below still refer to the original story. The
[expanded preview](README.md#explore-the-expanded-forest--phase-433) uses
`Sim.new(Sim.EXPANDED, Sim.HUMAN_V2)` and revision `story-expanded-v1`.
[Atlas data](godot-game/scripts/expanded_layout.gd) supplies the 40 banks,
27 raised tops, nine inactive save locations and arena markers. The existing
60 Hz simulator selects the highest descending crossing at tick-end x.
Shared endpoints support continuous walking. Raised landings and the five
final seams give no gap credit. Falls end below y740 or 185 px below the
lower adjacent bank in a gap. The preview ends at x24513. Retries return
to the selected debug start. There is no bridge, policy or campaign write path
for this layout.

The renderer keeps the measured bank anchors, adds shaded cliff extensions
and uses [landmark crops](godot-game/scripts/terrain/expanded_art.gd) for the
new routes. The expanded camera uses y −360…900, a 560×360 minimum view,
grounded framing, drop previews and a brief wide tree approach. Six parallax
layers retain their travel rates. Extra bleed covers vertical travel, and
the foreground follows the viewport edges. The expanded atmosphere uses
section starts at 0, 1898, 6993, 12943 and 20563 with waterfall animation off.

Godot 4.8 passed the focused route test and original game checks, including
both legacy policies. Manual device checks and full-length play remain open.
See the [asset audit](CHAPTER_1_EXPANSION_PLAN.md#phase-433-implementation-record)
for source discrepancies and follow-up work.

## 1. Overview

Nathan's reinforcement-learning research project is an educational 2D
platformer inspired by Burmese mythology. **Zawgyi (ဇော်ဂျီ)**, a mystical
Burmese alchemist in traditional red clothing, crosses the gaps in
**Himavanta Forest (ဟိမဝန္တာတော)** to discover the Heart of the Forest on his quest for the **Philosopher's
Stone (ဓာတ်လုံး)**. Two layouts share one deterministic simulator. Human Play uses the story
layout. Watch AI, training and evaluation use the classic layout.
The interface supports English and Burmese (မြန်မာ) Unicode throughout.

The project's purpose is learning, experimenting with, and visualizing
reinforcement learning — not a complex platformer. Enemies appear only in human play.
Classic agents learn from rewards without scripted solution paths.

| Mode | Where it runs | Behaviour |
| --- | --- | --- |
| **Human Play** | Godot (`play(false)`) | Held movement + jump, pause, restart, return to menu. Untimed. |
| **Watch AI** | Godot (`play(true)`) | One saved policy (or random baseline) plays greedily at 1×/2×/4× with an inspector (Decision/History/Details). Stops on goal, fall, or step 1,200. |
| **Train AI** | Legacy browser app only | Train 1/2/4/8 independent agents in Web Workers with live visualization or headless mode. Preserved baseline, §13. |
| **Offline training** | Python + headless Godot (`ai-training/`) | All new training: seeded Q-learning/DQN, checkpoints, evaluation, charts, export to deployable Godot policies. §12. |

| Concern | Current system |
| --- | --- |
| Engine / UI | Godot 4.8, Compatibility renderer, GDScript, scenes + Control nodes (`godot-game/`) |
| Simulation | `godot-game/scripts/environment.gd` — the only current simulator (§5) |
| Play / playback | `main.gd`, `controls.gd`, `forest.gd` |
| Training (new) | Python/NumPy: `ai-training/train.py`, `learning.py`, `dqn.py`, driven through a headless Godot bridge (§12) |
| Inference | `policy.gd` — read-only greedy Q-table or DQN forward pass |
| Bridge | `ai-training/bridge.py` ⇄ `godot-game/tools/bridge.gd` (JSON lines, §12.1) |
| Reports | CSV + JSON summaries + Matplotlib charts (`report.py`, §12.5) |
| Policy storage (new) | Local JSON files; in-game catalog scans `res://policies` and `user://policies` (§8) |
| Language | Godot `TranslationServer` + `locales.gd` (139-entry Burmese dictionary); bundled Noto Myanmar font + Cinzel + Cormorant (§11.10) |
| Checks | `godot-game/tests/` (Godot), `ai-training/tests/` (Python + Node parity), legacy Vitest (§16) |
| Legacy baseline | React + TypeScript + Vite + Phaser + TensorFlow.js + Recharts + i18next, SQLite via Vite middleware (`legacy-web/`, §13) |

## 2. Repository layout

Tracked files: **414** total — 9 at repository root, 405 under
`zawgyi-rl-platformer/`, of which 93 under `legacy-web/`.

```text
/                                     Repository root
├── README.md                         Monorepo overview (one game)
├── AGENTS.md                         Repository policy (per-game independence, data protection)
├── Makefile                          Delegates setup/run/train/build/pack/apk/a/w to the game
├── .gitignore                        Caches, env files, signing material, _site/, godot-cache/
├── .vscode/                          Prettier formatter settings (no GDScript formatter)
├── .github/workflows/pages.yml       GitHub Pages web deployment (§14.4)
├── site/                             Pages landing page (index.html + emblem)
└── zawgyi-rl-platformer/             The Zawgyi game (independent project)
    ├── README.md                     Quick start: play / train / export commands
    ├── AGENTS.md                     Game rules (simulator ownership, contract, evaluation, data protection)
    ├── PROJECT_CONTEXT.md            This document
    ├── Makefile                      setup/run/train/build/pack/apk/a/w/check-* (§14.1)
    ├── godot-game/                   Current game (§§4–11): 125 source files
    │   ├── project.godot             960×540, canvas_items+expand, landscape, gl_compatibility
    │   ├── scenes/                   loading.tscn (main), main.tscn, forest.tscn
    │   ├── scripts/                  31 .gd + 2 .gdshader (27 top-level + terrain/×4)
    │   ├── scripts/terrain/          Active complete-platform renderer + retired modules (§11.4)
    │   ├── assets/                   78 runtime asset files (§15)
    │   ├── policies/                 Tracked q.json + dqn.json only; other *.json gitignored (§8)
    │   ├── tools/bridge.gd           Headless JSON-lines bridge for Python (§12.1)
    │   ├── tests/                    game.gd (integration), terrain_check.gd (§16)
    │   ├── web/                      Custom web shell (shell.html) + icon (§11.10)
    │   ├── export_presets.cfg        6 presets → ../builds/<preset>/ (§14.3)
    │   └── VISUAL_OVERHAUL.md        Living-forest notes; partly stale — this document wins (§18)
    ├── ai-training/                  Python training (§12): train/learning/dqn/bridge/
    │                                 evaluate/export_policy/report + tests/
    ├── legacy-web/                   Preserved browser baseline (§13)
    ├── tools/                        Offline asset processors + Android scripts (§14.2)
    ├── raw_assets/                   50 source/regeneration art files (§15)
    └── builds/                       Local exports (gitignored; only builds/.gitignore tracked)
```

Local-only generated bulk (gitignored, never source): `godot-game/.godot/`
(~66 MB import cache), `godot-game/android/` (~1.1 GB Gradle/export
intermediates), `builds/` (~247 MB, §14.3), `legacy-web/node_modules/`
(~627 MB), `legacy-web/dist/` (~19 MB), `legacy-web/.data/` (~3.2 MB,
protected research data, §13.7/§19).

## 3. Architecture and data flow

Core invariants:

- **One simulator.** `environment.gd` is the only current physics/reward/
  observation implementation. Python training drives it through headless
  Godot; Python never reproduces it. The legacy TypeScript simulator exists
  only inside `legacy-web/` and as the parity reference for conversion.
- **Explicit stepping.** Every path (Human, Watch, training, bridge) steps
  the environment manually at 1/60 s; engine physics scheduling, rendering,
  camera, animation and UI never feed back into simulation.
- **Presentation is read-only.** HUD, ambience/FX, camera, parallax, terrain
  sprites, chapter intro and death cinematics consume snapshots and keep
  their own RNGs/bounded counts. They cannot affect physics, rewards,
  termination, determinism, or RL performance.
- **Training stays out of the game.** The game never imports Python, Node,
  databases, or network access. It loads JSON policies and plays greedily.

```mermaid
flowchart TD
    subgraph Godot["godot-game/ (Godot 4.8)"]
        SIM["environment.gd<br/>deterministic simulator"]
        PLAY["Human Play / Watch AI<br/>main.gd + forest.gd"]
        POL["policy.gd + catalog.gd<br/>read-only greedy inference"]
        BRG["tools/bridge.gd<br/>headless JSON-lines server"]
        SIM --> PLAY
        POL --> PLAY
        SIM --> BRG
        POL --> BRG
    end
    subgraph Py["ai-training/ (Python/NumPy)"]
        TR["train.py / learning.py / dqn.py<br/>Q-learning + DQN learners"]
        EV["evaluate.py / export_policy.py / report.py"]
    end
    TR <-->|"JSON lines: [slot, action]<br/>slot 0 train · slot 1 eval"| BRG
    EV --> TR
    TR -->|"JSON checkpoints"| FS["experiments/<run>/AI-n/<br/>config, summary, CSVs, charts"]
    FS -->|"export (validated)"| DEP["godot-game/policies/*.json"]
    DEP --> POL
    subgraph Legacy["legacy-web/ (React/Phaser/TS)"]
        LINT["Browser Train AI<br/>Web Workers + TF.js"]
        LDB[("SQLite .data/policies.sqlite<br/>cookie-scoped + offline-local")]
        LOFF["Offline DQN (Python + Node bridge)"]
        LINT --> LDB
        LOFF --> LDB
    end
    LDB -.->|"read-only conversion<br/>+ Node parity check"| EV
```

| Entry point | Simulation and output |
| --- | --- |
| Human Play | Keyboard/touch selects an action each physics tick; `main.gd` steps the simulator and `forest.gd` renders snapshots. |
| Watch AI | `policy.gd` (or random) chooses greedily; 1/2/4 steps per tick; inspector shows last decision and history. |
| Python training | One headless Godot process per agent; slot 0 trains, slot 1 evaluates (§12). |
| Legacy browser | Workers own private TS environments/learners; Phaser draws snapshots; checkpoints go through the SQLite policy API (§13). |

## 4. Boot flow, project settings, and scenes

### 4.1 `project.godot` (35 lines)

Only `[application]`, `[display]`, `[rendering]` sections exist — **no
autoloads, no `[input]`, no `[internationalization]`**. Input actions are
created at runtime (`controls.gd._init()`); localization is installed in
code (`locales.gd.install()`, idempotent, called from `loading.gd` and
`main.gd`).

| Setting | Value |
| --- | --- |
| `config/name` | `Zawgyi: Quest for the Philosopher's Stone` |
| `run/main_scene` | `res://scenes/loading.tscn` |
| `config/features` | `PackedStringArray("4.8", "GL Compatibility")` |
| Boot splash | bg `Color(0.0471,0.1294,0.1059,1)`; image set but `show_image=false` |
| `config/icon` | `res://assets/branding/alchemist-emblem.png` |
| Display | viewport 960×540; stretch `canvas_items`; aspect `expand`; `handheld/orientation=4` (sensor-landscape); runtime also forces `content_scale_aspect=EXPAND` in `menu()`/`play()` |
| Rendering | `gl_compatibility` desktop and mobile; default texture filter nearest (0); `import_etc2_astc=true`; clear color `Color(0.5701,0.5922,0.4966,1)` |

### 4.2 Boot flow

```mermaid
flowchart TD
    A["Engine boot<br/>main scene = loading.tscn"] --> B["loading.gd<br/>Startup → Loading CanvasLayer (layer 20)"]
    B --> C{"Web export?"}
    C -->|"Yes (single-thread)"| D["loading.gd defers enter_game()<br/>web/shell.html tracks download bytes<br/>dispatches zawgyi-ready"]
    C -->|"No"| E["ResourceLoader threaded load<br/>of main.tscn (progress → track/percent)"]
    D --> F["change_scene_to_packed(main.tscn)<br/>overlay reparented to tree.root so it survives"]
    E --> F
    F --> G["main.gd _ready: locales, user://settings.cfg,<br/>music loop (unless headless), menu()"]
    G --> H["Menu"]
    H -->|"Play Game or Replay Story"| S["Opening story §11.6"]
    S -->|"Finish or skip"| I["play(false) — Human HUD"]
    H -->|"Watch AI"| J["play(true) — spectator dock"]
    I --> K{'"want_intro = human start ∧ ¬debug ∧ ¬reduced ∧ ¬headless"'}
    K -->|"Yes"| L["Chapter intro §11.6<br/>no sim steps; hero walk-in"]
    K -->|"No"| T{"Human chapter load with display?"}
    L --> T
    T -->|"Yes"| U["Movement and jump hints on normal runs"] --> M["Running episode"]
    T -->|"No"| M
```

`loading.gd` (260 lines, `CanvasLayer`): reads `user://settings.cfg`
(language, reduced-motion) before the main scene exists; builds a
radial-gradient screen (`#214034→#0c211b`) with the philosopher-stone art
(AtlasTexture region (0,210,249,272)), rotating halo/arcs, title/subtitle,
divider, progress track and percent. Displayed progress lerps
(`1−exp(−16Δ)`; instant if reduced), percent floors below 100% and rounds at
completion. On native it fullscreen-excludes web/iOS/headless, polls
threaded-load status, fades out 0.34s after `scene_changed` (unless reduced,
or web where the `zawgyi-ready` event fires instead). Failure stops
processing with `tr("Unable to load Zawgyi.")` (still fires `zawgyi-ready`
on web). Layout is safe-area aware and clamped (unit 0.53–1.35) to fit tiny
windows.

### 4.3 Scenes

| Scene | Structure |
| --- | --- |
| `scenes/loading.tscn` (9) | Root `Startup` (`Node`) → `Loading` (`CanvasLayer` layer 20, `loading.gd`) |
| `scenes/main.tscn` (13) | Root `Himavanta` (`Node2D`, `main.gd`) → `Music` (`AudioStreamPlayer`, loop MP3, −12dB, loop on in code) + empty `UI` (`CanvasLayer` 0). Everything else is built in code |
| `scenes/forest.tscn` (160, 28 ext-resources) | See below |

`forest.tscn` node tree:

| Node | Notes |
| --- | --- |
| `DistantBackground` | `CanvasLayer` layer −2, `follow_viewport_enabled=false` → `Sky/Art`, `MountainsFar` (`FlockLayer` + `Art`), `MountainsTemple/Art` (2172×724 sheets, `centered=false`) |
| `MidgroundBackground` | `CanvasLayer` layer −1 → `CanopyMist/Art`, `CanopyTeal/Art`, `ForestNear/Art` + `WaterfallLayer` under `ForestNear` |
| `Ambience` | `forest_ambience.gd` (§11.5) |
| `Platforms` / `Decor` | Empty / `platform_decor.gd` (disabled, §11.5); terrain holders added by `TerrainRenderer.build` (§11.4) |
| `StoneFx`, `Stone`, `Zawgyi`, `HeroFx` | FX, stone and hero `AnimatedSprite2D`s (frames filled in code) |
| `Foreground` | `foreground.gd` (creates its own Parallax2D fern child) |
| `FoliageFrame` | `Parallax2D` z30, scroll (1.15,1) → `Art`; story repeats in the same direction with detached leaves masked, classic flips its continuation |
| `ParallaxController`, `Camera` | `parallax_controller.gd` (§11.3); `Camera2D` (480,270) with `ResponsiveCamera` (§11.2) |
| 18 `AudioStreamPlayer`s | BoltCast, BoltImpact, EnemyDefeat, Pickup, VictorySparkle, VictoryFanfare, Jump, Land, Footstep, Skid, Fall, Timeout, FallingWhistle, GapCleared, EpisodeStart, WaterfallLoop, BirdsLoop, StoneHumLoop (§11.9) |

## 5. Simulator contract (`scripts/environment.gd`)

### Chapter I layouts

`main.gd` creates a simulator before adding the forest scene. Both terrain
and gameplay read that instance. `Sim.new()` defaults to `forest_classic`.
`Sim.new(Sim.STORY)` selects the untimed `forest_story` layout, 11028 × 540
with spawn (80, 420), goal (10588, 405) and 17 inclusive [left, right, feet Y]
platforms. Adjacent sections share a safe platform. The table lists world x coordinates.

| Section | x range | Gaps | Shrine centre (x, y) |
| --- | --- | ---: | --- |
| Forest Entrance | 0–1357 | 2 | — |
| Trial of Courage | 1357–3319 | 4 | 3319, 410 |
| Trial of Trust | 3319–5705 | 5 | 5705, 377 |
| Trial of Determination | 5705–8028 | 5 | 8028, 405 |
| Heart of the Forest | 8028–11028 | 0 | — |

At 3 px per tick the point at Zawgyi's feet rises 87.75 px and returns
to level ground after 53 ticks (159 px). Story gaps span 55–128 px.
`tests/game.gd` runs all gap jumps with takeoffs 18–20 px before the lip and
at least 18 px of landing margin. Continuous forward movement takes 3504
steps (58.4 seconds in the deterministic route check). Stops and retries determine actual player time.

`scripts/story_forest.gd` owns a fresh set of three `scenes/checkpoint.tscn`
instances per human run. Grounded progress past each shrine's left trigger
(20 px before centre) activates it once, including after jumping over it.
The crystal light pulses and a ring expands with rising emerald and gold sparks.
The audio mix plays checkpoint-activate and trial-complete together. One
localized banner combines the trial result with Checkpoint Activated.
The impact controller supplies the existing double pulse unless motion is reduced.
After a fall, `main.gd` clears input and restores stationary feet at the last
shrine or entrance. The camera relocates under the fall fade. Reduced motion
retries gaps immediately and shows a 150 ms tint on contact. Steps, furthest progress, gap credits and completed
encounters survive. A full restart clears all of them. No checkpoint file
is written.

`scripts/forest_prop.gd` places six `assets/forest/prop-*.png` textures and
`assets/interactive/checkpoints/checkpoint-shrine.png` by their alpha bases.
The import limits are 192 px for mushrooms, 320 for lanterns and 512 for
other props. Shared glow and spark textures, visibility gates and bounded
CPU particles provide local effects. These nodes have no collision or
simulation input.

### Chapter I environmental hazards

Only `forest_story` creates `scripts/forest_hazards.gd`. Coordinates are
world pixels. Ranges replace the last 120 px of existing surfaces at the
same elevation. Approach terrain remains solid. Entrance, shrines and
the final clearing have no traps.

| Trial | Small / wide thorn centres | Fragile spans | Boulder centres |
| --- | --- | --- | --- |
| Courage | 1900 / — | — | — |
| Trust | — / 5308 | 4040–4160, 4892–5012 | — |
| Determination | — | 6878–6998, 7600–7720 | 5950, 6770 |

P08 allows 72 warning ticks. Later slabs allow 48. P11 has a one-way lookout at x 5234–5322, y 265 above the approach to the bush.

The route test jumps about 80 px before each bush. Running covers 144 px
in the 48-tick warning, leaving about 14 ticks to spare at the tested
takeoff. Landing or walking onto the top starts the timer. Leaving does
not cancel it. Support ends when the six-frame break begins (12 fps).
After 240 inactive ticks the ledge fades in over 18 ticks and waits for
a clear body volume. Boulder zones extend 90 px either side of
centre. After 72 warning ticks the rock accelerates at 1100 px/s² over
302 px. A swept circle checks contact through impact. The rock fades for
18 ticks, cools for 300 and needs a fresh entry. Hazard contact uses
`Fall`. Reset and shrine retry clear all phases and trigger history.

Tune placement, body bounds, surface span, fall physics and 60 Hz timing
in `forest_hazards.gd`. The shared `scripts/hazard_view.gd` layer draws
visible traps from `assets/traps/forest/`, including six equal destruction
cells and four independent debris cells. Tune CHUNK_COUNT and burst spread
there. The impact shadow uses the collision radius throughout warning and
fall. A missed rock calls `rock_landed` in `impact_feedback_controller.gd`
for shake, sound and vibration. Direct hits use the rock contact profile.
Reduced motion suppresses shake, rotation and flying debris.

The small and wide thorn crops measure 852 × 456 and 1130 × 383 source
pixels at alpha above 100/255. They render at about 60 × 32 and 94 × 32 px.
Tune the anchored sway and red tip highlights in `scripts/thorn_sway.gdshader`.
Sway and sparks follow story steps so they stop during pause.
Dedicated stone sounds are absent. Pitched footstep, skid and landing
clips provide temporary crack, rumble and impact cues.

Story contact uses the swept overlap recorded in `forest_hazards.gd`.
Tune the six profiles in `godot-game/scripts/impact_feedback_controller.gd`.
A 70–90 ms visual hold precedes recoil and the eight-frame defeat clip.
Only the view moves. Airborne hits continue down during defeat. Reduced
motion keeps restrained colour, sound and haptics. Gaps and collapsing
slabs skip the hold and recoil. Headless runs omit the controller.
Dedicated spirit, bite, thorn and boulder hit recordings are missing.
The controller uses the opening of the existing magic sparkle for spirits
and pitched landing transients for physical hits before the Fall cue.

### Chapter I patrols and guardian

`scripts/forest_patrol.gd` sets centre bounds, flight heights, detection,
collision sizes, 48 initial idle ticks and turn easing. Detection interrupts
idle or patrol. Both use a 120 px vertical range from player centre to the
route baseline, an 18 px exit margin on both axes and a 5 px facing dead zone.
Warning cues repeat every 150 ticks at 60 Hz. Contact still uses swept bounds
and the hazard retry path. Respawn resets all patrols.

- Nagas patrol at 54 px/s and stop within 156 px horizontally. They raise
  for 45 ticks, track in place, hold for 60 ticks after exit and lower for 30.
- Spirits patrol at 72 px/s and bob ±6 px. Within 186 px horizontally on
  their platform they warn for 30 ticks, approach at 43.2 px/s and stop
  68 px away or at their limit. Travel stays within 96 px of the interrupted
  patrol point and within the centre bounds below. After 90 ticks away they
  return to that point. Re-entry interrupts recovery or return.

| Trial | Spirit centre x | Naga centre x |
| --- | --- | --- |
| Courage | 2330–2430 | 2780–2910 |
| Trust | 3540–3610, 4350–4400, 4710–4850 | — |
| Determination | 7190–7235 | 6330–6410, 7526–7582 |

The entrance and clearing have no enemies. `scripts/forest_actor.gd` shares
SpriteFrames built from the original 1493 × 640 sheets. Fly and slither
use two rows of four. Other clips use one row. Scene reference heights are 44, 43
and 108 px for Spirit, Naga and guardian. Tune heights in their scenes,
keeping collision dimensions independent of alert artwork. The Naga stays
at 43 because its slithering silhouette already spans about 55 px across
a 34 px collision body. Only the open-mouth alert frame shows clear fangs.

`scripts/enemy_view.gd` maps eyes per frame in half-resolution sheet
coordinates. The Naga holds the last alert frame, briefly uses the
previous frame for a crest lift and reverses the clip to lower. The Spirit
leans in flight and uses idle frames with a slight warning tilt while watching.
Dedicated threat idles, hiss and recovery animations are missing. Tune rim width and fire colours in `scripts/threat.gdshader`.
Only enemy sprites share this material. The contact controller drives a
separate short energy increase during its existing recoil sequence.

Once Tay Yi’s farewell ends, grounded human play at x ≥ 9628 freezes simulation for
`scenes/stone_guardian.tscn` at (9848, 405). The first awakening frame
is dormant. The eight-frame awakening uses the existing stone hum.
Dedicated grinding, hiss and Spirit warning clips are unavailable.
The Naga stays silent. Spirits share one voice playing the first 0.32 s
of the magic sparkle clip at reduced pitch.
`scripts/stone_guardian.gd` controls framing, shake, debris and dialogue
through the shared conversation controls. Completion and skipping leave
the guardian idle until a full restart. Headless play omits the scene.

**Sacred clearing.** The last checkpoint activates at x 8008. In
`scripts/environment.gd`, the 180 px/s speed gives 4 s to Tay Yi (8728),
5 s to the Guardian trigger (9628) and 4 s to discovery (10348).
Walking resumes after each encounter. Grounded entry into the clearing
after permission automatically starts discovery. The simulation freezes
while Zawgyi and his staff effects walk to (10694.24, 405) beside the altar
at (10806.24, 405). The idle pose holds an independent emerald Heart because
the classic victory frames contain a red stone.

Human HUD progress ends at the clearing trigger. The longer story layout
changes normalized distances and cumulative rewards for story-only traces.
The Python bridge uses Godot's classic simulation. Existing classic policies,
observations, action mapping and 1200-step budget remain unchanged.
Story remains untimed and outside the deployed policy contract.

The story result does not require reaching the simulator goal at x=10588.
That condition remains available for deterministic route checks. Classic
play retains its original goal, victory animation and result dialog.
`_finish_discovery()` stops the journey clock, saves eligible completion
and emits `relic_discovery_finished(id)`. After Tay Yi’s final dialogue,
`_begin_ending()` uses the opening story player over the frozen run.
Both natural playback and Skip Story lead to `_chapter_result()`.

- `scripts/sacred_altar.gd` converts source pixels to local markers from
  the terrain anchor (739, 171). Seals sit at x=700/739/778, y=223.
  The Heart rises 80 world pixels from (739, 130). Tay Yi's foot pivot
  sits at (835, 150). Effects and characters remain independent of the art.
  The 1493×640 sheet uses eight rounded cells, y=212–459, at 6 fps.
  Each frame keeps the original vertical movement.
- `scripts/relic_discovery.gd` configures ID, localized keys, progression
  labels, standing position, framing, sounds and dialogue. Approach takes 2 s,
  then Courage, Trust and Determination each take 1 s. Tune
  `reveal_seconds` (3) and `flight_seconds` (2). Existing stone hum,
  sparkle, pickup and music fades cover the cues. Dedicated seal tones,
  convergence sound and a separate crescendo recording are unavailable.
- `scripts/relic_acquisition.gd` builds both panels inside the shared
  modal. The full viewport dims, the safe area limits the scrollable
  content and the action footer stays visible. Continue opens the five
  localized lines in `awakening.gd`. Skip Story before Continue goes
  directly to completion. Reduced motion suppresses zoom, shake, floating,
  motes and haptic pulses.
- Arrival or skip sets `game/relic_forest_heart` once in
  `user://settings.cfg`. Dialogue completion or skip sets
  `game/chapter_1_complete`. The result counts chapter ticks at 60 Hz across retries, including the
  chapter intro, dialogue and discovery. Opening and ending stories, pause, suspension
  and the stopped fall presentation are excluded. Respawns and activated
  shrines come from the run. Replay resets the run and preserves both flags. Chapter II
  has no navigation action yet.
  Watch AI and headless runs omit discovery. The integration check
  explicitly mounts it with a temporary settings file.


`Sim.observe_enemies_v1()` is a story-only diagnostic sensor. Each row in
ROUTES order contains flying flag, relative x/y, facing sign, velocity x/y
(px/s), state (0 idle, 1 patrol, 2 alert including recovery and return), ticks remaining, relative collision
top-left x/y and width/height. Positions are in pixels relative to player
feet. This sensor alone does not describe terrain or other hazards.

`Sim.observe_enemies_v2()` keeps the same order with detailed state IDs
(0 idle, 1 patrol, 2 detect, 3 investigate, 4 threaten, 5 recover, 6 return).
It appends the interrupted patrol x relative to player feet, patrol heading,
bob phase in ticks modulo 150, warning cooldown and alert progress in ticks.
Neither diagnostic feeds classic policies.

### Arcane Bolt and combat-v1

The first Tay Yi conversation unlocks the attack and shows a localized hint.
Checkpoint retries preserve the unlock and reset patrols, HP, shots and cooldown.
The Guardian and hazards are outside the damage target list.

`scripts/arcane_bolt.gd` captures facing at activation. After 9 ticks in Human Play (20 fps) or 12 in combat-v1 (16 fps) the
staff thrust releases one horizontal bolt on frame four. It travels 7.5 px
per tick (450 px/s) for up to 410 px beyond the muzzle. The next activation
is available 36 ticks after the previous one. A horizontal sweep includes
the space from the player to the staff tip. A hit consumes the bolt and
removes 1 HP. Spirits start with 2 HP and Nagas with 3. Zero HP disables
contact before that tick's player collision check. Flash, recoil, fade and
particles have no physical effect. The cast sheet uses measured frame
bounds and foot anchors in `scripts/bolt_view.gd`.

From `ai-training/`, use `with Bridge(combat_v1=True) as bridge:` after
`from bridge import Bridge`. Read `bridge.contract`, reset with `bridge.send()`
and step with `bridge.send(action)`. Both slots run the same Godot story
simulation with the ability unlocked, no cinematics and a 6,000-step limit.
Goal, fall or timeout ends an episode. The v2 progress reward gives no
bonus for attacking, hitting or defeating an enemy.

The bridge reports `story-combat-v3` for revised story geometry, patrols and hazards. Python runs this same simulation. The feature order follows the new ROUTES table. Classic stays on `explicit-1`.

- Mapping `combat-v1` retains IDs 0–5 and adds 6 to each movement ID (6–11) to request a cast with
  the same movement. Each step is a discrete action. Requests during
  cooldown are discarded.
- Observation `combat-v1` has 67 values. The eight base features precede
  facing, cast direction and cooldown ticks. Each patrol in ROUTES order
  adds relative x/y (px), HP, x/y velocity (px/s) and v2 state ID.
  Two shot slots add relative x/y, direction and remaining range (px),
  oldest first with zero padding. Relative positions use player feet.
- The bridge provides partial observations. It omits dynamic hazard timers
  and ledge heights. Classic Q keys, policy inference, training CLI and
  deployment formats do not support combat.

### Classic research contract

The following numeric constants and §6 describe classic. By default the bridge creates
two independent classic simulators. Existing JSON level ID `himavanta-01`
means classic only. Watch AI validates the same contract. Story uses the
selected width, goal and gap endpoints in the same formulas. Gap width / 100
can exceed 1 and the eight features do not encode the next elevation.
Identical v2 inputs can represent a safe ledge or one about to collapse.
A future `forest_story` observation v1 should add relative surface heights,
thorn bounds, support flags, ledge phases and time remaining, plus boulder
offsets, velocities, phases, trigger occupancy and timers in fixed placement
order. This proposal is inactive. The 1200-step AI limit cannot cover this route. The combat bridge supports simulation only.
The training bridge loads no scenery and never invokes human respawn.

Deterministic, explicitly stepped `RefCounted` environment. No rendering,
camera or UI.

| Constant | Value |
| --- | --- |
| `WIDTH / HEIGHT / FLOOR_Y / SPAWN / GOAL` | 1550 / 540 / 420 / 80 / 1470 |
| `GROUND` | `[[0,280],[345,650],[715,1050],[1125,1550]]` (gaps 280–345, 650–715, 1050–1125) |
| `DT` | 1/60 in every path (Human, Watch, training, bridge) |
| `SPEED / GRAVITY / JUMP` | 180 px/s; 900 px/s²; `vy=−390` only from grounded |
| `LIMIT` | 1200 steps — AI/training timeout only (`timed` flag; Human Play untimed) |
| `GAP_SCALE / VERTICAL_SCALE` | 300 / 450 (observation normalization) |
| Actions (IDs 0–5) | Idle, Left, Right, Jump, Jump left, Jump right |

Step order: derive `vx` from action; jump takeoff or gravity; clamp x to
[0,1550]; land only when falling, crossing y=420 from above, inside a ground
segment (feet must cross the floor from above on a solid segment).
Termination priority: grounded goal (`x ≥ 1470`) → fall (`y > 590`) →
timeout (`timed and steps ≥ 1200`).

Rewards (v2), summed each step:

| Event | Reward |
| --- | --- |
| Time cost | −0.01 |
| Signed displacement | 0.05 × Δx (backwards movement subtracts) |
| New forward distance while grounded before **and** after | +0.02 × new distance (furthest-progress only; cannot be farmed) |
| Jump takeoff | −0.5, once per takeoff |
| Safely pass a gap (grounded ≥ segment start + 8) | +4, once per gap per episode |
| Reach the stone (grounded) | +100 |
| Fall or timeout | −40 |

These are task-specific shaping rewards, not a proven policy-invariant
scheme. Walking and jumping have equal horizontal speed. Example: walking
3px onto new ground earns −0.01 + 0.15 + 0.06 = 0.20 before bonuses.

## 6. Observations, actions, and Q-state encoding

Learners receive 8 engineered features, not pixels.

| # | Feature | Computation | Scale rationale |
| --- | --- | --- | --- |
| 0 | `x` | x / 1550 ∈ [0,1] | Map progress as fraction of level width |
| 1 | `gapDistance` | distance to next gap edge / 300, clamped [−1,1] (negative when airborne past the near edge) | 300px look-ahead: a full jump (~159px) across a 75px gap leaves ~84px of takeoff runway; 150px ahead = 0.5 |
| 2 | `gapWidth` | next gap width / 100 ∈ [0,1] | Common scale across gaps (65px gap → 0.65) |
| 3 | `height` | (420 − y) / 220, clamped | Covers jump peak (~88px → +0.40) and fall cutoff (~170px below ground → −0.77) without clipping |
| 4 | `vx` | vx / 180 ∈ [−1,1] | Full speed maps to ±1 |
| 5 | `vy` | vy / 450, clamped | Takeoff −390/450 ≈ −0.87; rising vs falling at same height distinguishes remaining airtime |
| 6 | `grounded` | 1 or 0 | Whether a jump can start |
| 7 | `goalDistance` | max(0,(1470−x)/1550) | Remaining distance to the stone |

Q-learning state key (`Sim.key(obs)`): `near:<d/10>|…` when |gap distance|
≤120px, else `far:<d/50>`; then width bucket (×3 floor, 0–3), height bucket
((h+1)×4 floor, 0–8), vertical-velocity bucket ((vy+1)×4 floor, 0–8),
grounded (0/1). Binning omits absolute map position, so similar gap
approaches share values across the map.

**Theory boundary:** the full environment state also includes elapsed steps,
already-rewarded gaps, and furthest progress — all absent from the
observation — and binning merges distinct situations. The observation is
therefore **not guaranteed Markov**: identical observations can have
different futures, and standard tabular convergence guarantees do not
automatically apply. Higher reward alone does not prove better gameplay;
goal completion and step efficiency must be checked separately.

## 7. Input and controls

Human Play selects `forest_story-human-v2` via `Sim.new(Sim.STORY, Sim.HUMAN_V2)`.
At 60 Hz, velocity approaches the target by 60 px/s per tick or zero by
90 px/s per tick. Reversing discards the previous direction first.
`jump_held` detects a new press. `jump_buffer` lasts nine ticks including
the press. `coyote_ticks` allows seven ticks after walking off support.
Takeoff consumes both. Release limits ascent to 180 px/s before gravity.
Hold through ascent for the full arc. `attack_buffer` queues one press
when cooldown is at most six ticks. Pause, encounters, death and retries
clear input state. These fields are local to human simulation. Python
continues to use the default classic and combat-v1 constructors with
unchanged actions, observations, timing and rewards.

Runtime InputMap actions (`controls.gd`): `move_left` [A,←],
`move_right` [D,→], `leap` [W,↑,Space], `pause_game` [P,Esc], `restart` [R].
Hold a direction while jumping for sideways jumps. `controls.action()`
returns Sim IDs directly (direction 0/1/2 + 3 if leap + 6 for a fresh
`attack` press on F, controller X or the staff pad). `S` is unassigned.
P/Esc pauses/resumes; R restarts. Focus loss suspends, clears held/touch
input, and auto-pauses; focus regain resumes audio.

Touch (`touch_pad.gd`): custom-drawn discs (no StyleBox); hit
rect = diameter+12, visuals centred. Left/right and attack 102px, leap 126px visible
(scaled to fit safe width and by `clamp(pads.h/540,1,1.35)` via `set_diameters()` on resize,
hit = diameter+12); leap disc bottom-right with breathe glow, activation
ripple + particles on fresh press only; movement presses vibrate for 28 ms and successful jumps for 35 ms
unless motion is reduced. Accepted casts trigger a 35 ms pulse and
a ripple unless motion is reduced. The ring tracks cooldown. Touch tracking is by screen-touch index against pad
rects; released touches always clear pads. Touch controls appear on touch
devices and web. The full-screen pads overlay is click-through
(`MOUSE_FILTER_IGNORE`) so Pause stays reachable; movement is tracked via
`_input`.

## 8. Policy deployment contract and catalog

JSON schema 1. `Sim.CONTRACT` is both the bridge handshake and the exact
object every policy must carry:

```json
{"schema":1,"simulation":"explicit-1","level":"himavanta-01","observation":"v2",
 "reward":"v2","mapping":"v1",
 "actions":["Idle","Left","Right","Jump","Jump left","Jump right"],
 "features":["x","gapDistance","gapWidth","height","vx","vy","grounded","goalDistance"]}
```

| Aspect | Rule (`policy.gd` 108 lines; `catalog.gd` 53 lines) |
| --- | --- |
| Size limit | Files >16 MiB (16,777,216 B) or unreadable rejected |
| Contract | Must equal `Sim.CONTRACT` field-by-field (`"Incompatible version"`; schema numeric) |
| Metadata | Strings `name,id,run,agent,created,kind` non-empty; `algorithm` string; optional numerics `episodes,steps,seed,seconds` finite ≥0 |
| Kinds | `kind ∈ {best, manual, final}`; `best` requires successful evaluation; `best`/`evaluation` if present need bool `success` + numeric `steps,reward` |
| Q-learning | `table` keys match the §6 key format (near −12..12 / far 2..6 prefixes); each row exactly 6 finite numbers, abs ≤1e30 |
| DQN | `network="8x64:relu,64x64:relu,64x6:linear,input-major"`; `weights` = 6 alternating matrix/bias tensors, dims [8,64,64,6]; ReLU/ReLU/linear, input-major |
| Inference | Read-only greedy; no learning in the game. Q unseen key → empty values → Idle (0). DQN input-major matvec. Argmax first-index tie |
| Catalog | Scans `res://policies` then `user://policies` for `*.json`; `entries[0]` = Random baseline; invalid files kept disabled with translated issue; `preferred` = imported file else first successful Best; imports stored SHA-256-named under `user://policies/` |

Import accepts JSON up to 16 MiB from file dialog (native), hidden web
`<input type=file>` + FileReader, or Paste JSON. Unsupported legacy
structures and differing recorded evaluations are rejected (§12.5). No
replay or optimizer state is ever exported.

Bundled tracked policies (only tracked `policies/*.json`):

| File | Size | Identity / recorded evaluation |
| --- | --- | --- |
| `policies/q.json` | 95,766 B | `Legacy AI-1 · run-b9772609…`, kind best, created 2026-11-22, episodes 3400, steps/seed null; table **723 keys** × 6; evaluation = best = success, **500 steps**, reward 195.5 |
| `policies/dqn.json` | 109,252 B | `Legacy AI-1 · run-a4691274…`, kind best, episodes 1000, steps 760893, seed null; success, **466 steps**, reward 190.18, furthestX 1472 |

## 9. Godot application shell (`scripts/main.gd`, 1605 lines)

Owns menu, Human Play, Watch AI, inspector, pause/settings dialogs, policy
import, HUD wiring, chapter intro, and episode resets. UI is built in code
over `scenes/main.tscn` with `fantasy.gd` helpers.

### 9.1 Settings (`user://settings.cfg`, section `game`)

| Key | Default |
| --- | --- |
| `language` | `"en"` (`en`/`my`, persisted, menu rebuilt or settings refreshed) |
| `opening_seen` | false until the opening finishes or is skipped |
| `reduced` | false (reduced motion: see each presentation system) |
| `music` | true; `volume` 1.0; `effects` 1.0 (sliders; music base −12dB) |
| `touch` | touchscreen/mobile detected |
| `speed` | 1 (Watch playback 1/2/4, persisted) |
| `effects_quality` | `"Medium"` (Low/Medium/High, §11.5) |

Language/reduced changes additionally sync to the web shell via JS
`zawgyiDisplayPreferences(locale, reduced)`. Music loops (except headless);
it dips −7dB during the chapter intro and restores after. Forest audio is
paused when suspended or not running (terminal presentation excepted).

### 9.2 Human Play

Top-left banner: level emblem + `LEVEL 01` kicker (11pt) + `Himavanta
Forest` (19pt) + 150px ornamental divider over a soft backdrop. Top-centre:
journey-progress track (width `clampf(hud.x·0.22,168,248)`) with percent.
Top-right holds Pause, with the debug label on debug runs. The level
name yields to the emblem when space is tight. The [field guide](godot-game/scripts/field_guide.gd)
uses a single content-sized panel up to 260 px wide. Keyboard and controller
hints sit 12 px below the progress group. Touch hints point to the relevant
pad and leave its hit area unchanged. The panel fades up over 220 ms and
fades out over 160 ms. Reduced motion uses static cues.

Human play introduces movement, jumping and sustained ascent before the
first meeting. Reaching the next platform advances the story even if a
lesson was skipped. After the meeting, a one-second staff reveal precedes
the cast prompt. An accepted cast clears the prompt immediately. Later
hints cover facing the first patrol, cracked ground and the first shrine.
Trial banners take priority. Completed lessons survive retries and reset
on chapter restart. Debug runs, Watch AI and headless training skip hints.

Hero dust and magic use the existing soft glow texture with separate
earth, gold and emerald tints. Quality settings scale the emitter counts.

[Fantasy UI](godot-game/scripts/fantasy.gd) extends the existing keyed
motion and press helpers with float_in for banners and gild for
title and relic reveals. Low quality omits banner and relic-panel particles.
Settings sliders update the mix immediately and use one pickup preview
routed to the adjusted bus. Dialogue retains shaped text and adds speaker
colours and controller input. The completion panel staggers recorded time,
deaths and trial count, then shows the configured relic count.
Restart is available via the `R` key, the pause-menu Restart button, and
the result dialog ("Try again"/"Play again"); a human restart rebuilds the
screen via full `play(false)` (including the chapter intro, §11.6). Pause
is blocked during the intro and when terminal; opening the pause menu first
cancels a running intro, freezes the camera, and shows Paused / Leave /
Settings / Restart. Focus-out suspends and auto-pauses.

### 9.3 Watch AI

Spectator dock: journey progress, steps, reward, current action name,
toggle (Start/Pause), speed button (1×→2×→4×→1×), Details button. Policy
picker cards show Compatible/Recommended captions and metric grids;
malformed/incompatible entries are disabled. Watch restart **keeps the
selected policy** (`_reset_episode(true)`) rather than reloading the catalog
default; changing policy (`select`) uses `_reset_episode(false)` — no
chapter intro. Dashboard refresh is throttled (terminal or ≥12 steps since
last); reward flashes on change. The end summary compares playback against
the recorded Best evaluation when present.

Inspector tabs (`dashboard.gd` 91 + `plot.gd` 53):

| Tab | Contents |
| --- | --- |
| Decision | Last pre-action observation: chosen action, highest value, per-action Q values (%.5f) or "unavailable" for random/unseen, grounded, velocities, gap distance, all 8 features (%.4f) |
| History | Saved config, exploratory rate, recent rewards (plot: last 120 finite samples, gold polyline or per-action diverging bars), evaluation history (last 120 rows) |
| Details | Identity (run/agent/algorithm/seed/date), steps/episodes/duration, recorded best, final/current evaluation |

`_final_details` reparents the inspector into a modal over the result
dialog. Inspector width ≤408px, centred at 80% for the Details dialog else
right/top; tests assert it never overlaps the dock and encloses the panel.

### 9.4 Dialogs, lifecycle, rotate hint

Modals: dim `030e0b99`, ornamented frame, scrollable body + footer, enter
scale 0.96→1; height fractions 0.85 Policies / 0.80 default / 0.65–0.68
Paused/Result. `_back()` is the dialog state machine (Back from Details
returns to Result with the inspector reparented). `_clear_screen()` cancels
the intro, disconnects web callbacks, stops/frees the forest, and builds a
fresh screen + click-through HUD. `_exit_tree()` stops music and all forest
audio. The HUD root ignores mouse so Pause and touch pads stay reachable.

Rotate hint: created only on native mobile; full-screen dim (z100) with a
phone icon oscillating ±90° (0.55s tween loops, static under reduced
motion) and "Rotate your device" text, visible whenever portrait. On web,
portrait handling lives in `web/shell.html` (§11.10).

### 9.5 Menus

| File | Role |
| --- | --- |
| `menu.gd` (231) | Landing: emblem (aura pulse, float, orbiting sparks), `ZAWGYI` title (Cinzel 53 / Myanmar 40, gold-sheen sweep ~7.4s), lotus ornament, subtitle, Play/Watch buttons (appear 0.55/0.65s), top-right Music/Language/Settings utilities (≥56 physical px targets); hover/focus tracking, default focus Play |
| `menu_button.gd` (123) | Illustrated choice buttons: highlight light tween, utility square-fit, red tint when music off |
| `menu_forest.gd` (179) | `menu-background-1920x1080.png` cover-fit + `menu_light.gdshader` overlay (stone glow, sun shafts, valley mist); motes (fireflies 20, dust 16, leaves 4, embers 10) |
| `menu_magic.gd` (165) | Per-button aura/wings/motes/sweep carrier (PLAY 4.8s, WATCH 5.6s periods) |
| `menu_type.gd` (48) | Custom-shaped text measured by glyph-contour ink rect so Burmese marks centre correctly |
| `menu_gold.gdshader` / `menu_light.gdshader` | Glyph-local gold sweep / backdrop light overlay |

## 10. HUD and fantasy UI (`scripts/fantasy.gd`, 755 lines) — presentation only

Palette: GOLD `#e8c987`, IVORY `#f2e5cc`, MUTED `#bdb69d`, DARK `0c211bfa`,
FOREST `17332aed`, EDGE `#b58c46`, HUD golds `#F5E8C8/#D6B875/#FFF0B3`,
`#8D8058/#142C27/#081B16/#FFF5D6`; `GAP=8`, `QUICK=0.11`, `FADE=0.22`,
`SAFE_MARGIN=(14,10)`. Default theme font is the bundled Myanmar font;
`display_font()` selects Cinzel (Latin) / Myanmar (Burmese) FontVariations
by locale and weight. Safe-area handling maps web CSS insets
(`zawgyiSafeInsets()`) or `DisplayServer` safe area.

| Component | Behaviour |
| --- | --- |
| `LevelEmblem` (44px) | Breathing diamond emblem, vertex ticks, numeral `"01"` (15pt) at `centre + number_offset`, `#FFF0B3` |
| `level_backdrop()` | Soft 256×64 radial-gradient plate (`#142C27` α0.55→0) behind the banner |
| `OrnamentalDivider` | Reveal + shimmer (150px in Human HUD) |
| `JourneyTrack` | Gold track, milestone thresholds 0.25/0.50/0.75 with crossing pulses, luminous diamond marker, stone destination (AtlasTexture (0,210,249,272)), centred percent; tween 0.25s Human / 0.08s Watch 1× / snapped ≥2×; resets on restart; idle breathe/shimmer static under reduced motion |
| `numeral_offset(font,text,points)` | Static helper: shapes text via `TextLine`, walks glyph contours accumulating pen advance, returns `−(bbox centre)` for optical centring (fallback width/ascent heuristic). Used by HUD emblem and chapter-intro emblem |

Level-enter fade/slide (`_begin_level_enter`, 0.5s) runs on Human entry,
after the chapter intro, and on reduced-motion toggle in-game.

## 11. Presentation systems

Everything in this section is presentation-only: it reads simulator
snapshots/transitions, keeps its own RNGs and bounded counts, is gated by
the effects-quality tier and reduced motion, and never modifies simulation,
collision, rewards, or the policy contract.

### 11.1 Forest scene and hero animation (`forest.gd`, 597 lines)

`render(env)` drives hero pose, stone, camera target, transition SFX/FX,
and ambient-loop volumes from snapshots. Sprite frames are built in code:

| Animation | Source | Spec |
| --- | --- | --- |
| Stone | `philosopher-stone.png` | 9 frames @8fps, custom EDGES [0,249,497,743,989,1238,1478,1715,1950,2172], region y210 h272; at GOAL, base_y 403, scale 36/272, bob ±3px @1.4 rad/s unless reduced |
| Hero idle/walk/rise/fall | `spritesheet.png` (1774×887) | idle 2@2fps; walk 4@0.14s; rise/fall 1@6fps; normal scale 82/444, offset (0,−196), `flip_h = vx<0` |
| Win | `zawgyi_victory.png` | 8 non-loop @6fps; scale 82/362, offset (60,−156); victory camera zoom + one-time celebration (stone ring, hero burst/ring, Pickup/Sparkle/Fanfare players) |
| Lose | `defeat_nimation.png` (sic) | 8 non-loop @8fps; scale 82/512; `FEET=[476,477,478,478,450,441,439,440]` lose offsets |
| Fall death | `fall_death.png` | §11.7 |

Transition feedback fires only on real step edges and only when
`_can_play()` (not headless ∧ speed==1 ∧ not intro): run-start dust, skid on
vx sign flip, land burst+squash+shake when previous vy>300, jump burst+ring,
gap-cleared chime, footsteps on walk frames 1 and 3 in story and every 14 moving ground ticks in classic, falling whistle
(≥10 airborne steps ∧ vy>20, once), episode-start on first step.

### 11.2 Responsive camera (`camera_controller.gd`, 203 lines, `ResponsiveCamera`)

`forest.gd` feeds targets via `set_follow_target(feet,vx,grounded,speed,snap)`;
the camera smooths in its own `_process` (own smoothing off, limits
0,0 to layout width,540). Zoom derives directly from the effective viewport
(`canvas_items+expand` ⇒ no double scaling).

| Constant | Value |
| --- | --- |
| Hero height world | 82px; ratio by aspect/touch (below) |
| Smoothing (pos/look/zoom) | 11.0 / 4.5 / 9.0, exponential `1−exp(−kΔ)` (Δ scaled by playback speed) |
| Look-ahead | 0.065 × visible width while moving, easing to zero at rest; never under reduced motion |
| Dead zones | X 0.008 of visible width, Y 0.5 px tolerance |
| Ground anchor | 0.78 screen fraction; holds through jumps and tracks drops beyond 24 px unless motion is reduced |
| Victory zoom | ×1.12 over 0.9s smoothstep; cancelled by reduced motion/snap |
| Min visible width | 460px |

Hero-height ratio: aspect<0.9→0.25; touch/mobile ≥2.3→0.25, ≤1.45→0.24,
else 0.275; desktop ≤1.45→0.24 else 0.22.
`visible_height = clamp(82/ratio, min 460/aspect, max 540)`;
zoom = `vp.y/visible_height`. Position is world-clamped (centred when the
view covers the world). API: `set_follow_target`, `set_frozen`,
`set_reduced_motion`, `reset_smoothing_state`, `begin/cancel_victory_zoom`,
`refresh_zoom_target`, `visible_size`, `viewport_params`. Snaps occur on
episode start/reset, human respawn and intro activation.

### 11.3 Parallax (`parallax_controller.gd`, 64 lines)

The six backdrop sheets live on two independent `CanvasLayer`s
(`DistantBackground` −2, `MidgroundBackground` −1, both
`follow_viewport_enabled=false`) and are positioned in code each frame —
not by engine parallax scrolling. Only `FoliageFrame` and the
`foreground.gd` ferns use engine `Parallax2D`. Each sheet's `Art` is scaled
to `Sim.HEIGHT/tex_height`. In story play, ForestNear and MountainsTemple
repeat in the same direction. [forest_join.gdshader](godot-game/scripts/forest_join.gdshader)
blends 150 and 380 source pixels respectively at their joins. The foreground
uses a 181 px overlap and masks three detached patches below the vines.
Other background sheets retain mirrored neighbours.

Per-layer travel `Vector3(x, y, zoom-influence)`, applied after the camera
(`process_priority = camera+1`, also on `size_changed`):
`base=vp.y/540`; `lens=zoom.x/base` (removes expand-height factor);
`factor=max(vp.x/sheet_width, base·lerp(1,lens,z))`; x-origin clamped by
margin in classic and wrapped across repeating sheets in story, y from camera centre plus `extra_height·0.7` registration for the
lower canopy.

| Layer | x | y | zoom influence |
| --- | ---: | ---: | ---: |
| `DistantBackground/Sky` | 0.05 | 0.00 | 0.00 |
| `DistantBackground/MountainsFar` | 0.15 | 0.00 | 0.00 |
| `DistantBackground/MountainsTemple` | 0.30 | 0.05 | 0.00 |
| `MidgroundBackground/CanopyMist` | 0.50 | 0.10 | 0.10 |
| `MidgroundBackground/CanopyTeal` | 0.65 | 0.15 | 0.20 |
| `MidgroundBackground/ForestNear` | 0.78 | 0.30 | 0.40 |

Sky/peaks have no vertical travel or zoom influence (canvas scale invariant
to camera zoom — asserted by `check_background`, §16). **Parenting rule:**
layer-bound effects must be parented into the layer sheet — flock under
`DistantBackground/MountainsFar/FlockLayer`, waterfalls under
`MidgroundBackground/ForestNear/WaterfallLayer` (full CanvasLayer paths, no
fallback). Tests assert `FlockLayer/Flock0` and `WaterfallLayer/Waterfall0`
exist.

### Debug Tools

Debug builds expose the tools from the menu and human pause dialog.
Each destination creates a fresh story scene and initializes checkpoint
credit, visits and safe feet before the camera snaps. Trial jumps include
the introductory visit. Sanctuary starts 240 px before the Guardian trigger.
Direct event tests reuse the dispatcher and discovery skip path.
Replay Ending Cinematic uses the Chapter Completion starting point and
plays the ending before showing the debug result.
Debug results include preset trials and show only the current session’s
time and deaths. Campaign flags are write-protected for these sessions.
Main Menu, Restart and Replay Chapter leave the debug session.

### 11.4 Terrain (`scripts/terrain/`)

**Active:** `terrain_renderer.gd` builds one primary
`Sprite2D` per selected ground segment from complete platform sprites
`assets/terrain/platforms/platform-01…04-*.png` (1050×960, 1088×913,
1130×864, 1275×768 RGBA). Measured source anchors (px): P1 L18/R1033/Y209;
P2 L19/R1069/Y147; P3 L10/R1120/Y120; P4 L7/R1267/Y171. Uniform scale =
segment width / anchor span; holder at `(x0−L·s, surface(i)−Y·s)`, `z_index=2`,
`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`. No tiles/foundations/edges underlay.
P11 uses `assets/platforms/forest/elevated/platform-elevated-ancient-tree.png`
under Platforms at world depth 1, behind ground (2), hazards (3) and hero (4).
The full 1024 × 1024 texture follows the main branch anchors and `Sim.LOOKOUT`
at 0.25× with mipmaps and alpha border correction. The canopy uses source alpha.
The exposed roots start about 36 px inside the left edge. The bank covers the bottom 13.5 px.
A soft shadow sits at the root contact on P11. The branch and thorn positions are shared by Human Play and the Python combat bridge.

The final story segment keeps its first 720 px and four approach sprites.
A mirrored section of platform 04 meets
`assets/platforms/forest/platform-sacred-sanctuary.png` at x=10556.76.
Both use source columns [145, 1267) at 0.42× with grass y=171 at world
y=405. The 1276×768 sanctuary has 97 transparent rows above the artwork.
Its altar spans roughly y=98–294 (82 world pixels). The painted foreground
paving projects below the grass line and has no separate collision.
This artwork replacement preserves segment 17, encounter distances, HUD
progress, rewards and RL observations. No policy migration or retraining is needed.
Enable debug drawing with `ZAWGYI_TERRAIN_DEBUG=1`.
`apply_quality()` is a deliberate no-op.

Classic alignment (terrain check, §16): P1 scale 0.2759, 0–280, bottom 627;
P2 0.2905, 345–650, bottom 643; P3 0.3018, 715–1050, bottom 645; P4 0.3373,
1125–1550, bottom 621 — surface line 420.0 in all cases.

**Retired (kept on disk, do not re-enable):** `terrain_segment.gd` (65),
`terrain_theme.gd` (14), `terrain_decor.gd` (87). Headers state
reference/recovery only; `terrain_segment.gd` references assets that now
exist only under `raw_assets/terrain/unused/`, so re-enabling it would
break. `platform_decor.gd` (scene `Decor`, 123) likewise builds sprites then
forces `visible=false` (`apply_quality` always false) — its grass/moss/vine
assets ship but render nothing.

### 11.5 Living-forest ambience and FX

| File | Role |
| --- | --- |
| `fx_config.gd` (56) | Tiers LOW0/MEDIUM1/HIGH2 (default Medium); seeded RNG `0x5EED+20261226`; ambient [10,26,44], petals [4,10,16], mist [1,3,4], rays/wildlife/decor ≥MEDIUM, hero particles [6,12,20], particle scale [0.7,1.0,1.25], glow α [0.4,0.7,1.0], wind 14 |
| `fx_textures.gd` (115) | Cached procedural textures: soft disc/glow 64², spark 6², mist puff 256×64, petal 10×7, frond sprig 96², `glow_sprite()` |
| `forest_ambience.gd` (classic configuration) | Own RNG (`0xA17B+77`). Fireflies 44 gold (7s) + 18 pale-green low (9s); petals 16 / leaves 12 drift; 4 mist bands (y 300/372/452/508) wrapping; 5 sun-ray holders @18°; 4 cloud wisps parented to `Sky`; 2 butterflies; 2 flocks (§11.8); waterfalls (below). `fx_zoom_inverse()=1/camera.zoom` counter-scales world-particle sizes. Reduced motion: counts ×0.35, mist band 0 only; rays/wildlife need tier≥MEDIUM ∧ ¬reduced; waterfalls and clouds are **not** tier/reduced-hidden |
| `hero_fx.gd` (190) | Pools: staff glow+sparks, run dust 14, burst 20, magic burst 18, trail 16, ring pulse 0.7s, squash 0.16s; budgets scale with tier, ×0.4 reduced, ×1/speed |
| `stone_fx.gd` (73) | Halo 120px pulsing, orbit sparks [6,14,22], celebrate ring 0.5→3.2×/0.9s |
| `foreground.gd` (44) | Parallax2D 1.12 z20 ferns (`fern-fronds.png`, tint `#274A3C` α0.4–0.6); hidden under reduced motion |

**Chapter I atmosphere.** [forest_atmosphere.gd](godot-game/scripts/forest_atmosphere.gd)
replaces the legacy butterflies, fireflies, mist, rays and waterfall particles
in rendered story scenes. Birds, clouds, petals and leaves still come from
`forest_ambience.gd`. The simulator never creates this presentation layer.
Classic and headless scene checks retain the original ambience described above.

| Section | Start x | Atmosphere |
| --- | ---: | --- |
| Entrance | 0 | Warm daylight, gentle breeze, golden butterflies |
| Courage | 1357 | Strong golden highlights and livelier plants |
| Trust | 3319 | Turquoise haze, mystical butterflies and fireflies |
| Determination | 5705 | Deeper canopy shadows and strongest leaf drift |
| Heart of the Forest (sanctuary) | 8028 | Quiet wind, golden shafts, emerald light and denser insect clusters |

Wind, shaft intensity, shadows and mist tint blend across 440 px around each
boundary. Rooted flower patches and ferns share a wind material. The hanging
foliage uses a top anchor. Terrain paintings remain static. Two canopy layers
carry edge-faded mist. Four curved strips on ForestNear and MountainsTemple
sample eight flow cells at 12 fps for highlights with eight splash cells at
6 fps. Waterfall overlays repeat with their parent artwork. Alignment still needs visual
review while scrolling, especially at the two-step cascade.

Six-cell insects use world anchors, a separate seeded RNG and viewport
culling. Golden and mystical butterflies animate at 12 and 10 fps, rest
near flowers and lift away from the hero. Fireflies pulse at ruins, mushrooms,
shrines and the altar with 3 fps animation. Medium/High draw up to 5/10
butterflies and 10/20 fireflies. Low or reduced motion keeps static plants
and sacred glows and disables the new animation. Device performance is unmeasured.

Classic waterfalls: `FALLS=[(148,378),(1290,278)]` measured on `forest-near.png` at
1550×540, rooted under `ForestNear/WaterfallLayer` at `x·3·540/1550≈×1.045`
(parent sheet is scaled); 22 streak particles (0.55s, 90–140px/s down), mist
puff at y+62, 8 splash sparks at y+64. `forest.gd` `FALLS_X=[148.0,1290.0]`
drives proximity audio.

### 11.6 Opening story and chapter intro

Each **Play Game** selection and **Settings → Replay Story** load
`scripts/story_player.gd` and the Chapter I sequence in `scripts/opening_story.gd`.
The ending sequence in `scripts/ending_story.gd` uses the three JPEGs in
`assets/cinematics/chapter-01/ending/` for 5, 6 and 7 seconds. The river
shot fades in the localized Chapter II title. Reduced motion keeps the
illustrations still. The forest loop dips during playback and fades out
on exit. Watch AI and headless training bypass both stories.

The four opening JPEGs in `assets/cinematics/chapter-01/` play for 6, 7, 7 and 6 seconds.
The player holds the outgoing illustration only during a crossfade. Reduced
motion keeps caption fades and cuts decorative motion. The menu music dips
through the story and the discovery uses the existing sparkle effect.

The story runs before forest creation with simulation stopped. Completion
and skip save `opening_seen` and enter human play. The menu currently ignores
this flag so the story plays every time. Restart, Watch AI and
headless runs bypass the story. The existing chapter intro has its own
eligibility rules below.

#### Tay Yi and the forest trials

The opening meeting starts on grounded arrival at x ≥ 1068, after the
second gap. Courage begins at the entrance arch (x 1357).
Later visits use grounded positions on
the same rest platforms as the shrines. A jump past a trigger starts the visit
on landing. Coordinates are in world pixels.

| Trial | Shrine activation x | Next visit | Visit x |
| --- | ---: | --- | ---: |
| Courage | 3299 | Trust | 3344 |
| Trust | 5685 | Determination | 5715 |
| Determination | 8008 | Farewell | 8728 |

In `scripts/main.gd`, `visits_finished` advances on departure or skip.
Shrine progress and visits survive respawn. The farewell takes priority
even if a jump crosses the Guardian threshold. `scripts/trial_banner.gd`
uses the chapter divider in the safe area. Titles appear during movement.
Completion uses the shrine’s existing gold motes, chime and vibration.
The grounded encounter dispatcher waits for the banner to exit before
starting an approach. Pause hides and freezes the banner. A single skip
button changes from Skip Story to Skip Dialogue as speech begins.
Closing stops the current sequence before the departure or result handoff.

Every human Chapter I load includes the meeting, including full restarts.
Checkpoint retries stay in the same scene and skip the meeting. The HUD stays hidden and simulation stays stopped through the
encounter. Skipping the opening or title still leads to the meeting.
Skip Dialogue applies only to the current run. Watch AI and
headless training bypass the encounter. Reduced motion goes directly to
the perched bird with instant lines and no camera movement.

- `scripts/tay_encounter.gd` coordinates the curved approach, landing at
  94 px ahead of the hero for the opening and at stage-specific offsets later.
  Its VISITS entries define trigger offsets, approach, facing and departure. It restores the
  camera offset and hero pose on teardown. The forest owns the temporary
  `scenes/songbird.tscn` sprite, which has no physics nodes.
- `scripts/songbird.gd` slices transparent RGBA strips in
  `assets/characters/songbird/sprites/`. Fly uses eight 352 px squares at
  12 fps. Land, idle, talk and takeoff each use six 416 px squares at
  10, 4, 8 and 12 fps respectively. Land and takeoff play once.
- `scripts/awakening.gd` supplies entries with speaker `id`, translation keys
  `name` and `text`, and a `portrait` texture. Optional fields are `animation`,
  `sound` (AudioStream) and `event` (StringName). Add Burmese translations in
  `scripts/locales.gd`. The default bird portrait is the in-game copy of
  `raw_assets/creatures/songbird-base.png`.
- `scripts/dialogue.gd` handles safe-area layout, text shaping, grapheme
  boundaries, input and signals for start, speaker changes, line start and
  completion, cinematic events, completion and skip. The host retains the
  gameplay input lock until the departure or skip fade ends.

#### Chapter intro (`chapter_intro.gd`, 447 lines)

Full-rect presentation overlay: dim + radial vignette, letterbox bars
(4.5% of height), golden diamond emblem with chapter numeral, chapter
label, serif title, centre-expanding divider, subtitle, drifting golden
particles (26 seeded points, seed 20261228), skip hint. Colours ivory
`#f5ebd5`, gold `#d9bc80`, bar `Color("020806",0.96)`. Signals `finished`,
`entrance(progress)`. `BASE_DURATION=4.2s`. No simulation steps run while it
is up (`_physics_process` early-returns on `not intro_done`).

Timeline (sine ease-in-out): dim α→0.38 + bars 0–0.45s; vignette 0–0.65s;
emblem fade/scale 0.88→1 from 0.2s, sweep 0.55s; chapter label 0.45s; skip
hint 0.55s; title 0.6s (46pt·scale, clamped 26–54); particles α→0.7 at
0.65s; divider reveal at 0.9s; subtitle at 1.15s; **`entrance` emitted
linearly over 1.6–3.65s**; fade-out 3.65–4.2s → `finished`. Reduced motion:
static show + 0.5s. `skip()` kills the tween, emits `entrance(1.0)`, fades
0.28s. `cancel()` tears down instantly without emitting. Any non-echo key
press, touch press, or left-click skips (`matches_skip`); the host swallows
the held input until release so the skip press cannot move/jump.

Host wiring (`main.gd`): plays on normal Human entry and restart. Debug,
Watch AI, reduced motion and headless runs bypass the walk-in. Numeral `"၁"`/`"I"`, texts
`CHAPTER I` / `Himavanta Forest` / `The Awakening` /
`Skip Story`. Music dips −7dB (0.35s, restored 0.45s);
`VictorySparkle` chime at 0.45s (see §18 #2); HUD hidden, then faded in;
level-enter animation and contextual hints follow.

Hero walk-in (`forest.walk_in`, driven by `entrance`): camera frozen; hero
starts at the visible left edge minus half the walk-frame width and walks
to spawn braking over the final fifth (`distance = p if p<0.8 else
0.9−2.5(1−p)²`, ÷0.9); `walk` while 0<p<1 else `idle`; footstep SFX on walk
frames 1/3 at `effects_db−12` (bypasses the usual play gate);
`hero_fx.present(...)` per update. On finish: idle at spawn, footsteps
stopped, camera unfrozen.

### 11.7 Falling-death cinematic (`forest.gd`)

For gap falls only (`reason=="Fall"` without hazard contact, termination timing unchanged,
no `lose` pose, no imaginary floor, no ground-collapse animation). Total
0.9s: A 0–0.2s intro frames 01–02 (10fps); B 0.2–0.5s loop frames 03–06,
tilt ramps to 8°, golden `FallDeathTrail` (6 particles) only here, decaying
camera-offset shake 0–0.45s in classic only (story uses an edge fade); C 0.5–0.7s fade,
hero hidden; D 0.7–0.9s staging. Visual fall continues with sim gravity.
Assets: `raw_assets/zawgyi-fall-death-spritesheet.png` →
`tools/process_fall_death_assets.py` →
`assets/characters/zawgyi/fall_death.png` (6 cells 387×444). Sounds:
`FallingWhistle` + `Fall` at start, `VictorySparkle` chime at ~0.6s (§18 #2).
Skipped at presentation speed ≠1 or reduced motion. Human falls use the
retry path in §5. In Watch AI,
`main.gd` defers the result dialog until
`forest.fall_death_in_progress()` is false; `_reset_episode` calls
`forest.cancel_fall_death()`. The ravine result dialog jewel is the hero
`lose` frame 7 (same as other deaths).

### 11.8 Creatures

**Distant flock:** two flocks under `DistantBackground/MountainsFar/FlockLayer`,
`AnimatedSprite2D` "fly" 6fps over `assets/creatures/flock-frame-0..3.png`
(485×152; white keyed by darkness, union-cropped so flap phases register).
Scales **0.16 / 0.12**, alpha 1.0/0.88, mid-teal treatment (~82–85% of source
colour, alpha ramp ending 55 — solid, not near-black, not washed out).
Drift 14–20px/s rightward, bobbing, y clamped 60–170, wraps. Gated by
wildlife tier ∧ ¬reduced; reduced pauses flapping.

**Tay Yi** uses `scenes/songbird.tscn` and the sprites in
`assets/characters/songbird/` for story encounters and the altar perch.
Keep the character separate from ambient wildlife.

### 11.9 Audio

Three synthesized WAV cues in `assets/audio/effects/` provide the cast,
impact and defeat sounds through the existing effects volume and pause controls.
No dedicated combat recordings were supplied.

16 MP3s in `assets/audio/`: music loop 40s (−12dB base, loops in code) and
15 effects (birds 16s, waterfall 12s, stone hum 8s, pickup 2.15s,
episode_start 0.6s, jump 0.4s, land 0.3s, footstep 0.15s, skid 0.3s, fall
1.34s, falling_whistle 0.8s, gap_cleared 0.5s, timeout ~1.45s,
victory_magic_sparkle 3.15s, victory_fanfare 6.1s). Forest SFX are gated by
`_can_play()` (silent headless / Watch speed≠1 / during intro, except intro
walk footsteps). Proximity loops by hero x: birds constant −24dB+effects;
waterfall −30→−10dB within 420px of falls (148/1290); stone hum −30→−12dB
within 260px of the goal.

> **Known issue:** the `VictorySparkle`/`VictoryFanfare` players in
> `forest.tscn` have no stream assigned and no script loads the victory
> MP3s, yet code plays them (victory celebration, fall-death chime, intro
> chime). Those plays are almost certainly silent. See §18 #2.

### 11.10 Localization, fonts, and the web shell

`locales.gd` (157 lines): static `MY` dictionary, **139 EN→Burmese
entries**, installed once (idempotent static flag) as a `Translation`
(locale `my`); English is the source text. Keys cover menu/HUD/journey,
chapter intro, loading (`ZAWGYI`, `Entering Himavanta Forest…`,
`Unable to load Zawgyi.`), effects quality, rotate hints, policy errors,
feature names. There are no `.po`/`.csv` files.

Fonts (all licenses shipped in `assets/fonts/`, OFL included in every export
preset): `Cinzel.ttf` (Latin display), `Cormorant.ttf` (serif/italic),
`Myanmar.ttf` — the Noto Myanmar font file (OFL: "Copyright 2022 The Noto
Project Authors"). `display_font()` picks Cinzel↔Myanmar by locale with
weight/spacing variations; Burmese gets zero letter-spacing where Latin
gets spacing.

`web/shell.html` (556 lines) is the custom Godot web shell: a loading
screen mirroring `loading.gd` (stone sprite CSS, progress bar/percent),
portrait rotate hint, safe-area insets, reduced-motion CSS, and the JS API
the game calls — `zawgyiSafeInsets()`, `zawgyiDisplayPreferences(locale,reduced)`,
`zawgyiCanFullscreen()`, `zawgyiFullscreenActive()`,
`zawgyiSetFullscreen(bool)`; events `zawgyi-ready` (from `loading.gd`) and
`zawgyi-fullscreen` (settings switch, cleaned up on tree exit).

## 12. Python training system (`ai-training/`)

Python owns all new training, evaluation coordination, experiments, and
deployment export. It reuses the headless Godot process and never reproduces
physics/rewards/encoding. Dependencies: `numpy>=1.24`, `matplotlib>=3.7`
(no upper bounds/pins; code needs Python 3.10+).

| File | Lines | Role |
| --- | --- | --- |
| `bridge.py` | 71 | Client for one headless Godot bridge process (§12.1) |
| `learning.py` | 131 | Configs, Q-learning, learner construction/loading, greedy evaluation (§12.2) |
| `dqn.py` | 131 | NumPy DQN: replay, manual backprop, Adam (§12.2) |
| `train.py` | 297 | Seeded single/multi-agent training, CSV logs, checkpoints, summary (§12.3–12.4) |
| `evaluate.py` | 24 | Standalone greedy evaluation with Godot inference parity (§12.5) |
| `export_policy.py` | 149 | Validates/publishes policies; converts legacy SQLite policies (§12.5–12.6) |
| `report.py` | 62 | CSV → PNG charts (§12.5) |
| `tests/` | — | `test_training.py` (5 tests), `parity.py`, `reference.mjs` (§16) |

### 12.1 Bridge protocol (`bridge.py` ⇄ `godot-game/tools/bridge.gd`, 44 lines)

```mermaid
sequenceDiagram
    participant Py as Python (Bridge)
    participant G as Headless Godot (bridge.gd)
    participant S0 as Sim slot 0 (training)
    participant S1 as Sim slot 1 (evaluation)
    Py->>G: start --headless --script res://tools/bridge.gd
    G-->>Py: handshake line = Sim.CONTRACT JSON
    Py->>G: ["load", "<policy path>"] (optional warm start / verify)
    G-->>Py: {"loaded": true} or {"error": …}
    loop per step
        Py->>G: [0, action]
        G->>S0: step(action)
        S0-->>Py: snapshot {obs, key, reward, total, done, success, steps, reason, gaps, furthest}
        opt scheduled evaluation
            Py->>G: [1, null] then [1, action]…
            G->>S1: step(action) on independent instance
            S1-->>Py: slot-1 snapshots (learner untouched)
        end
        opt verify mode (evaluate/export only)
            Py->>G: [1, "infer"]
            G-->>Py: {action, values} (no reset/step)
        end
    end
    Py->>G: close stdin → EOF ends the Godot loop
```

| Aspect | Behaviour |
| --- | --- |
| Process | One per `Bridge` context (one per agent). Executable from `GODOT` env or PATH `godot`; args `--headless --path <godot-game> --script res://tools/bridge.gd`; stdin/stdout piped UTF-8, stderr inherited |
| Framing | One compact JSON array per line + `\n`, flushed, `allow_nan=False`. Reader thread queues only lines starting with `{`; EOF queues `None` |
| Slots | `0` training env, `1` evaluation env, `"load"` slot-independent policy load (GDScript owns two independent `Sim`s + one shared `Policy`) |
| Requests | `[env,null]` reset+snapshot · `[env,"infer"]` → `{action,values}` (needs loaded policy) · `[env,int 0–5]` step+snapshot · `["load",path]` validate+load |
| Errors | `{"error":…}` → Python `ValueError` (`Expected [environment, action]`, `Invalid environment`, `Invalid action`, policy issues) |
| Timeouts | 15s per response (`RuntimeError("Godot bridge timed out")`); close waits 2s after EOF then kills. Python never sends `"quit"` — EOF ends the loop |
| Load order | Godot reads+validates the file first; Python then reads JSON and checks only exact contract equality (shape safety lives in `policy.gd`) |

### 12.2 Learners

Both are model-free, off-policy value methods estimating
$Q(o,a)$ — expected discounted return
$G_t=\sum_k \gamma^k r_{t+k+1}$ — updated with the TD target
$y = r$ if terminal, else $r+\gamma\max_{a'}Q(o',a')$.
Q-learning follows Sutton & Barto §6.5; DQN follows the replay/target-network
design of the original DQN paper (basic DQN — not Double DQN, not
policy-gradient). Neither guarantees stable improvement.

| | Q-learning | DQN |
| --- | --- | --- |
| Config | α=0.1, γ=0.95, ε₀=1.0, εmin=0.05, decay 0.997/episode | hidden [64,64], replay 20000, batch 32, update every 4 steps, target sync every 250 updates, lr 0.001, γ=0.99, ε₀=1.0, εmin=0.05, decay 0.995/episode |
| Representation | `{key: [6 floats]}` | NumPy MLP 8→64 ReLU→64 ReLU→6 linear, input-major |
| Update | Immediate: `Q += α(y−Q)` | Replay samples (uniform with replacement) → MSE on the taken action only (other entries target = current prediction; gradient `(pred−target)·2/(batch·6)`) → Adam (β₁0.9, β₂0.999, ε1e-7, bias-corrected; hardcoded, not in CONFIG) |
| Init | Empty table, seeded RNG | Glorot-uniform `√(6/(in+out))` float32 kernels, zero biases; target = copy; Adam moments zero |
| Exploration | ε-greedy; **training** greedy ties uniform among maxima; **evaluation** first-index, no row creation, no RNG draw | ε-greedy; argmax first-index ties |
| Episode end | `ε=max(0.05, ε·0.997)` after every completed episode | `ε=max(0.05, ε·0.995)` |

`ReplayBuffer`: preallocated float32 state/next arrays (capacity×8), intp
actions, float32 rewards, bool done; circular writes; uniform sampling with
replacement. `train_batch()` no-ops below 32 samples (first successful batch
at global step 33). Logged episode `mean_loss` averages returned batch
losses (mean selected-action squared error ÷ 6).

Recorded edge semantics:

- `learner()` builds DQN for **any** algorithm name other than
  `"q-learning"` (no unknown-name check; CLI restricts choices and Godot
  load rejects unknown exported models).
- `hiddenUnits` is effectively fixed at two layers: forward/backprop and
  the `NETWORK` string hardcode 8–64–64–6.
- No environment seed is sent (reset = `null`; GDScript ignores its seed).
  Determinism comes from the simulator; only learner RNGs seed
  (`base_seed + agent_index`).
- Warm starts reload only table/weights (DQN target = copies): RNG sequence,
  ε=1, replay, Adam moments, updates, counters all restart fresh. Same seed
  ⇒ same exploration sequence (actions may still diverge via loaded values).

One training step (slot 0): encode obs/key → ε-greedy action → `step` →
Q update, or DQN replay-add (+ batch train on steps 1,5,9,…). Rendering has
no counterpart in Python training. Legacy browser training (§13.4) runs the
same lifecycle in workers.

### 12.3 Training CLI and lifecycle (`train.py`)

| Arg | Default | Rule |
| --- | --- | --- |
| `--algorithm` | required | `q-learning` or `dqn` |
| `--steps` | 1,000,000 | Per-agent budget, 1–50,000,000 |
| `--agents` | 1 | ∈ {1,2,4,8}; one worker process + Bridge each, seeds base+index |
| `--interval` | 100 | Completed episodes between scheduled evaluations (≥1) |
| `--seed` | 11 | ≥0 |
| `--output` | `<ai-training>/experiments` | Run/agent folders created without `exist_ok` |
| `--checkpoints` | inside experiment folder | Else `<path>/<run>/AI-n` |
| `--load` | none | Warm-start policy (algorithm must match; fresh training state) |
| `--manual-at` | none | Step to save a Manual checkpoint (1–steps) |
| `--charts` | off | PNG charts per finished agent folder |

Run ID = UTC timestamp + `-` + 8 hex chars. Single agent in-process;
multi-agent via `ProcessPoolExecutor` (folders printed in agent order).
`ValueError/RuntimeError/OSError/ImportError` → CLI error (exit 2); other
exceptions propagate; missing NumPy exits with an install hint before
parsing.

```mermaid
flowchart TD
    A["Open Bridge (handshake)<br/>optional warm load"] --> B["learner(seed+index)<br/>config.json + CSV headers<br/>reset slot 0"]
    B --> C["act → step slot 0<br/>Q update / DQN replay+train"]
    C --> D{"episode done?"}
    D -->|"Yes"| E["counters, ε decay,<br/>training CSV row"]
    E --> F{"scheduled?<br/>episode % interval == 0 or at budget"}
    D -->|"No"| F
    F -->|"Yes"| G["fresh greedy eval on slot 1<br/>evaluation CSV row · Selection.update"]
    G --> H{"first/faster success?"}
    H -->|"Yes"| I["save best.json · stale = 0"]
    H -->|"No"| J["stale += 1 only if Best exists"]
    I --> K{"budget or stale ≥ 5?"}
    J --> K
    F -->|"No, manual step"| L["extra eval · save manual.json<br/>Selection/CSV untouched"]
    L --> K
    K -->|"No"| C
    K -->|"Yes"| M["save final.json · summary.json<br/>stop = budget|patience"]
```

**Selection (best/patience):** first greedy success becomes Best; replaced
only by a strictly faster success (equal steps = non-improvement); stale
increments only when a Best exists, so arbitrarily many failed scheduled
evaluations can precede the first success. Stop at budget or 5 consecutive
non-improvements after success (`patience=5` is recorded in config; break
checks use the literal). Evaluation consumes no training steps and uses
slot 1, leaving slot-0 episode state intact. A Manual snapshot runs an extra
evaluation that updates `last` (hence the `evaluation` written into later
summary/final checkpoints) but not Selection, the scheduled list, or the
evaluation CSV; coincident manual+scheduled saves Best first. On patience
break no slot-0 reset precedes the final save (`summary.last_state` is the
terminal snapshot); on mid-episode budget break it is mid-episode.

### 12.4 Outputs and checkpoints

Per-agent tree `<output>/<run>/AI-n/`:

| File | Contents |
| --- | --- |
| `config.json` | `{contract, run, agent, seed, algorithm, config:{…CONFIG, budget, everyEpisodes, patience:5, evaluation:"fresh greedy", agents, source}}` |
| `training_history.csv` | `episode,steps,reward,average100,success,success_rate,furthest,epsilon,mean_loss` — steps = cumulative global step; epsilon logged **after** decay; mean_loss empty without a DQN batch; success_rate = cumulative exploratory wins/episodes |
| `evaluation_history.csv` | `episode,training_steps,success,steps,reward,furthest,reason` (success as `True`/`False`) |
| `summary.json` | Metadata + `steps,episodes,seconds,throughput,epsilon,rewards` (last 10), `success_rate`, `evaluations` (last 10 scheduled `[steps,success,eval_steps,round(reward,3)]`), `evaluation` (last incl. manual), `best`, `stop` (`budget` wins ties), `last_state` |
| `checkpoints/best.json` | Only on first/faster greedy success |
| `checkpoints/manual.json` | Only at `--manual-at` |
| `checkpoints/final.json` | Always on normal loop exit (not after a mid-loop exception) |
| `charts/*.png` | With `--charts` (§12.5) |

Checkpoint JSON = `{contract, id:"<run>/<agent>/<kind>", name, agent, run,
kind, created, …parameters (table | network+weights), steps, episodes,
seconds, throughput, epsilon, rewards≤10, success_rate, evaluations≤10,
evaluation, best}`. Writes are atomic (`<file>.tmp` → replace,
`allow_nan=False`, single-line UTF-8). Partial episodes count toward the
budget but not completed-episode rates. Progress JSON is printed every
10,000 steps, at budget, and on patience break. No replay/optimizer state is
exported — warm starts reset them (§12.2).

### 12.5 Evaluate, export, report

| Tool | Behaviour |
| --- | --- |
| `evaluate.py --policy P` | Godot-validated load → learner (seed 0) → one greedy slot-1 episode with per-step `"infer"` parity (action exact; values atol 1e-4, rtol 1e-5) → one-line JSON `{success,steps,reason,gaps,furthest,reward}`. Greedy evaluation leaves the learner untouched (no RNG/table/weight/replay/ε/optimizer change) |
| `export_policy.py --checkpoint P --output Q` | Load → rewrite temp candidate → reload (full Godot validation) → verify greedy episode → compare recorded `evaluation` on `steps`+`success` (exact) and `reward` (≤1e-6) only → exclusive-create output (`xb`; existing file fails) → print result |
| `report.py <folder>` | Agg backend; thins series to ~5000 points (`stride=(lines−1)//5000`); up to 10 PNGs in `charts/` (`#146154`): training reward/average100/success_rate/furthest/epsilon/mean_loss; evaluation reward/steps(successes only)/furthest/success. Empty series (e.g. Q mean_loss) produce no chart |

Separate exploratory rewards from greedy results in all reporting: a later
policy can be slower or fail after an earlier success, and one deterministic
greedy replay tests one starting condition. Compare algorithms only at equal
budgets/conditions/seeds and retain failures.

### 12.6 Legacy SQLite conversion (`export_policy.py --database --id`)

Read-only SQLite (`mode=ro`, §13.5 schema) → unique
`zawgyi/checkpoint/<run>/<agent>/<kind>` row → metadata gates
(`schemaVersion==1`, id match, kind match, `levelId`, observation/reward
versions) else `ValueError("Incompatible legacy metadata")`. Q: `policy.table`
pairs → dict (repeated keys rejected). DQN: topology must be
Dense/relu/64 → Dense/relu/64 → Dense/linear/6; base64 `$arrayBuffer` decoded
as little-endian float32 and sliced by `weightSpecs` shapes
[[8,64],[64],[64,64],[64],[64,6],[6]] with dtype/name checks and exact
consumption. The candidate is stamped with the **current** contract (legacy
mapping/simulation/schema are not compared in `convert`), then the standard
export flow runs with Node parity: `tests/reference.mjs` checks legacy greedy
actions match and Godot vs TypeScript states/obs/keys/rewards agree within
1e-10 (§16). Requires Node with TypeScript support + `legacy-web` npm
dependencies (incl. `@tensorflow/tfjs`). Normal play and new Python training
need no Node.

## 13. Legacy browser baseline (`legacy-web/`)

Preserved, independently runnable React/TypeScript app. Its SQLite policies
and results are protected research data. It is the parity reference for the
Godot simulator and the source of the bundled legacy policies in §8.

### 13.1 Stack, build, architecture

`package.json`: private ESM, **no `engines` field / `.nvmrc`** (Node floors
in prose only: app 22.12+, offline/parity tested 26.4). Scripts: `dev`,
`build` (`tsc -b && vite build`), `lint`, `format`, `preview`, `test`
(watch), `test:run`, `typecheck`. Runtime deps: Phaser ^4.2.1, React 19.3,
TensorFlow.js ^4.22, Recharts ^3.10, i18next stack, `idb-keyval`; **`zustand`
declared but never imported**, **`vitest ^5.1` under `dependencies`**.
DevDeps: Vite 8, TypeScript ~6.0, ESLint 10, Prettier 3.
`vite.config.ts` (8 lines) registers `[react(), policyStorage()]` (middleware
self-skips in test mode). TS is solution-style: app config (strict-ish,
`noUnusedLocals/Parameters`, `erasableSyntaxOnly`, `verbatimModuleSyntax`,
ES2023) + node config (`vite.config.ts` only; server checked transitively).
ESLint forbids `src/modules/*/domain/**` (non-test) importing
app/features/presentation/infrastructure/React/Phaser/idb (no-restricted-imports).
Prettier: semi, single quotes, trailing commas, width 100.

```text
legacy-web/
├── index.html, vite.config.ts, tsconfig*.json, eslint.config.js, .prettier*
├── public/assets/        audio, backgrounds, branding, characters, objects,
│                         terrain/grass-platform.png, ui/buttons (18 files + 2 .DS_Store)
├── server/               policy-storage.ts (+ test) — Vite SQLite middleware (§13.5)
├── src/
│   ├── main.tsx          i18n import → IndexedDB import (§13.5) → <App/>
│   ├── app/              App shell (single looping <audio>), navigation, styles
│   ├── features/         main-menu, human-play, watch-ai, train-ai
│   ├── modules/
│   │   ├── game/         domain (level/physics/rewards/types), application
│   │   │                 snapshots, infrastructure/phaser LiveScene, presentation
│   │   ├── reinforcement-learning/  domain policies (observation, dqnConfig),
│   │   │                 application evaluation, infrastructure algorithms
│   │   │                 (q-learning, dqn+replay), persistence (checkpoints,
│   │   │                 sqlite-client, migrate), workers (protocol/manager/worker)
│   │   └── training/application/    trainGame coordinator
│   └── shared/           i18n (inline en/my dicts), IllustratedButton
└── tools/offline-dqn/    simulator.mjs, dqn.py, train.py, policy_store.py (§13.6)
```

Phaser and TensorFlow.js produce large-bundle warnings. Headless rendering
removes display overhead, but DQN optimization still costs CPU/memory.

### 13.2 Domain constants (`src/modules/game/domain/level.ts`) — parity truth

| Group | Values |
| --- | --- |
| Level | id `himavanta-01`, 1550×540, groundY 420, spawn 80, goal 1470, maxSteps 1200; ground `[0,280],[345,650],[715,1050],[1125,1550]` |
| Physics | `FIXED_DT=1/60`; run 180; gravity 900; jump −390 grounded-only; landing = falling ∧ crossing 420 from above ∧ on segment; fall `y>590` (540+50) |
| Timing | tick 1000/60ms; max frame delta 0.1s; ≤5 steps/frame; human snapshot 33ms; worker snapshot 80ms; paused poll 30ms; max-speed yield every 32 steps |
| Rewards | −0.01/step; 0.05·Δx; 0.02·new-ground (grounded before∧after, anti-farmed via `furthestX`); −0.5 takeoff; +4/gap (≥ start+8); +100 goal; −40 failure |
| Eval/train | every 100 episodes, patience 5; default budget 1,000,000/agent, max 50,000,000 |
| Observation | size 8; scales 300/100/220/450 (same formulas as §6) |
| Q bins | progress 16, gapDistance 6, gapWidth 3, height 4, verticalSpeed 4 (progress/gapDistance used only by the benchmark's legacy key) |
| Versions | observation `v2`, reward `v2` |
| Sprites | view 960×540 `#c4e3d2`; hero display 82 vs ref 444, edges x[0,444,887,1331,1774]×y[0,444,887], 8 agent colours; victory 543×362 @6fps; defeat per-frame footY; stone 9 uneven frames, originY 0.98, size 36 |

`types.ts` fixes action order IDLE0 LEFT1 RIGHT2 JUMP3 JUMP_LEFT4
JUMP_RIGHT5 (also Q/DQN output indices). `physics.ts` is pure centre-point
collision (no-op copy when done). `environment.ts` owns `crossedGaps`/
`furthestX` reset state. Human Play uses `maxSteps:null` (untimed).

### 13.3 RL algorithms (legacy)

- **DQN observation** (`observation.ts`): the §6 8 features, clamped; next
  gap = first with right edge ≥ x; none → distance 1, width 0.
- **Q key** (`observation-q.ts`): from the DQN observation — distance
  `near:floor(d/10)` if |d|≤120 else `far:floor(d/50)`; width `floor(v·3)`;
  height `floor((v+1)·4)`; vy `floor((v+1)·4)`; grounded raw. (Inline
  comments claiming height/vy "8 buckets" are wrong; `Q_BINS` says 4.)
- **Q-learning**: Bellman α0.1/γ0.95 (terminal target = r); training ties
  random, evaluation ties first-index and does not create rows; serialize
  `{table:[…entries], epsilon, alpha, gamma}`.
- **DQN (TF.js)**: sequential 8→64 ReLU→64 ReLU→6 linear; Adam lr0.001+MSE
  on the online net only; target sync every 250 `trainBatch` updates;
  replay 20000 ring buffer, batch 32 sampled **with replacement**; targets
  copy predictions and replace only the taken action; CPU backend forced at
  worker/Watch load sites; tensors disposed; load uses
  `replaceOnlineModel()` (dispose, recompile, copy to target).
- **Evaluation** (`evaluation.ts`): fresh 1200-capped env, inference-only
  (no learning/replay/ε change), per-step cancellation hook, returns
  `{episode,success,steps,reward,furthestX}` or null if cancelled.
  `isBetterEvaluation` = success ∧ (no best success ∨ fewer steps).

This matches the Python configuration in §12.2 except gradients are computed
by TensorFlow.js instead of hand-rolled NumPy backprop (same convention:
unselected actions have zero gradient).

### 13.4 Workers, training orchestration, and UI

**Protocol** (`workers/protocol.ts`) — commands: `start{id,runId,algorithm:
'q-learning'|'dqn',stepBudget,speed:1|2|4|'max',renderAgents?}`, `pause`,
`resume`, `stop`, `set-speed`, `set-rendering`, `save{checkpointId}`,
`load{checkpointId,algorithm}`. Events: `evaluation{id,result,best,
staleEvaluations}`, `snapshot{agent}`, `stats{AgentStats}`, `history`,
`saved`, `loaded`, `complete{id,runId,reason:'step-budget'|'no-improvement',
finalId,bestId?}`, `error{id,message}`.

**Worker** (`trainer.worker.ts`, 360 lines): one env + one learner per
worker (module globals; `start` ignored while busy, `load` throws while
busy). Q learns every step; DQN awaits `trainBatch()` every 4th total step.
Speeds 1/2/4 delay `tickMs/speed`/step; `max` delays 0 every 32 steps. Pause
polls 30ms; snapshots/stats at most every 80ms or on done — suppressed when
headless (`renderAgents=false`) while stats/history continue. Episode end:
bounded `recent[100]`, avg/success-rate-100, ε decay. Evaluation every 100
completed episodes and at budget (pause/cancel honoured during eval); a
better eval saves `best` **before** adoption; stale increments only with a
successful best; stop at budget or stale≥5 then write `final` and emit
`complete`. Mid-episode budget hits stash
`continuation{env,state,episodeReward,startSteps}` so Extend resumes the
same partial episode. `writePolicy` awaits any in-flight DQN batch first.
Manual `save` pauses and writes with no `details.kind`. Load restores
ε/episode (Q: table/ε/α/γ) into a fresh worker (empty replay, zero updates);
target resets to loaded weights.

**Manager/coordinator:** `trainingManager.ts` owns `Map<agentId,Worker>`
(module workers via `new URL('./trainer.worker.ts', import.meta.url)`),
mints `AI-1…AI-n`, `stop()` terminates all, `prepare(ids)` pre-creates idle
workers. `trainGame.ts` (386 lines) clamps budget [1,50M], mints
`run-<uuid4>`, reuses prepared workers only when loaded weights match
algorithm+agent count, publishes the manifest only after **all** agents
complete/ack (30s save timeout; previous manifest preserved on failure),
and `extend(n)` restarts only unsolved agents under the same runId
(continuation). `load()` loads latest-manifest finals into fresh workers
(new run/budget on next Start; replay/optimizer fresh).

**Screens:** `App.tsx` (mode state, one looping background `<audio>` started
from the navigation gesture, paused+ rewound elsewhere; Train AI silent).
HumanPlay: `maxSteps:null` env, RAF accumulator ≤5 steps/frame, 33ms
snapshots, keys A/D/←/→, W/↑/Space jump (combos → diagonals), P/Esc pause,
R restart, blur clears keys, full dispose. WatchAI: `preferredWatchPolicy`
(fastest manifest Best → any Best → any solved → manifest final → first
compatible), 1/2/4 steps per 16.7ms tick, list refresh every 5s while
mounted, incompatible disabled, version-guarded async loads, outcome stays
until Restart. TrainAI defaults: `q-learning`, 1 agent, budget 1,000,000,
speed **`max`**, rendered; overview/follow-AI-n camera; Start/Pause/Resume/
Stop/Save/Load/Extend (unsolved only)/speed/render/agents/budget controls;
per-agent stats table; Recharts lines (reward, averageReward100,
successRate100; thinned to every 10th episode, no animation).
`GameCanvas`/`LiveScene` (Phaser.AUTO, RESIZE, 960×540 logical) draw
snapshots only: platforms, one labelled hero per agent (8 colours), pose
from action windows, terminal victory/defeat texture swap, pickup sound
only when `victoryAudio` (Human/Watch on, Train off). i18n: i18next inline
`en`/`my` dictionaries, `localStorage['zawgyi-language']`, `fallbackLng:'en'`,
`document.documentElement.lang` set; some diagnostics/chart headings remain
English-only; no bundled Myanmar font (system fallbacks). `main.tsx` awaits
`initializePolicyStorage()` (errors logged, render proceeds in `finally`).

### 13.5 Persistence: SQLite, API, and IndexedDB migration

**Client** (`checkpoints.ts`, `sqlite-client.ts`, `migrate-policies.ts`):
metadata `{schemaVersion:1,id,algorithm,savedAt,levelId:'himavanta-01',
observationVersion:'v2',rewardVersion:'v2',episode,epsilon,
details?{kind?,evaluation?,stopReason?,totalSteps?,seed?}}`; record key
`` `zawgyi/checkpoint/${id}` ``, id = `<runId>/<agentId>/best|final|manual`
(offline: `offline-<uuid>/AI-1/{best|final}` — §13.6). Q record =
`{metadata,policy}`; DQN record = `{metadata,model}` (TF artifacts, weights
base64 `{$arrayBuffer}` via the client, 8KiB-chunked); loader falls back to
legacy split key `zawgyi/checkpoint/<id>/model`. `validate()` requires
schema/level/versions (+algorithm). `listPolicies()` sorts `savedAt` desc,
marks incompatibles (kept, disabled in Watch UI). Manifest
`zawgyi/latest-manifest` = `{schemaVersion:1,runId,algorithm,levelId,
agentIds[],checkpoints?{agentId:{finalId,bestId?}},observationVersion,
rewardVersion,saveType:'policy-checkpoint',savedAt}`; published only after
all agents save. Client fetch uses `credentials:'same-origin'`;
`set(…,importOnly)` appends `&import=1`. On startup (serialised by
`navigator.locks` when available): seed session cookie, then once per
browser scope (marker key `zawgyi/legacy-imported === true`) copy
IndexedDB `zawgyi/checkpoint/…` entries + manifest into SQLite with
import-only semantics (existing rows never overwritten; clearing the cookie
orphans — never deletes — that scope's rows).

**Server** (`server/policy-storage.ts`, 167 lines; Vite plugin `serve` on
dev + preview, skipped in test mode): Node `node:sqlite` `DatabaseSync` at
`<root>/.data/policies.sqlite`, WAL, `busy_timeout=5000`;
`policy_records(browser_id TEXT, key TEXT, value TEXT CHECK(json_valid(value)),
PRIMARY KEY(browser_id,key))`. Cookie `zawgyi_browser` (HttpOnly,
SameSite=Strict, Path=/api/policies, 365d, `Secure` iff TLS). Body cap
32 MiB; key regex permits `latest-manifest`, `legacy-imported`,
`checkpoint/<id>…` (incl. legacy bare `<id>` and `<id>/model`). Responses
always `Cache-Control: no-store`, `X-Content-Type-Options: nosniff`, JSON;
DB closed on server close; `.data/` created on mount.

| Request | Behaviour |
| --- | --- |
| `POST /api/policies/session` (JSON) | Reuse valid cookie or mint `randomUUID()`; `{}`. **No loopback check here** |
| Other `/api/policies*` without cookie | `401 {"error":"Browser session is unavailable. Refresh the page."}` |
| `GET /api/policies` | Metadata only: own scope always; `offline-local` additionally iff loopback (Host ∈ localhost/127.0.0.1/[::1] ∧ remote socket loopback ∧ no `Forwarded`/`X-Forwarded-*` headers). Browser row wins id collisions |
| `GET /api/policies?key=K` | Own scope, else offline iff loopback ∧ `checkpoint/` key; stored JSON verbatim or literal `null`; invalid key → 400 |
| `PUT /api/policies?key=K` | ≤32MiB valid JSON; `&import` → `INSERT OR IGNORE`, else upsert; always cookie scope (HTTP can never write offline scope) |
| Anything else | 400 `Invalid checkpoint request`; unhandled → 500, no stack leaked |

Record keys in use: `zawgyi/checkpoint/<runId>/<agentId>/best|final|manual`,
legacy `zawgyi/checkpoint/<id>` + `<id>/model`, `zawgyi/latest-manifest`,
`zawgyi/legacy-imported`.

### 13.6 Offline DQN trainer (`legacy-web/tools/offline-dqn/`)

NumPy-only (`numpy>=1.26,<3`) + Node bridge. `simulator.mjs` (70 lines) uses
`module.registerHooks` to append `.ts` to extensionless imports under `src/`
(requires npm deps + native TS; tested Node 26.4), imports the real TS
env/observation/`DQN_CONFIG`, and captures TF topology/`weightSpecs` from a
throwaway network. It holds two envs (slot 0 train, slot 1 eval); first
stdout line is the spec `{levelId,observationVersion,rewardVersion,
observationSize,actions,evaluation,dqn,model}`; then JSON-lines
`[index,action|null]` → `[observe,reward,done,success]` (null = reset).
`dqn.py` (102 lines) mirrors browser hyperparams **read from the spec**
(Xavier float32, replay with replacement, taken-action-only MSE gradient,
hand-rolled Adam, target sync 250, ε decay 0.995). `train.py` (123 lines):
`--steps` (default 1,000,000), `--seed` (default 11, ≥0), `--database`
(default `.data/policies.sqlite`); `run_id=offline-<uuid4>`; greedy eval on
slot 1 every 100 episodes + at budget; saves `best`/`final` (patience 5);
JSON-lines progress. `policy_store.py` (81 lines) validates
count/shapes/dtype/finiteness, packs float32-LE input-major weights to
base64 `{$arrayBuffer}`, upserts under `browser_id='offline-local'` — hence
visible in Watch AI only over loopback (open the game on `localhost`).

### 13.7 Legacy data present locally (protected)

`.data/policies.sqlite` (576K) + `-wal` (2.0M) + `-shm` (32K): **21 rows, 5
browser scopes** (19 browser + 2 `offline-local`), 14 checkpoint ids (best 6,
final 7, 2 without `details.kind`, 2 legacy bare `<id>` model keys, 2 offline
best + 1 offline final, 4 `legacy-imported` markers, 2 manifests).
⚠️ The WAL is larger than the main file — back up db+wal+shm or checkpoint
first; copying only the `.sqlite` loses uncheckpointed records.
`.data/offline-dqn/` holds 3 legacy-format (`zawgyi-offline-dqn-v1`) runs ×
best+final with identical evaluations (best 476 steps @ episode 1000; final
fail 1200 @ episode 1500) — apparently one deterministic run copied three
times; no current code reads that format. Browser IDs in the DB are session
credentials: record counts only, never dump keys/IDs. AI agents in Train AI
are independent (private env/learner/replay, no collisions, no shared
learning); multiple agents do not guarantee faster learning.

Legacy flows: Human (keys → RAF accumulator → env → 33ms snapshots →
Phaser); Watch (preferred policy read-only → 1/2/4 steps/tick → snapshots);
Train (workers → stats/history/snapshots → best/final via API → manifest
after all ack); Offline (Python ⇄ simulator.mjs ⇄ policy_store →
`offline-local`); Migration (IndexedDB → SQLite import-only, once per scope).

## 14. Build tooling, exports, and deployment

### 14.1 Makefiles

Game `Makefile` (93 lines): `GODOT` resolves from PATH →
`/Applications/Godot.app/Contents/MacOS/Godot` → `godot`; `PYTHON ?= python3`;
venv `ai-training/.venv`. `check-godot` requires `4.8.*`. Defaults
`ALGORITHM=q-learning STEPS=3000 AGENTS=1 SEED=11 PLATFORM=web WEB_PORT=8000`;
preset map web/android/ios/macos/windows/linux.

| Target | Behaviour |
| --- | --- |
| `setup` | `check-godot` + venv (stamp `.ready`, pip install requirements) + `--headless --import` |
| `run` | Import if cache missing, then `--path godot-game --fullscreen $(RUN_ARGS)` (sets `GODOT` to the macOS app path when not on PATH) |
| `train` | `train.py` with the variables above, `--charts` always |
| `build` | `mkdir -p builds/$(PRESET)`; Android via `tools/export-android.sh`, others `--export-release` |
| `pack` | `--export-pack …/resources.zip` (resources only — pack validation ≠ platform build) |
| `apk` | Android export + assert `builds/Android/Zawgyi.apk` |
| `a` | `tools/run-android.sh` (device/emulator install+launch) |
| `w` | Web export + serve `builds/Web` on `http://localhost:8000` (single-thread preset: HTTP required, no COOP/COEP) |
| `check-platform`, `prepare-export` | Validate preset; create output dir |

Root `/Makefile` delegates `help setup run train build pack apk a w` only;
`check-godot`/`check-platform` work solely from the game directory.

Typical commands (from `zawgyi-rl-platformer/`):

```sh
make setup && make run
make train
make train ALGORITHM=dqn STEPS=100000 AGENTS=2 SEED=11
# in ai-training/:
python evaluate.py --policy experiments/RUN_ID/AI-1/checkpoints/final.json
python export_policy.py --checkpoint experiments/RUN_ID/AI-1/checkpoints/final.json \
  --output ../godot-game/policies/example.json   # output must be a NEW filename
python report.py experiments/RUN_ID/AI-1
make w        # web export + local server
make apk      # Android APK (templates + SDK/JDK)
make a        # install + launch on device/emulator
make build PLATFORM=macos
```

Training defaults to `ai-training/experiments/` even when invoked elsewhere;
explicit relative CLI paths (`--output`, `--checkpoints`) resolve from the
caller's working directory. On Windows use `.\.venv\Scripts\Activate.ps1`.
Legacy checkpoint conversion: install `legacy-web/` npm deps, then from
`ai-training/`: `python export_policy.py --database ../legacy-web/.data/policies.sqlite --id RUN_ID/AI-1/best --output ../godot-game/policies/legacy.json`.
Fresh checkouts start Watch AI with Random plus the two bundled policies (§8).

### 14.2 `tools/` scripts

| File | Behaviour / risks |
| --- | --- |
| `export-android.sh` (22) | Exits 1 without `~/.android/zawgyi-release.password`. Injects the password into the **tracked** `export_presets.cfg` via `perl -i` (mktemp backup, EXIT/INT/TERM trap restore), then exports. ⚠️ SIGKILL/power loss mid-export can strand the secret in the working tree. The preset carries a local absolute keystore path/user (password field empty in file) — never commit secrets |
| `run-android.sh` (45) | SDK `${ANDROID_HOME:-$HOME/Library/Android/sdk}`; first physical `adb` device else boots AVD `${AVD:-Medium_Phone_API_36.1}` (`-no-snapshot-save`), polling `sys.boot_completed` 2s×~120 (~240s; message text says 120s). Rebuilds iff APK missing or any of `project.godot, export_presets.cfg, scenes, scripts, assets, policies` newer than APK. Install `-r`; on signature failure **uninstalls `org.himavanta.zawgyi` (destroying on-device data)** and retries; launches via `am start`, `monkey` fallback |
| `process_fall_death_assets.py` (141) | Current: source sheet → `fall_death.png`; 6 alpha bands, crop, zero stray RGB (α<8), uniform rescale to height 444 (LANCZOS), equal cells; fails loudly if count≠6; original untouched |
| `process_terrain_assets.py` (65) | ⚠️ Output subdirs (`surfaces/ cliffs/ foundations/ roots/ vegetation/ structures/ atmosphere/`) were pruned from the game tree — re-running resurrects them. Inputs (4 sheets) repointed correctly; compile-checked only |
| `build_cliff_foundations.py` (311) | ⚠️ Broken as written: all hard-coded paths moved to `raw_assets/terrain/unused/…`; `FileNotFoundError` if run. Repoint before use |
| `terrain-seam-{before,after}.png` | Tracked review images; unreferenced |

### 14.3 Export presets and local builds

`export_presets.cfg` (123 lines): all presets `script_export_mode=2`,
`include_filter="policies/*.json,assets/fonts/OFL.txt"`,
`exclude_filter="tests/*,tools/*"`, output `../builds/<preset>/` relative to
`godot-game/`.

| Preset | Output | Notes |
| --- | --- | --- |
| Web | `../builds/Web/index.html` | Single-thread, `canvas_resize_policy=2`, custom shell + icon |
| Android | `../builds/Android/Zawgyi.apk` | Gradle; `org.himavanta.zawgyi`, arm64-v8a only, splash disabled |
| iOS | `../builds/iOS/Zawgyi.ipa` | Bundle `org.himavanta.zawgyi` |
| macOS | `../builds/macOS/Zawgyi.zip` | Same bundle id |
| Windows Desktop | `../builds/Windows Desktop/Zawgyi.exe` | x86_64 |
| Linux | `../builds/Linux/Zawgyi.x86_64` | x86_64 |

Local `builds/` (~247 MB, gitignored): `Web/` (~64 MB html/js/wasm/pck/
icons/audio worklets), `Android/` (~100 MB APK + `.idsig`), and
`parallax-review/` (~83 MB screenshots + stray `capture.gd` — review
artifact, not a preset output). No iOS/macOS/Windows/Linux folders locally.
Runnable platform executables, signing, native pickers, browser upload,
audio, and device layout are manual checks (§20); resource packs were
validated historically. Matching 4.8 templates must be installed separately
(preset presence ≠ templates installed; Android needs SDK+JDK, iOS needs
macOS+Xcode).

### 14.4 GitHub Pages (`.github/workflows/pages.yml`)

Triggers: push to `main` affecting `godot-game/**`, the workflow file, or
`site/**`, plus manual dispatch (Makefile/tools/legacy changes do not
redeploy). Permissions `contents:read pages:write id-token:write`;
concurrency `pages`, no cancel. Build (ubuntu-latest): cache `godot-cache/`
under static key `godot-4.8-stable-v1` (corrupt cache persists until key
bump); download Godot 4.8-stable + templates; install web template zips;
`--headless --import`; export Web to `_site/zawgyi/index.html` (asserts
html+wasm); assert both tracked policies exist; overlay `site/.`, add
`.nojekyll`, upload artifact. Deploy via `configure-pages@v5`/
`deploy-pages@v4` (`github-pages` environment). `site/index.html` is a
static landing page linking to `./zawgyi/`.

## 15. Assets inventory

**Selected runtime assets under `godot-game/assets/`**

| Directory | Count | Contents |
| --- | ---: | --- |
| `audio/` | 19 | Music loop + 18 effects (§11.9) |
| `backgrounds/` | 9 | Menu background + leaf SVG + 7 parallax sheets (2172×724) |
| `branding/` | 1 | `alchemist-emblem.png` (icon/favicon) |
| `effects/arcane-bolt/` | 3 | Burst, projectile and impact strips |
| `characters/zawgyi/` | 5 | `sprites/zawgyi-cast.png`, `spritesheet.png`, `zawgyi_victory.png`, `defeat_nimation.png`, `fall_death.png` |
| `creatures/` | 4 | `flock-frame-0..3.png` only (§11.8) |
| `fonts/` | 6 | Cinzel, Cormorant, Myanmar TTFs + 3 OFL license texts |
| `objects/` | 1 | `philosopher-stone.png` (9-frame sheet) |
| `terrain/` | 10 | 4 platform sprites + fern-fronds + grass-flowers/moss-garden/vines×3 (decor assets; ferns active via `foreground.gd`, others inert per §11.4) |
| `ui/` | 28 | `icons/icon-arcane-bolt.png`, 6 button PNGs (primary/secondary × normal/hover/pressed) + 21 icon SVGs |

Plus `web/icon.png` outside `assets/`. Legacy assets mirror a subset under
`legacy-web/public/assets/` (18 files): background loop, 3 effect MP3s,
flattened forest + menu background, emblem, 3 character sheets, stone,
`terrain/grass-platform.png`, 6 button PNGs.

**Source art (`raw_assets/`, 50 tracked files):** `audio/` 1 (superseded
`.m4a`), `backgrounds/` 1 (retired flattened backdrop), `creatures/` 9
(flock sheets ×2 duplicates, songbird frames/sheets — §11.8), `foliage/` 4
webp sources, `terrain/` 34 (4 source sheets, `platforms/` ×4,
`unused/` ×26 preserving original subfolders), root
`zawgyi-fall-death-spritesheet.png`. Raw assets are regeneration sources,
never runtime assets.

## 16. Tests and verification status

Commands (from `zawgyi-rl-platformer/`, Godot 4.8 on PATH or `GODOT` set):

```sh
godot --headless --path godot-game --import
godot --headless --path godot-game --script tests/game.gd --quit-after 60
godot --headless --path godot-game --script tests/terrain_check.gd --quit-after 60
cd ai-training
python -m unittest discover -s tests
python -m tests.parity          # needs Node with TypeScript support
```

| Suite | Coverage |
| --- | --- |
| `godot-game/tests/game.gd` (214) | Story reachability, shrine activation, respawn and restart. Temp `user://ui-test-*.cfg`: Tab focus; Burmese title <730px @29pt + glyph coverage; `check_background` (flock/waterfall nodes; far-layer canvas scale invariant at 1.5× zoom, near layer grows <1.5×, restores); move step x==83; pause→leave→settings (dialog heights 0.80/0.85, sliders, volume persistence); human untimed (1201 steps not terminal); synthetic touch pads (x==83, vy<0); focus-out clears/pauses; Watch dock ≤941px, collapse hides dock; paste `{}` → Error; speed cycle 1→2→4→1 with steps/tick = speed; inspector tabs non-overlapping + panel enclosed; **exact playback** of bundled policies at 1×/2×/4× (Q 500 steps, DQN 466, exact reward/success, result dialog); import `dqn.json` into temp user folder (1 file, algorithm dqn); prints `Game checks passed` |
| `godot-game/tests/terrain_check.gd` (37) | Temporary alignment check (self-described, not a shipped test): 1 sprite/segment, uniform scale, endpoints + 420px line within 0.01; per-platform scale/depth printout |
| `ai-training/tests/test_training.py` (5) | Q update/ties/ε-decay; `Selection` (equal-steps = stale, resets on faster); bridge slots (invalid action errors without advancing slot 0; clean exit 0); DQN replay/target (no sync before 250, copy ≠ shared memory); deployment round-trip both algorithms (RNG/params/ε untouched by verify-eval) + corruption rejection (DQN weight pop, Q bad key) |
| `ai-training/tests/parity.py` + `reference.mjs` | 1883-action fixed trace (idle×1201 timeout leg, right×110, left×35, jump-left×3, jump×55, jump-right×5, 470 mixed steps) Godot-vs-TS: obs/floats <1e-10, exact elsewhere, identical actions; asserts all-state reasons = `{"",Timeout,Fall,Goal}`. `reference.mjs` resolves `legacy-web/src/modules/`, registers `.ts` hooks, optionally replays legacy Q/TF greedy choices (throws on mismatch) |
| Legacy Vitest (13 files) | `server/policy-storage` (session isolation, import semantics); physics parity + untimed-idle fall; reward anti-farming/takeoff-only; evaluation ranking + untouched learner + cancellation; observation shape; DQN train/target syncs; replay bounds; Q terminal update/round-trip/ε floor; Q-key near/far; seeded benchmark (120s, seeds 11/29/47, old-vs-new key, 5000 eps/seed, improved ≥ baseline); checkpoints sorting/preference/round-trip; worker mid-episode continuation; trainGame manifest-after-all-ack + extend-unsolved |

**Last run (Godot 4.8.stable `6b1d9928d`, Python 3.13.9, Node v26.4.0):**

| Check | Result |
| --- | --- |
| Godot `--import` | ✅ clean |
| `terrain_check.gd` | ✅ `TERRAIN CHECK PASSED` (values §11.4); 1 leaked CanvasItem RID warning at exit |
| Python unittests | ✅ 5 OK |
| Python parity | ✅ 1883 snapshots; done set Goal (1472.0, 464), Fall (389.0, 103), Timeout (80.0, 1200) |
| `tests/game.gd` | ❌ **Fails**: Nil `visible` access at `game.gd:126` (`assert(game.result.visible)` after 301 Watch steps); `Game checks passed` not printed; 4 RID/ObjectDB leak warnings. Needs a code fix (§18 #1) |
| Legacy Vitest | Not run in the last verification pass (TF.js + 120s benchmark; expect minutes) |

Numeric tolerances: simulator parity 1e-10; NumPy-vs-GDScript inference
1e-4 absolute + 1e-5 relative with identical selected actions. Never run
long experiments for routine checks; run a short seeded CLI smoke test for
Python changes and check deployed inference. Distinguish pack validation
from platform builds; never claim an unverified result.

## 17. Key decisions

| Decision | Rationale / consequences |
| --- | --- |
| Phaser renders snapshots; a pure simulator owns physics/rewards | One canonical simulation in both stacks; presentation can never diverge. Legacy TS is the parity reference (§13). |
| Cookie-scoped browser policies + shared `offline-local`, loopback-gated | Multi-session local research without accounts; offline readable by any local browser, writable by none over HTTP; DB protected (§13.5, §19). |
| Best = first successful greedy eval, replaced only by faster; stop after 5 non-improvements post-success; Final at automatic end, Manual on request | Prevents slower/lucky policies replacing good ones; bounds wasted budget. Shared by TS workers (§13.4) and Python (§12.3). |
| Observation v2 / reward v2 (8 features, gap-relative Q key, anti-farming walking bonus) | Shared states across positions; rewards cannot be farmed. Non-Markov caveat recorded in §6. |
| Godot 4.8 Compatibility + typed GDScript owns Human Play/Watch AI; Python owns all new training | Shippable native/web builds; training kept out of the game; no Python/Node/DB/network in the game runtime. |
| Explicit-step simulator (manual 1/60 steps, independent resets) | Deterministic regardless of engine physics scheduling; exact parity with TS (1883 snapshots, §16). Human untimed; AI stops at goal/fall/1200. |
| JSON schema-1 contract with strict `policy.gd` validation (16 MiB cap, ordered features, 6 action IDs, Q-key format, input-major 8–64–64–6 ReLU/ReLU/linear) | Imported JSON is untrusted; mismatches rejected safely. No replay/optimizer exported — warm starts reset training state by design. |
| Python reuses the headless Godot process (slots 0/1); never reimplements physics/rewards/encoding | Single source of truth for new training; Node needed only for legacy parity/conversion. |
| Greedy evaluation fresh, first-index ties, learner untouched; every 100 completed episodes + at budget | Comparable measurements separate from exploration; evaluation never consumes budget or mutates slot 0. |
| Complete platform sprites (one per segment, measured anchors) instead of modular tile/foundation assembly | Seamless authored terrain; retired modules kept on disk marked do-not-re-enable; their assets live in `raw_assets/terrain/unused/` (§11.4). |
| Layer-bound effects parented into their parallax sheet (flock → MountainsFar, waterfalls → ForestNear) | Correct depth under scrolling; level-space placement reads wrong. Full CanvasLayer paths, no fallback (§11.3). |
| CanvasLayer sheets + code-driven parallax with per-layer zoom influence (single sheets, no sideways copies) | Independent canvases use logical viewport units; sky/peaks stay registered under the responsive zoom (§11.3). Only FoliageFrame/ferns keep engine Parallax2D. |
| `ResponsiveCamera` owns zoom/look-ahead/dead-zones from the effective viewport | Hero stays readable across desktop/tablet/small aspects; replaces fixed `vp.y/HEIGHT` zoom. Presentation-only (§11.2). |
| `loading.tscn` is the main scene; threaded load into `main.tscn`; web defers to the shell's download tracking + `zawgyi-ready` | Real progress UI on native; single-threaded web export cannot thread-load the same way, so the shell owns progress (§4.2). |
| Chapter intro is presentation-only (no sim steps), skippable with input-swallow, hero walk-in driven by `entrance`; plays on Human entry/restart + Watch restart | Story beat with zero simulation side effects; skip press must not leak into movement/jump (§11.6). |
| Dedicated fall-death cinematic, skipped at speed≠1/reduced | Ravine deaths read clearly; termination timing and dialog content otherwise unchanged (§11.7). |
| Songbird reserved as a future story character; frames only in `raw_assets/`, never spawned ambiently | Owner direction after a brief ambient trial was removed. Do not re-add as decoration (§11.8). |
| HUD Restart buttons removed; restart via R key, pause menu, result dialog; Watch restart preserves the selected policy | Less clutter/mis-taps; policy selection is never silently reset by a restart (§9.2–9.3). |
| Emblem numerals centred by shaped glyph-contour bounds (`Fantasy.numeral_offset`) | Optical centring for HUD `01` and intro `I`/`၁` at dynamic sizes (§10). |
| Exports under sibling `builds/`; resources read-only, saves under `user://`; Makefile pins Godot 4.8 | Pack validation stays distinct from platform builds (§14). |
| Independent multi-agent training (private env/learner/replay per agent, shared scene only when rendered) | Parallel independent learners — not cooperative MARL; agents never share state or collide (§12.3, §13.4). |

## 18. Known issues

| # | Sev | Issue |
| --- | --- | --- |
| 1 | 🔴 | `tests/game.gd` fails at `game.gd:126` (Nil `result.visible` after 301 Watch steps); success marker not printed (§16). Needs a code fix — check when/where `result` is created on the random-baseline path. |
| 2 | 🔴 | Victory audio almost certainly silent: `VictorySparkle`/`VictoryFanfare` players have no streams and the MP3s are never loaded, yet victory, fall-death, and intro chime all play them (§11.9). Fix: assign streams in scene or code. |
| 3 | 🟠 | `tools/build_cliff_foundations.py` is broken (all paths moved to `raw_assets/terrain/unused/`); `tools/process_terrain_assets.py` would resurrect the pruned terrain subdirectories if re-run (§14.2). |
| 4 | 🟠 | `godot-game/VISUAL_OVERHAUL.md` is partly stale (pre-CanvasLayer parallax, ~2s intro, grass-tile platforms, old waterfall coordinates, "ambient loops are a gap", active platform decor). This document supersedes it; treat it as historical notes. |
| 5 | 🟡 | `learner()` builds DQN for any non-`q-learning` name via direct API; `hiddenUnits` generality is illusory (two layers hardcoded); patience literal `5` duplicated outside config (§12.2–12.3). |
| 6 | 🟡 | Manual evaluations update the `evaluation` written into summary/final checkpoints while Selection/CSVs ignore them; export recorded-evaluation comparison checks only steps/success/reward; legacy conversion stamps the current contract without comparing legacy mapping/simulation/schema (§12.3–12.6). |
| 7 | 🟡 | `platform_decor.gd` ships disabled — grass/moss/vine decor assets are inert (§11.4). Retired `terrain_segment.gd` references moved assets; stale comments in `terrain_renderer.gd` (platform path, fixed camera Y). |
| 8 | 🟡 | Legacy-web: `zustand` declared but unused; `vitest` under runtime `dependencies`; no Node `engines`/`.nvmrc` pin (floors in prose: 22.12+ app, 26.4 offline/parity); `observation-q.ts` "8 buckets" comments contradict `Q_BINS` (4); `Q_BINS.progress/gapDistance` only used by the benchmark key (§13.1–13.3). |
| 9 | 🟡 | Tooling risks: `export-android.sh` transiently injects a clear-text password into the tracked preset (SIGKILL/power-loss window, §14.2); `run-android.sh` uninstalls the app on signature mismatch (destroys on-device data) and its boot-timeout message (120s) disagrees with its loop (~240s); Pages cache key is static; root Makefile does not delegate `check-godot`/`check-platform` (§14). |
| 10 | 🟡 | Stray artifacts: `.DS_Store` files inside `godot-game/assets/`; empty `godot-game/none/` and root `/scripts/` directories; `builds/parallax-review/capture.gd`; tracked `tools/terrain-seam-*.png` review images; one stale songbird-path comment in `forest_ambience.gd` (§11.8). |
| 11 | 🟡 | Legacy offline JSONs in `.data/offline-dqn/` are read by no current code (3 identical runs); SQLite WAL > main DB file — backup trap (§13.7). |

## 19. Protected data and safety constraints

Never delete, reset, or destructively migrate research data without explicit
owner permission. Review Git status/diffs before edits; preserve unrelated
user changes; no destructive Git commands; commit/push only when asked
(Conventional Commits: `type(scope): description`).

| Data | Location | Notes |
| --- | --- | --- |
| Legacy policy DB | `legacy-web/.data/policies.sqlite` **+ `-wal`/`-shm`** | 21 rows / 5 scopes (§13.7). Browser IDs are session credentials — counts only in docs, never dump them. Clearing the cookie orphans (not deletes) a scope |
| Legacy offline JSONs | `legacy-web/.data/offline-dqn/` | Unread legacy format; preserve pending owner decision |
| Tracked policies | `godot-game/policies/{q,dqn}.json` | Only tracked policy JSONs; export requires a new filename |
| Source art | `raw_assets/**` | Regeneration sources for runtime assets |
| Training outputs | `ai-training/experiments/**` + checkpoints | Gitignored; preserve failures, seeds, versions, budgets, configurations when reporting experiments |
| Signing material | `~/.android/zawgyi-release.password`, keystore (outside repo) | Transiently injected by `export-android.sh`; never commit secrets or injected preset state |
| Credentials/general | Repo-wide | No secrets, generated builds, dependency dirs, local data, or experiment artifacts in Git (`.gitignore` covers DBs, keystores, `node_modules/`, `dist/`, `.godot/`, `_site/`, `godot-cache/`) |

## 20. Unverified areas, manual checklist, and future directions

**Not yet verified** (needs owner eyes/ears/device — do not claim as verified):

1. Chapter-intro feel: walk-in braking/footsteps, skip + input swallow, reduced-motion static path, intro on Human entry/restart + Watch restart (not policy select).
2. Loading: native threaded progress, web shell progress + `zawgyi-ready`, failure path, tiny-window fit.
3. Camera/parallax at extreme aspects (portrait-ish, 4:3, ultrawide, small windows); canopy registration; FoliageFrame edges; mid-episode resize.
4. Flock at 0.16/0.12 scale against the far ridge; waterfall alignment while scrolling; proximity-audio fades.
5. All audio, especially the victory streams (§18 #2) and intro music dip/restore.
6. HUD emblem centring incl. Burmese digits; journey threshold pulses; dock/inspector overlap at compact sizes; touch discs; rotate hints (native phone + mobile browser).
7. Platform builds: `make w` page (file picker/paste import, audio autoplay), `make apk` on device/emulator (incl. install-over-existing signatures), desktop/iOS/macOS/Windows/Linux exports and signing.
8. Long training runs and algorithm comparisons (short smoke runs only check integration; compare at equal budgets/seeds, report failures, never claim superiority from one run).
9. Chapter I manual pass in English and Burmese. Start a normal run for hints,
   switch devices, skip a line and a scene, retry before and after a shrine,
   and pause during a banner. Check compact safe areas, text wrapping,
   controller focus, slider previews, vibration and reduced motion. Use debug
   jumps for the seals, relic flight, Continue and both completion actions.
   Compare the counters against the run and check Low quality.
10. `tests/game.gd` fix + legacy `npm run test:run` when those areas change.

**Future directions** (not implemented): multiple levels, moving platforms,
additional hazard types, magic abilities,
collectibles, procedural levels, side-by-side agent comparison, algorithms
beyond Q-learning/DQN, competitions, richer training visualization, and
increasing difficulty.

## 21. Source-of-truth map

| Concern | Authoritative file(s) |
| --- | --- |
| Current simulation, rewards, observations, actions | `godot-game/scripts/environment.gd` |
| Policy contract, validation, greedy inference, catalog | `godot-game/scripts/policy.gd`, `catalog.gd` |
| Human Play, Watch AI, dialogs, settings, intro host | `godot-game/scripts/main.gd` |
| Chapter intro | `godot-game/scripts/chapter_intro.gd` |
| Loading boot, web shell | `godot-game/scripts/loading.gd`, `scenes/loading.tscn`, `web/shell.html` |
| Camera / parallax / terrain / ambience | `camera_controller.gd` / `parallax_controller.gd` + `scenes/forest.tscn` / `terrain/terrain_renderer.gd` / `forest_ambience.gd`, `fx_config.gd`, `fx_textures.gd`, `hero_fx.gd`, `stone_fx.gd`, `foreground.gd` |
| Menus / HUD | `menu*.gd`, `menu_*.gdshader`, `fantasy.gd` |
| Localization | `godot-game/scripts/locales.gd`; legacy `legacy-web/src/shared/i18n/` |
| New training, evaluation, export, reports | `ai-training/{train,learning,dqn,bridge,evaluate,export_policy,report}.py` |
| Godot↔Python bridge | `godot-game/tools/bridge.gd`, `ai-training/bridge.py` |
| Legacy simulator/RL/persistence | `legacy-web/src/modules/**` (domain = truth, §13.2), `legacy-web/server/policy-storage.ts`, `legacy-web/tools/offline-dqn/` |
| Builds and deployment | Game `Makefile`, `tools/*.sh`, `godot-game/export_presets.cfg`, `/.github/workflows/pages.yml`, `/site/` |
| Asset regeneration | `raw_assets/**` → `tools/process_*.py` |
