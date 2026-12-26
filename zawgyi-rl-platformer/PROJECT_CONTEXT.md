# Project Context

## Current game and research architecture

Zawgyi crosses three gaps in Himavanta Forest to reach the Philosopher's
Stone. The Godot application has two modes. Human Play supports held movement
and jump, pause, restart and return to menu. Watch AI plays one policy at a
time. All new learning runs separately in Python. Presentation has grown
since this section was written: a custom-drawn Ori-inspired HUD (level emblem
plus journey-progress track in `fantasy.gd`), a living-forest ambience/FX
system (`forest_ambience.gd` and related `*_fx.gd`/`fx_*.gd` helpers), a
distant animated bird flock parented to the far-mountain parallax layer, and
a reserved teal-gold songbird kept for a future story role — all detailed in
the dated 2026-12-26 update below. None of these touch the simulator,
observations, rewards or policy contract.

| Component | Preserved baseline | Current system |
| --- | --- | --- |
| Engine and interface | Phaser and React | Godot Compatibility, scenes and Controls |
| Level and simulation | TypeScript | godot-game/scripts/environment.gd |
| Play and playback | React controllers | main.gd, controls.gd and forest.gd |
| Training | Browser Train AI and offline DQN | ai-training/train.py, learning.py and dqn.py |
| Inference | TypeScript and TensorFlow.js | policy.gd, read-only greedy Q or DQN |
| Bridge | Node | bridge.py and godot-game/tools/bridge.gd |
| Reports | Recharts | CSV, JSON and Matplotlib report.py |
| Storage | SQLite and policy API | Local JSON, catalog.gd and Godot user storage |
| Language | i18next | TranslationServer, locales.gd and Noto Sans Myanmar |
| Checks | Vitest | godot-game/tests and ai-training/tests |
| In-game HUD | React overlays | fantasy.gd custom-drawn LevelEmblem/JourneyTrack (see 2026-12-26 update) |
| Presentation FX | Phaser effects | forest_ambience.gd, hero_fx.gd, stone_fx.gd, fx_config.gd/fx_textures.gd (decorative only) |
| Creatures/wildlife | — | assets/creatures/: distant flock frames on MountainsFar; teal-gold songbird reserved for story |
| Build tooling | Vite/npm scripts | Makefile + tools/*.sh (setup/run/train/build/apk/w) |

### Game directory and verification

Paths in this document start at `zawgyi-rl-platformer/`. The current game
lives in `godot-game/` with local deployment files in `godot-game/policies/`.
All six presets export to sibling `builds/` subdirectories. The headless
bridge locates `godot-game/` relative to `ai-training/bridge.py`. Training
defaults to `ai-training/experiments/<run>/<agent>/` with a `checkpoints/`
subdirectory. Explicit CLI paths resolve from the caller's working directory.

The independent historical application lives in `legacy-web/`. Its SQLite
store is `legacy-web/.data/policies.sqlite`. The Node parity adapter in
`ai-training/tests/reference.mjs` resolves `legacy-web/src/modules/` relative
to its own file. Legacy conversion uses this same adapter.

From the game directory with Godot 4.8 on PATH and Python dependencies installed,
run the following checks. The last command needs Node with TypeScript support.

```sh
godot --headless --path godot-game --import
godot --headless --path godot-game --script tests/game.gd --quit-after 60
cd ai-training
python -m unittest discover -s tests
python -m tests.parity
```

See [deployment instructions](README.md#export) for platform prerequisites.

### Current simulation and presentation

An explicitly stepped RefCounted environment keeps collision order independent
of engine physics scheduling. Each step applies one action at 1/60 s. The
character's feet must cross the floor from above on a solid segment. A
grounded goal takes priority. A fall ends below y=590. Only AI has the
1,200-step timeout. Reward includes signed movement, new walking distance,
jump cost, one safe landing bonus per gap and the terminal outcome. The v2
formulas in the historical guide remain the reference for this port.

The forest scene builds terrain from those same segments. Camera smoothing,
sprite poses and audio are presentation only. The same presentation rule
covers the HUD, ambience and FX systems: they consume simulator snapshots
and keep their own RNGs, bounded counts and effects-quality tiers
(`fx_config.gd`), and they never feed back into simulation, collision or
reward. Watch AI runs one, two or four
steps per physics tick. Details reports the current episode. Decision shows
the last pre-action observation and actual action values, with unavailable
values for random choices and unseen states. Unseen Q states choose idle.
History shows saved configuration, exploratory rate, recent rewards and
evaluations. The end summary compares playback with recorded Best when present.

### Current learning lifecycle

One process per independent agent runs a persistent Godot child. JSON lines
carry [environment, action], with slot 0 for learning, 1 for evaluation and
null for reset. Each response includes a snapshot, reward, termination reason,
eight features and discrete key. The fixed environment has no randomness.
Python seeds exploration, initialization and replay with base seed plus agent
index. The bridge also supports model validation and greedy inference checks.

Python keeps the original Q-learning Bellman update and NumPy DQN hyperparameters
in learning.py. Evaluation is fresh and greedy every 100 episodes by default
and at budget. The first success becomes Best. A faster success resets patience.
Five consecutive scheduled evaluations without improvement after success stop
training. Final records the automatic end. A requested Manual snapshot gets an
extra evaluation without affecting patience. Evaluation consumes no training
steps. Loading starts a new run with fresh exploration, optimizer and replay.

Each run and agent has config.json, summary.json, complete episode and greedy
CSV logs, policy checkpoints and optional charts. Partial episodes count
towards the step budget but are excluded from completed-episode rates. The
summary preserves the last state. Deployment includes at most ten recent
rewards and ten greedy results. Charts thin long series. Compare runs at equal
budgets and conditions and retain unsuccessful outcomes.

### Deployment contract

JSON schema 1 declares simulation explicit-1, himavanta-01, observations v2,
rewards v2 and action mapping v1. The contract lists x, gap distance, gap width,
height, vx, vy, grounded and goal distance in order. Action IDs 0–5 are idle,
left, right, jump, jump-left and jump-right. Q rows contain six values keyed by
the near/far gap bucket, width, height, vertical speed and grounded flag.
DQN stores alternating input-major matrices and bias vectors for 8→64→64→6
with ReLU, ReLU and linear activations. Argmax uses the first tie.

Deployment includes identity, kind, timestamp, available training counters
and evaluation information. No replay or optimizer is exported. The catalog
scans res://policies and user://policies. It disables malformed or incompatible
entries and defaults to a successful Best when available. Import accepts JSON
up to 16 MiB. Unsupported legacy structures or differing recorded evaluations
are rejected. Conversion reads SQLite in read-only mode and compares the
greedy trajectory with the legacy simulator and agent using Node. Normal play
and new Python training have no Node dependency.

### Migration evidence and limits

Godot 4.8 stable (6b1d9928d) headless tests compared 1,883 snapshots with TypeScript, including
goal, timeout, fall and post-terminal steps. Numeric tolerance is 1e-10 for
the simulator and 1e-4 absolute plus 1e-5 relative for NumPy versus GDScript
values, with identical selected actions required. Two converted historical
Best policies reproduced 500 steps for Q-learning and 466 for DQN. These are
legacy-trained examples on one fixed level. Short new runs with 3,000 steps
per agent (Q seeds 11 and 12, DQN seed 11, interval 2) ended in greedy
timeouts for Q and a fall for DQN. They check integration only.

Six presets produced resource packs. Platform executables, signing, native
file pickers, browser upload, audio and real device layout need manual checks.
The game offers a paste fallback. See [README](README.md) for commands.
Current build entry points are the `Makefile` targets (`make setup/run/train/
build/pack/apk/a/w`, with `PLATFORM=` selection) and `tools/export-android.sh`
/ `tools/run-android.sh`; six presets export to sibling `builds/` folders.

## Update: 2026-12-26 — HUD redesign, distant flock, reserved songbird, current file map

This section was appended on 2026-12-26 without removing any earlier content.
It records work completed after the architecture description above: the
Ori-inspired HUD, the animated distant mountain flock, and the reserved
story songbird. Where this addendum and older sections differ (for example
visual assets), the newer dated description and the code win; the older text
is kept as historical record.

### Current repository layout (paths relative to `zawgyi-rl-platformer/`)

- `Makefile` — targets `setup`, `run`, `train`, `build`, `pack`, `apk`, `a`,
  `w`, `check-platform`, `check-godot`. It resolves Godot from PATH, else
  `/Applications/Godot.app/Contents/MacOS/Godot`, and requires Godot 4.8.
  Training defaults: Q-learning, 3000 steps, seed 11, 1 agent, with charts.
- `tools/export-android.sh`, `tools/run-android.sh` — Android export/install
  helpers used by `make apk` and `make a`.
- `builds/` — export output (gitignored). Presets write to
  `../builds/<preset>/` relative to `godot-game/`.
- `raw_assets/` — source art sheets, including:
  `Four-Phase Teal Bird Flight Sequence.png` (2172x724, flock source),
  `Teal-Gold Songbird Flight Sequence.png`, and
  `Teal and Gold Bird Flap Animation.png`.
- `godot-game/` — the current Godot 4.8 game (Compatibility renderer).
  `scenes/main.tscn` is the root `Himavanta` scene; `scenes/forest.tscn` is
  the playable level with parallax layers. `tests/game.gd` is the headless
  game check. `VISUAL_OVERHAUL.md` contains living-forest presentation notes
  but predates the HUD redesign and flock described here.
- `godot-game/policies/q.json` and `godot-game/policies/dqn.json` are the only
  tracked policy JSON files; other `policies/*.json` files are gitignored.
  A fresh checkout starts Watch AI with Random plus these bundled policies.
- `ai-training/` — Python training: `train.py` (297 lines), `learning.py`,
  `dqn.py`, `bridge.py`, `evaluate.py`, `export_policy.py`, `report.py`, and
  `tests/` (`test_training.py`, `parity.py`, `reference.mjs`). Generated
  experiments under `ai-training/experiments/` and `.venv/` are gitignored.
- `legacy-web/` — preserved Phaser/React/TypeScript browser baseline. Its
  `.data/policies.sqlite` is protected research data and must not be deleted
  or migrated without explicit permission.

### Simulator and policy facts (confirmed against current code)

The sole current simulator is `godot-game/scripts/environment.gd` (144 lines).
Python training drives this simulator through a headless Godot process; it
must never reproduce the physics in Python.

- World: `WIDTH 1550`, `HEIGHT 540`, `FLOOR_Y 420`, `SPAWN 80`, `GOAL 1470`.
- Ground segments: `[[0,280],[345,650],[715,1050],[1125,1550]]` (three gaps).
- Fixed step `DT = 1/60`; horizontal `SPEED 180`; jump velocity `-390` only
  from grounded; gravity `900` applied in the explicit step.
- `LIMIT 1200` is the AI timeout only. Human Play is untimed.
- Actions, in ID order: Idle, Left, Right, Jump, Jump left, Jump right.
- Observation features, in order: `x`, `gapDistance`, `gapWidth`, `height`,
  `vx`, `vy`, `grounded`, `goalDistance` (observation v2).
- Q state keys use near/far gap-distance buckets plus width, height, vertical
  velocity and grounded buckets.
- Termination: grounded goal has priority; fall occurs below `y > 590`; AI
  timeout at step 1200. Terminal reward is `+100` for Goal and `-40`
  otherwise. Per-step reward includes `-0.01`, signed movement, walking
  progress, jump cost, and `+4` for each newly landed gap.
- Contract: schema 1, simulation `explicit-1`, level `himavanta-01`,
  observation v2, reward v2, mapping v1.
- DQN inference is input-major `8-64-64-6`, ReLU/ReLU/linear, with first-index
  argmax tie-breaking. Policy import is capped at 16 MiB and validates the
  complete contract before use.
- The catalog scans `res://policies` and `user://policies`
  (`catalog.gd`, `policy.gd`).

### Godot script map (current, by function)

- `environment.gd` — deterministic simulator only. No rendering, camera or UI.
- `main.gd` (about 1292 lines) — application shell: menu, Human Play, Watch
  AI, inspector, pause/settings, file/paste/upload policy import, HUD wiring,
  effects-quality wiring, intro handling and episode resets.
- `fantasy.gd` (about 716 lines) — shared theme, palette, fonts and the HUD
  components described below.
- `forest.gd` (about 313 lines) — level presentation: camera look-ahead,
  scene construction, ambience/FX instantiation and victory/defeat staging.
- `forest_ambience.gd` (about 400 lines) — decorative ambience and wildlife:
  fireflies, leaves/petals, mist, sun rays, cloud wisps, waterfall overlays,
  butterflies and the distant flock. It uses its own RNG and bounded counts,
  is disabled/reduced by effects tier, respects Reduced motion, and never
  modifies the simulator.
- `fx_config.gd` / `fx_textures.gd` — effects quality tiers and procedural
  textures. `hero_fx.gd`, `stone_fx.gd`, `platform_decor.gd` and
  `foreground.gd` are presentation-only effects/decor.
- `catalog.gd` / `policy.gd` — policy discovery, validation, storage and
  read-only greedy inference.
- `locales.gd` — English/Burmese translations routed through
  TranslationServer, including the HUD journey label.
- `controls.gd` / `touch_pad.gd` — keyboard and touch input.
- `menu.gd`, `menu_button.gd`, `menu_forest.gd`, `menu_magic.gd`,
  `menu_type.gd` — menu construction, buttons, forest/magic decoration and
  font selection.
- `dashboard.gd` / `plot.gd` — Watch AI statistics and plotting support.

### HUD redesign (presentation only)

The in-game HUD was polished with an Ori-inspired, premium presentation built
from custom-drawn components in `fantasy.gd`. It is presentation-only: it
does not modify physics, collision, progress calculation or rounding,
observations, actions, rewards, termination, determinism or RL performance.
It works in Human Play and Watch AI at 1x, 2x and 4x, and all decorative HUD
nodes ignore mouse input.

Components and factories:

- `LevelEmblem` / `level_emblem()` — upper-left level emblem beside the
  `LEVEL 01` kicker and `Himavanta Forest` level name. The emblem is 44 px;
  kicker text is 11 px and the level name is 22 px.
- `level_backdrop()` — a soft 300x84 gradient behind the level emblem. The
  previous hard rectangular panel was removed.
- `OrnamentalDivider` / `ornamental_divider()` — a 150 px ornamental divider
  with a subtle shimmer.
- `JourneyTrack` / `journey_track()` — upper-centre journey progress track:
  slim gold track, luminous diamond marker, milestone ticks, Philosopher's
  Stone destination at the right end and centred percentage text. Human Play
  width is `clampf(hud.x * 0.22, 168, 248)`; the Watch AI dock uses 104 px.
- `hud_text()` / `display_font()` — Cinzel serif for Latin display text and
  the Myanmar font for Burmese, following the existing `menu_type.gd` pattern.

Palette: `#F5E8C8`, `#D6B875`, `#FFF0B3`, `#8D8058`, `#142C27`, `#081B16`,
`#FFF5D6`.

Motion and behaviour:

- Fade/slide level-enter animation through `_begin_level_enter()` in
  `main.gd`.
- Divider shimmer, breathing diamond marker, milestone pulses and a 100%
  pulse.
- Progress tweening: 0.25 s in Human Play; 0.08 s in Watch AI at 1x; snapped
  (0.0 s) at 2x/4x to avoid tween spam.
- Progress resets to zero on episode restart/reset.
- Responsive/safe-area aware layout; Reduced motion disables decorative
  animation.

### Parallax and the distant mountain flock

Parallax layers in `scenes/forest.tscn` (x scroll scales; y is 1 for all):
Sky 0.05, MountainsFar 0.15, MountainsTemple 0.30, CanopyMist 0.50,
CanopyTeal 0.65, ForestNear 0.78 and FoliageFrame 1.15 (foreground, z_index
30). `Ambience` is a separate level-space node for most other wildlife/FX.

The important depth lesson from implementation: birds intended to belong to
the mountains must be parented into the mountain parallax layer, not left in
flat level space. The flock is therefore parented under
`MountainsFar/FlockLayer`; if that node is absent, `forest_ambience.gd`
falls back to parenting under `Ambience`.

Accepted final flock treatment (owner confirmed: "nice. it is okay now"):

- Source sheet:
  `raw_assets/Four-Phase Teal Bird Flight Sequence.png` (2172x724, four cells
  of 543 px). A copy is also kept at
  `godot-game/assets/creatures/flock-flight-sequence.png`.
- Extracted frames: `godot-game/assets/creatures/flock-frame-0.png` through
  `flock-frame-3.png`, each 485x152 with transparency. The white background
  was keyed by darkness and all frames were union-cropped so the four flap
  phases remain registered.
- Colour/alpha: mid-teal treatment at roughly 82-85% of the source colour,
  with a soft alpha ramp ending at 55 so birds are solid but not near-black.
  Do not revert to the earlier near-black darkened frames, and do not make
  the birds washed-out/transparent again.
- Size/opacity on `MountainsFar/FlockLayer`: scale 0.21 / 0.16 for the two
  flocks (about 102 px / 78 px wide), opacity 1.0 / 0.88, `z_index = 1`
  within the layer. Individual birds should read as tiny distant specks over
  the far ridge.
- Motion: two flocks drift slowly rightward, bob gently, wrap around, and
  flap at about 6 fps. The Low wildlife-off effects tier hides them; Reduced
  motion pauses flap animation.
- Iteration history, for context: first placed too large/transparent in level
  space; then shrunk and faded against the mountains; then moved into the
  MountainsFar parallax layer; then darkened too far (near-black) after a
  transparency complaint; finally regenerated in mid-teal and reduced to
  0.21/0.16, which was accepted.

### Reserved teal-gold songbird (future story character)

The teal-gold songbird is intentionally **not** ambient wildlife. The owner
identified it as a likely future story-line character, so it must be kept
reserved and not spawned as decoration.

- Source sheets: `raw_assets/Teal-Gold Songbird Flight Sequence.png` and
  `raw_assets/Teal and Gold Bird Flap Animation.png`.
- The flight-sequence source was premultiplied against black. It was
  correctly extracted by un-premultiplying alpha; an earlier naive black-key
  attempt produced yellow spill and was discarded.
- Extracted game assets: `godot-game/assets/creatures/songbird-frame-0.png`
  through `songbird-frame-3.png` (512x512 transparent frames), plus
  `teal-gold-songbird-flight.png` as the copied source sheet.
- It was briefly spawned as an ambient animated bird, then removed at the
  owner's direction. `forest_ambience.gd` now contains a comment marking the
  songbird as reserved/not spawned. Do not re-add it as ambient wildlife;
  use it only when a story/NPC role is designed.

### Exports and current commands

Export presets in `godot-game/export_presets.cfg` (6): Web, Android, iOS,
macOS, Windows Desktop and Linux, exporting under `../builds/<preset>/`.
Web is single-threaded and must be served over HTTP (`make w` serves
`builds/Web` on port 8000). Android is `org.himavanta.zawgyi` (`make apk`,
`make a`). Runnable platform/device verification remains separate from pack
validation and should not be claimed unless actually tested.

From `zawgyi-rl-platformer/`, with Godot 4.8 available (set `GODOT` to the
macOS app path if `godot` is not on PATH):

```sh
make setup
make run
make train
make train ALGORITHM=dqn STEPS=100000 AGENTS=2 SEED=11
make w
make apk

"$GODOT" --headless --path godot-game --import
"$GODOT" --headless --path godot-game --script tests/game.gd --quit-after 60
cd ai-training
python -m unittest discover -s tests
python -m tests.parity
```

The game test prints `Game checks passed` and the two legacy-policy Goal
lines (466 and 500 steps). The parity test requires Node with TypeScript
support. Training defaults to `ai-training/experiments/`; explicit relative
CLI paths resolve from the caller's current directory.

### Verification status recorded by this update

- Godot `--import` completed cleanly after the HUD, songbird-extraction,
  flock and documentation changes.
- `godot-game/tests/game.gd` passed (`Game checks passed`) after those
  changes.
- Flock frames were visually checked composited on a sky tone: clean edges,
  aligned flap cycle, mid-teal distant silhouettes.
- This documentation update itself was checked by confirming referenced paths
  exist (scripts, scenes, tests, policies, presets, tools, raw assets,
  extracted creature frames and the legacy database) and by re-running the
  Godot game test.
- Not verified by this update: live visual feel in the running game beyond
  the owner's acceptance of the flock, audio, device layouts, platform
  executables/signing, and long training runs. Those remain manual/platform
  checks; do not claim them as verified.

### Working conventions reaffirmed

- Keep game code, assets, tests and outputs inside this game directory; keep
  shared repository policy at the root. Read the nearest `AGENTS.md` before
  modifying a game.
- Protect saved policies, checkpoints, experiments, databases and research
  data. Never delete research data or run destructive migrations without
  explicit permission.
- Preserve existing functionality unless explicitly asked to change it.
  Make the smallest complete change and report discrepancies between docs
  and code.
- Documentation changes should be separate from code changes. Do not commit,
  push or rewrite history unless explicitly asked.

## Update: 2026-12-27 — Waterfall parallax fix, asset cleanup, raw_assets organization

This section was appended on 2026-12-27 without removing any earlier content.
Where it differs from older sections (for example `raw_assets/` paths and unused
game assets), this dated update and the code win; older text is kept as
historical record.

### Waterfall overlay alignment (presentation only)

- Root cause: `forest_ambience.gd` previously placed waterfall particles at
  world-space coordinates (`FALLS := [Vector2(150, 352), Vector2(1075, 330)]`)
  measured from the retired flattened backdrop with `z_index = 2`. Under the
  multi-layer parallax scene, `Waterfall1` landed in mid-air over the gap
  between the third and fourth platforms (`x = 1050..1125`).
- Fix:
  - Added `ForestNear/WaterfallLayer` (`Node2D`) in `scenes/forest.tscn`
    (`scroll_scale = Vector2(0.78, 1)`), matching the `MountainsFar/FlockLayer`
    pattern so waterfall effects move with `forest-near.png` and draw behind
    platforms and characters.
  - Updated `FALLS` in `scripts/forest_ambience.gd` to
    `[Vector2(148, 378), Vector2(1290, 278)]` (measured on `forest-near.png`
    scaled from `2172x724` to `1550x540`), attached each root to
    `ForestNear/WaterfallLayer` with `z_index = 0` (fallback to `Ambience`),
    and adjusted base mist/splash offsets from `34/36` to `62/64` px to sit at
    the bottom of each drop.
  - Synced `FALLS_X` in `scripts/forest.gd` to `[148.0, 1290.0]` for proximity
    audio.

### Grounded terrain system and `godot-game/assets/` cleanup

- Active platform rendering uses `scripts/terrain/terrain_renderer.gd` with the
  four complete platform sprites under `godot-game/assets/terrain/platforms/`
  (`platform-01-forest-entrance.png` through `platform-04-alchemist-sanctuary.png`),
  plus active decor sprites (`fern-fronds.png`, `grass-flowers.png`,
  `moss-garden.png`, `vines-left.png`, `vines-mid.png`, `vines-right.png`).
  `scripts/terrain/terrain_segment.gd` remains in the repo as legacy code and
  dynamically references moved cliff/foundation assets, though nothing
  instantiates it.
- Audited all assets in `godot-game/assets/` against static and dynamic
  references (`ui/icons/*.svg`, `ui/buttons/*.png`, font OFL licenses kept).
  Moved 34 unused files out to `raw_assets/`, removed 33 orphaned `.import`
  sidecars, and pruned 8 empty subdirectories (`terrain/atmosphere`, `cliffs`,
  `cliffs/foundations`, `roots`, `sheet`, `structures`, `surfaces`,
  `vegetation`).
- Current `godot-game/assets/` contains 77 active asset files (excluding
  `.import`): `audio/` (16), `backgrounds/` (9), `branding/` (1),
  `characters/` (3), `creatures/` (4: `flock-frame-0..3.png`), `fonts/` (6,
  incl. OFL licenses), `objects/` (1), `terrain/` (10), `ui/` (27).

### Reorganized `raw_assets/` (49 files, kebab-case)

- `raw_assets/audio/` (1): unused `zawgyi_fall.m4a` (replaced by `.mp3`).
- `raw_assets/backgrounds/` (1): retired flattened `himavanta-forest.png`.
- `raw_assets/creatures/` (9): `flock-teal-flight-sequence.png` (moved from
  `terrain/`), `flock-flight-sequence.png`, `songbird-flight-sequence.png`,
  `songbird-flap-animation.png`, `songbird-frame-0..3.png`,
  `teal-gold-songbird-flight.png`. (The songbird remains reserved and is not
  spawned as ambient wildlife.)
- `raw_assets/foliage/` (4): `fern-fronds.webp`, `forest-grass-flowers.webp`,
  `hanging-vines.webp`, `moss-garden.webp`.
- `raw_assets/terrain/` (34): renamed source sheets
  (`himavanta-forest-asset-sheet.png`, `ledge-cliffside.png`,
  `meadow-terrain-strip.png`, `mossy-rocky-cliff-tile.png`), `platforms/`
  (`platform-01..04.png`), and `unused/` (26 retired terrain sprites preserving
  their original subfolder layout).
- Updated the 4 source filename references in `tools/process_terrain_assets.py`
  to match the renamed terrain sheets.

### Discrepancies and notes

- `scripts/forest.gd` has a pre-existing local edit changing `hero.offset` from
  `Vector2(0, -222)` to `Vector2(0, -196)`.
- `VISUAL_OVERHAUL.md` still reflects the pre-reorganization asset notes and
  pre-fix waterfall coordinates.

### Verification status recorded by this update

- Godot 4.8 headless `--import` completed cleanly with no missing-resource
  errors after moving unused assets.
- `godot-game/tests/game.gd` passed (`Game checks passed`, with the
  pre-existing exit warning of 2 leaked `CanvasItem` RIDs / 2 `ObjectDB`
  instances).
- `tools/process_terrain_assets.py` compiled cleanly and all 4 referenced
  terrain sheet paths exist (export script was not re-run).
- Not verified visually: in-game waterfall alignment while scrolling, audio
  proximity fade near both cascades, and device layouts.

## Update: 2026-12-28 — Dedicated ravine falling-death cinematic

This section was appended on 2026-12-28 without removing any earlier content.
Where it differs from older sections, this dated update and the code win.

### Presentation only: simulator untouched

- The simulator in `scripts/environment.gd` is unchanged. Ravine deaths
  (`reason == "Fall"`) terminate at the same step as before.
- `scripts/forest.gd` now builds a presentation-only sequence for ravine
  deaths: the hero does not use the lying-down `lose` animation, is not
  placed on an imaginary floor, and the ground collapse animation is not
  played for `reason == "Fall"`.
- Timeline (local forest node, driven by `forest._process`, total 0.9 s;
  shortened from 1.2 s so the dialog is not delayed — a decaying
  camera-offset shake synced to the fall start replaces the delayed
  phase-D forest-node lift, which read as a jolt and snapped back at
  dialog time. The background is never faded/dimmed, only shaken):
  phase A 0–200 ms intro (`fall_death_intro`, frames 01-02, no loop, 10
  FPS); phase B 200–500 ms loop (`fall_death_loop`, frames 03-06, loop,
  10 FPS) with body tilt ramping to 8 degrees, a golden particle trail
  on only during phase B, and the camera shake (0–450 ms, amplitude
  decaying to zero) running from the fall start; phase C 500–700 ms
  hero opacity fade, trail off, hero hidden; phase D 700–900 ms
  staging before the dialog (background unchanged).
- Hero presentation transform for the sequence matches the normal
  upright animation (scale `82/444`, offset `(0, -196)`). Facing
  (`flip_h`) is preserved and never reset by the presentation.
- Camera keeps its current position during the sequence (a downward
  move would expose empty area because terrain already extends below
  the visible range).
- New assets and tool: source kept at
  `raw_assets/zawgyi-fall-death-spritesheet.png`; runtime sheet
  `godot-game/assets/characters/zawgyi/fall_death.png` (6 equal cells,
  387x444) generated by `tools/process_fall_death_assets.py` from the
  source (stray background pixels removed, frames cropped to content
  and centered). Animation frame registration is row-based via
  `_register_death_frames`/`clip_fall_death_row`.
- Golden trail: `FallDeathTrail` CPUParticles2D (amount 10, lifetime
  0.5 s, direction up, gravity 0, `Tx.spark()` texture, golden/amber
  gradient). Sounds: `FallingWhistle` and the `Fall`
  (`zawgyi_fall.mp3`) death sound at the sequence start, and
  `VictorySparkle` at ~600 ms during the fade; no ground-impact
  sound for ravine deaths.
- Accelerated playback or Reduced motion skips the cinematic (the
  result dialog then appears immediately).
- `main.gd` defers the result dialog for ravine deaths until
  `forest.fall_death_in_progress()` is false; input is cleared on
  terminal; `_reset_episode` calls `forest.cancel_fall_death()`.
  For the ravine result dialog the jewel is Zawgyi's died
  (`lose`, frame 7) animation frame, same as other deaths (the
  diamond ornament was removed at owner request); all other dialog
  content
  (title, reason, progress, time, Try again, Menu) is unchanged.

## Preserved browser baseline

Everything below describes the legacy implementation, its original product
requirements and historical measurements. Train AI and browser-specific
constraints apply only to that baseline. Historical results used the
TypeScript simulator unless explicitly identified otherwise.

## Zawgyi: Quest for the Philosopher's Stone

Nathan's reinforcement learning research project is an educational 2D
platformer inspired by Burmese mythology. Zawgyi, a Burmese alchemist,
crosses three gaps in Himavanta Forest to reach the Philosopher's Stone.
The same deterministic level supports Human Play, Watch AI, and training
independent Q-learning or DQN agents. The interface supports English and
Burmese Unicode.

The browser app uses React, TypeScript, Vite, Phaser, TensorFlow.js, Web
Workers, Recharts, and i18next. Python and NumPy provide an offline DQN
training path. Both training paths publish compatible checkpoints to SQLite.

## Contents

- [Setup](#setup)
- [Modes and controls](#modes-and-controls)
- [Offline DQN training](#offline-dqn-training)
- [Learning configuration](#learning-configuration)
- [Architecture](#architecture)
- [Saved policies](#saved-policies)
- [Assets and localization](#assets-and-localization)
- [Development commands](#development-commands)
- [Reinforcement learning guide](#reinforcement-learning-guide)
- [Historical browser product requirements](#historical-browser-product-requirements)

## Setup

Use Node.js 22.12+ for the browser app and its SQLite policy service. For
the offline trainer, use Node 26.4, the version recorded in the trainer guide.
From the game directory, enter `legacy-web/` and run the application commands.

```bash
cd legacy-web
npm install
npm run dev
```

Open the address printed by Vite.

## Modes and controls

### Human Play

- Move: **A / D** or **Left / Right**.
- Jump: **W**, **Up**, or **Space**; combine with movement to jump sideways.
- Pause/resume: **P / Esc** or the on-screen button.
- Restart: **R** or the on-screen button.
- **S** has no assigned action.
- Pausing freezes simulation and character pose animation. Success/failure is
  displayed on the screen.

Keyboard mappings are defined in `legacy-web/src/features/human-play/keyboard-controller.ts`.

### Watch AI

Watch AI opens a successful **Best** policy when available. It prefers the
fastest successful Best in the latest saved run, then looks for a successful
checkpoint across saved runs. Use the dropdown to select a saved policy,
including Python-trained policies on localhost, or choose the random baseline.
The picker shows available evaluation outcomes and disables incompatible policies.

Playback supports 1×/2×/4×, pause/resume, and restart. Learned policies use
exploration off and receive no learning updates. The episode stops on completion;
a green success or red failure message remains visible until Restart.

### Train AI

- Choose Q-learning or DQN and **1, 2, 4, or 8 agents**.
- Set the training budget in simulator steps. The default is **1,000,000 steps
  per agent**. Each AI episode still has its own **1,200-step** limit.
- Start, pause, resume, stop, reset, save, and load policies.
- Speeds: **1× / 2× / 4× / Max**.
- Render all agents in one shared scene with overview or selected-agent camera.
- Choose **Headless training** to remove the Phaser canvas and disable worker
  snapshots while training, statistics, and charts continue. Use **Max** to
  remove the visible-speed delay.
- View each agent's step usage, latest greedy result, best greedy result, and
  furthest position in the latest evaluation. Charts show exploratory training
  rewards and success rates, with rolling metrics over up to 100 episodes.
- Desktop charts are on the right; narrow screens stack the layout.

Each worker owns a separate environment and policy. Agents do not share Q-tables,
DQN weights, replay buffers, or episode state, and do not collide. More agents
do not combine their learning or guarantee faster training.

Every **100 completed episodes** and at the step budget, each worker runs a
fresh evaluation with exploration and learning off. The first success becomes
**Best**. A later success replaces it only if it finishes in fewer steps. The
worker stops at the budget or after **five evaluations without improvement**
following its first success, then saves **Final**.

If any agents finish without reaching the goal, **Extend step budget** adds the
entered number of steps for those agents and continues their in-memory training.
**Save** pauses training and writes policy checkpoints. **Load** loads policy
weights from the latest saved run. Use Save to keep the current policy before
stopping or leaving an active run.

## Offline DQN training

From `legacy-web`, install the app dependencies with `npm install` and
run the commands below. The trainer uses Python 3 with NumPy and Node with native
TypeScript support and `module.registerHooks`. It was tested with Node 26.4.

```bash
python3 -m pip install -r tools/offline-dqn/requirements.txt
python3 tools/offline-dqn/train.py --steps 1000000 --seed 11
```

The Python trainer runs one DQN agent and uses the game's TypeScript simulator.
It writes **Best** on each faster successful evaluation and **Final** when
training ends. The terminal prints evaluations, throughput, and the checkpoint
IDs. Use a different `--seed` for an independent run.

Open the game on **localhost**. In **Watch AI**, select the checkpoint from the
dropdown and click **Load selected policy**. The list refreshes about every five
seconds while the screen is visible. The trainer uses `.data/policies.sqlite`
by default. Use `--database PATH` for a separate experiment database.

## Learning configuration

`legacy-web/src/modules/game/domain/level.ts` centralizes geometry, physics constants, rewards, observation settings,
Q-learning defaults, sprite dimensions, and game timing.

Q-learning uses a tabular Bellman update with alpha 0.1, gamma 0.95, epsilon
starting at 1, minimum 0.05, and decay 0.997 per episode. Gap-distance bins are
10px near edges and coarser farther away. Equivalent approaches share states
across map positions.

Rewards encourage signed progress, new forward walking distance, safe gap
crossings, and goal completion. Actual jump takeoffs incur a small penalty.
Walking bonuses cannot be repeatedly collected over the same ground.

DQN uses an 8-feature observation, two 64-unit hidden layers, six action outputs,
experience replay, and a target network. In the browser, CPU workers train off
the React thread. The offline trainer uses NumPy for the same DQN architecture.

A seeded regression benchmark compares both state encodings using 5,000 training
episodes per seed and exploration-free evaluation on the fixed level. Such tests
do not establish performance on unseen levels or guarantee every training run
will succeed.

## Architecture

```text
.
├── README.md                          Game setup and deployment
├── PROJECT_CONTEXT.md                 Architecture and research
├── AGENTS.md                          Game instructions
├── godot-game/                        Current game
├── ai-training/                       Current training system
├── builds/                            Local exports
└── legacy-web/
    ├── index.html                     Vite HTML entry point
    ├── package.json / package-lock.json
    ├── vite.config.ts                 React build and policy middleware registration
    ├── tsconfig*.json / eslint.config.js / .prettier*
    ├── public/assets/
    │   ├── audio/                     Background loop and sound effects
    │   ├── backgrounds/               Forest scene and menu artwork
    │   ├── branding/                  Emblem and favicon
    │   ├── characters/zawgyi/         Gameplay, defeat, and victory sprite sheets
    │   ├── objects/                   Philosopher's Stone
    │   ├── terrain/                   Ground platform artwork
    │   └── ui/buttons/                Illustrated button states
    ├── server/                        SQLite middleware and API tests
    ├── src/
    │   ├── main.tsx                   React entry point
    │   ├── app/                       App shell, navigation, and global styles
    │   ├── features/
    │   │   ├── main-menu/             Mode selection
    │   │   ├── human-play/            Keyboard input and manual gameplay
    │   │   ├── watch-ai/              Policy picker and playback controller
    │   │   └── train-ai/              Training controls, charts, and agent statistics
    │   ├── modules/
    │   │   ├── game/
    │   │   │   ├── domain/            Level, physics, rewards, and termination
    │   │   │   ├── application/       Rendering snapshots
    │   │   │   ├── infrastructure/phaser/scenes/
    │   │   │   └── presentation/      Canvas wrapper and resize handling
    │   │   ├── reinforcement-learning/
    │   │   │   ├── domain/policies/   Observation encoding and DQN configuration
    │   │   │   ├── application/       Greedy evaluation
    │   │   │   └── infrastructure/
    │   │   │       ├── algorithms/    Tabular Q-learning, DQN, and replay buffer
    │   │   │       ├── persistence/   Checkpoints, API client, and IndexedDB migration
    │   │   │       └── workers/       Worker protocol, lifecycle, and training loop
    │   │   └── training/application/ Run controls and coordinated checkpoint saves
    │   └── shared/
    │       ├── i18n/                  Translations and language switcher
    │       └── ui/                    Illustrated button
    └── tools/offline-dqn/
        ├── train.py                   Experiment entry point and evaluation
        ├── dqn.py                     NumPy learner
        ├── simulator.mjs              Node bridge to the TypeScript simulator
        ├── policy_store.py            SQLite writes and compatible checkpoints
        └── requirements.txt           Python dependencies
```

Local runtime files live under the application directory. `node_modules/`
contains installed dependencies, `dist/` contains the build, and `.data/`
contains policy storage.

### Runtime data flow

| Entry point | Simulation and output |
| --- | --- |
| Human Play | Keyboard controller selects an action. The game controller advances the simulator and sends snapshots to the canvas. |
| Watch AI | The selected policy or random baseline chooses actions. Playback advances the simulator and sends snapshots to the canvas and results to the screen. |
| Train AI | The training controller starts one worker per agent. Workers own their simulators and send statistics and optional snapshots to the screen. Checkpoints go through the policy API. |
| Offline DQN | Python sends requests to the Node bridge to step the same simulator, trains its NumPy model, and writes checkpoints directly to SQLite. |

All modes use the same deterministic TypeScript simulator at 1/60-second steps.
Phaser draws snapshots rather than owning gameplay physics. Controllers report
changes through callbacks and are disposed when their screens unmount.

## Saved policies

The Vite dev and preview servers and the Python trainer use
**`.data/policies.sqlite`** under the application directory. A session cookie
identifies browser-trained policies. Offline policies are shared across local
Watch AI sessions and are served only over loopback. Clearing a session cookie
loses access to its browser-trained records. The rows remain in SQLite.

| Record key | Contents |
| --- | --- |
| `zawgyi/checkpoint/<runId>/<agentId>/best` | Fastest successful greedy policy |
| `zawgyi/checkpoint/<runId>/<agentId>/final` | Policy and evaluation when training ends automatically |
| `zawgyi/checkpoint/<runId>/<agentId>/manual` | Policy saved with the Save button |
| `zawgyi/latest-manifest` | Latest browser-saved run and references to its agent checkpoints |

One run ID groups all agents. For browser training, the completion manifest
references the worker checkpoints after all agents save successfully. Q-learning
saves its Q-table. DQN stores the model and metadata together. Older compatible policies remain
selectable in Watch AI. Current observation and reward versions are both `v2`.

Extending an open browser run preserves its in-memory training state. In
Train AI, loading the latest browser run starts a new run from saved weights
with fresh DQN replay and optimizer state. On startup, the app imports legacy
IndexedDB policies into SQLite once per browser session.

### Policy API

The [Vite policy middleware](legacy-web/server/policy-storage.ts)
mounts on the development and preview servers. For local use of the built
app with saved policies, run `npm run preview`. A static host serving only
`dist/` needs a compatible policy backend to support persistence.

| Request | Result |
| --- | --- |
| `POST /api/policies/session` | Initializes or refreshes the browser session cookie. |
| `GET /api/policies` | Lists checkpoint metadata visible to the session. |
| `GET /api/policies?key=KEY` | Reads one policy record or returns JSON `null` if absent. |
| `PUT /api/policies?key=KEY` | Saves a JSON record in the active browser session. The migration client can add `import` to preserve an existing row. |

SQLite stores JSON records keyed by browser ID and record key. Offline rows
use the shared `offline-local` scope. Local access depends on a loopback host
and socket address with no forwarding headers.

## Assets and localization

Game art and branding live under `legacy-web/public/assets/`.

- `characters/zawgyi/spritesheet.png` holds eight character poses.
- `backgrounds/himavanta-forest.png` is the scene background.
- `terrain/grass-platform.png` is scaled proportionally across ground segments.
- `objects/philosopher-stone.png` is the nine-frame goal sprite sheet.
- `branding/alchemist-emblem.png` supplies the menu emblem and favicon.
- `characters/zawgyi/defeat_nimation.png` and
  `characters/zawgyi/zawgyi_victory.png` supply the outcome animations.
- `backgrounds/menu-background-1920x1080.png` and `ui/buttons/` supply menu art.
- Human Play and Watch AI start the forest background loop on entry and play a
  stone pickup effect on success. Train AI keeps those sounds off.

English/Burmese selection persists in localStorage. Some statistics labels,
diagnostic messages, and chart headings remain English-only. Myanmar font
availability depends on the configured system fallbacks; a bundled font is not
provided. Ordinary movement poses follow actions and animation timing. A complete
grounded, jumping, and falling animation model remains a refinement.

## Development commands

Run these commands in `legacy-web/`.

| Command | Purpose |
| --- | --- |
| `npm run dev` | Start Vite development server |
| `npm run format` | Format with Prettier and existing ignore rules |
| `npm run test` | Run Vitest interactively |
| `npm run test:run` | Run tests once, including the slower learning benchmark |
| `npm run typecheck` | Check TypeScript |
| `npm run lint` | Run ESLint |
| `npm run build` | Typecheck and produce `dist/` |
| `npm run preview` | Serve the production build locally |

Phaser and TensorFlow.js produce large bundle warnings. Headless rendering
reduces display overhead, but DQN optimization still consumes CPU and memory.

## Reinforcement learning guide

Zawgyi learns actions through game interactions and rewards. There is no scripted
“jump here” route. Both learners are **model-free, off-policy value-based methods**:
they estimate action values without learning a model of the world's dynamics.
Q-learning's off-policy update is described in [Sutton and Barto, §6.5](https://people.cs.umass.edu/~barto/courses/cs687/Chapter%206.pdf);
the neural approach follows the replay/target-network ideas in the
[original DQN paper](https://doi.org/10.1038/nature14236).

### 1. The agent–environment loop

```mermaid
flowchart LR
    E["Environment: physics + rewards"] -->|"Observation oₜ"| P["Policy: Q-table or DQN"]
    P -->|"Action aₜ"| E
    E -->|"Reward rₜ₊₁, next observation, done"| U["Learning update"]
    U --> P
```

| RL concept | In this game |
| --- | --- |
| Agent | One Q-learning table or DQN model |
| Environment | Deterministic Himavanta simulator |
| Observation | Features derived from player position, movement, and next gap |
| Action | Idle, left, right, jump, jump-left, jump-right |
| Reward | Numeric feedback after each action |
| Episode | Spawn until goal, falling, or 1,200-step limit |
| Policy | Rule for selecting an action from estimated Q-values |
| Q-value | Estimated discounted future return for an observation/action |

One simulation step represents **1/60 second**, regardless of rendering or training speed.
Success requires being grounded at **x ≥ 1470**. Falling below **y > 590** or
reaching the step limit ends an unsuccessful episode.

The objective is expected discounted return, not merely the next reward:

$$
G_t = \sum_{k=0}^{T-t-1}\gamma^k r_{t+k+1}
$$

Here, **γ** discounts later rewards; **T** is the terminal step.

Expanded form:

$$
G_t = r_{t+1} + \gamma r_{t+2} + \gamma^2 r_{t+3}
+ \cdots + \gamma^{T-t-1}r_T
$$

- **Gₜ:** discounted future reward starting at time t.
- **rₜ₊₁:** reward received after the next action.
- **γ:** discount factor; later rewards receive progressively smaller weights when 0 < γ < 1.
- **T:** step when the episode ends.

Example: with three remaining rewards **2, 4, 10** and **γ = 0.9**:

$$
G_t = 2 + (0.9 \times 4) + (0.9^2 \times 10)
= 2 + 3.6 + 8.1 = 13.7
$$

### 2. What the agent observes

The learner receives features, not image pixels.

**Game constants** come from the level geometry and movement rules.

| Value | What it represents | Theory behind it | Example | How it informs the next move |
| --- | --- | --- | --- | --- |
| 1550 px | Level width | Expresses horizontal distances as fractions of the map width | At x = 775, progress is `775 / 1550 = 0.5` | DQN can learn to keep moving right through an early stretch of the level. |
| 420 px | Ground Y coordinate | Subtracting the character's Y gives a positive height above ground because screen Y increases downward | At y = 376, height above ground is `420 − 376 = 44` px | Height helps distinguish standing from being over a gap, where moving right can help reach the far side. |
| 180 px/s | Full horizontal movement speed | Maps full speed left and right to −1 and +1 | Moving left at full speed gives `−180 / 180 = −1` | DQN can use the current direction of travel when scoring whether to keep moving or reverse. |
| 1470 px | Goal X coordinate | Subtracting the current X gives the horizontal distance still to travel | At x = 1160, the goal input is `(1470 − 1160) / 1550 = 0.2` | With the goal close and no gap ahead, DQN can learn to walk the remaining distance. |

**Agent observation choices** define how measurements are scaled or encoded.

| Value | What it represents | Theory behind it | Example | How it informs the next move |
| --- | --- | --- | --- | --- |
| 300 px | Gap look-ahead scale | A 159 px jump across a 75 px gap leaves about 84 px for takeoff before the edge. This scale gives the agent information well before that window | 150 px ahead gives `0.5`. At 300 px or farther, the input is capped at `1` | A gap far ahead allows more walking. A nearby edge makes jump-right worth considering. |
| 100 px | Reference gap width | Converts gap widths to a common scale so the agent can distinguish hazards of different sizes | A 65 px gap gives `65 / 100 = 0.65` | A wider gap can require more forward travel in the air to reach the far side. |
| 220 px | Height scale relative to the ground | Covers the jump peak (~88 px above ground) and fall cutoff (~170 px below ground) without clipping either. A 100 px scale would clip falls deeper than 100 px to −1 | Jump peak: `88 / 220 ≈ +0.40`. Near fall cutoff: `−170 / 220 ≈ −0.77` | Near ground height and descending, continuing right can help Zawgyi land beyond the gap. |
| 450 px/s | Reference vertical speed | A normal jump reaches about 390 px/s vertically. A 450 px/s scale uses most of the input range while leaving some headroom. Faster falls clip to +1. Use a larger scale if those speeds need to be distinguished | At takeoff, `−390 / 450 ≈ −0.87` | At the same height, rising leaves more airtime than falling. This helps the agent time movement toward the landing platform. |
| 1 or 0 | Grounded flag | Indicates whether the character is on solid ground and can initiate a jump | Standing on a platform gives `1`. In midair it gives `0` | On the ground, jump-right can start a jump. In midair, right still moves Zawgyi toward the landing. |

| DQN feature | Normalization before clamping |
| --- | --- |
| Progress | x / 1550 |
| Distance to next gap | distance / 300 |
| Next gap width | width / 100 |
| Height above ground | (420 − y) / 220 |
| Horizontal velocity | vx / 180 |
| Vertical velocity | vy / 450 |
| Grounded | 1 or 0 |
| Distance to goal | (1470 − x) / 1550 |

Values are clamped to appropriate **[0, 1]** or **[−1, 1]** ranges.

**Tabular Q-learning** instead bins gap distance, gap width, height, vertical
velocity, and grounded state into a string key. Gap distance uses **10px bins
within ±120px** and **50px bins farther away**. It omits absolute map position,
allowing similar gap approaches to share learned values.

**Theory boundary:** the complete environment state also includes elapsed steps,
already-rewarded gaps, and furthest progress. These are absent from the observations,
and binning merges distinct situations. The observation is therefore not guaranteed
to be Markov: identical observations can have different future rewards. Standard
tabular convergence guarantees do not automatically apply to this implementation.

### 3. Rewards

Rewards are added together each step:

| Event | Reward | Example | Why it’s used |
| --- | --- | --- | --- |
| Time cost | −0.01 | Standing still for one step costs −0.01. | Discourages waiting and encourages finishing sooner. |
| Signed forward/backward displacement | 0.05 × Δx | Moving 3 px right adds +0.15. Moving 3 px left adds −0.15. | Encourages moving toward the goal and discourages backtracking. |
| New forward distance while grounded before and after the step | +0.02 × new distance | Reaching 3 px beyond the previous furthest position on foot adds +0.06. | Favors walking on safe ground and rewards new progress only once. |
| Actual jump takeoff | −0.5 | A jump from the ground costs −0.5 on the takeoff step. | Discourages unnecessary jumps while leaving useful jumps available. |
| Safely pass a gap's landing edge by 8px | +4 once per gap | The first time Zawgyi is grounded at or beyond x = 353 after the first gap, he earns +4. | Gives feedback for clearing each obstacle before the final goal. |
| Reach the stone | +100 | Reaching x = 1470 while grounded adds +100. | Makes reaching the stone the main objective. |
| Fall or timeout | −40 | Falling below y = 590 or timing out at 1,200 steps adds −40. | Discourages falling and running out of time. |

Example: walking 3px onto previously unvisited ground earns
**−0.01 + 0.15 + 0.06 = 0.20** before other bonuses.

- Moving backward subtracts progress reward.
- Revisiting ground cannot repeatedly earn the walking bonus.
- Jump cost applies once on takeoff, not on every airborne step.
- Goal completion and step efficiency must still be checked: higher reward alone
  does not prove better gameplay.

These are task-specific shaping rewards, not a proven policy-invariant shaping
scheme. Walking and jumping have equal horizontal speed.

### 4. Q-learning versus DQN

For a transition, both methods use a temporal-difference target:

$$
y =
\begin{cases}
r & \text{if terminal} \\
r + \gamma\max_{a'}Q_{\text{bootstrap}}(o', a') & \text{otherwise}
\end{cases}
$$

| Detail | Q-learning | DQN |
| --- | --- | --- |
| Representation | Map: binned key → six Q-values | Neural network: 8 → 64 ReLU → 64 ReLU → 6 |
| Update | Q ← Q + α(y − Q) | Adam minimizes mean squared error against targets |
| Bootstrap values | Current Q-table | Separate target network |
| Learning rate | α = 0.1 | 0.001 |
| Discount γ | 0.95 | 0.99 |
| Experience | Update from each transition | Replay buffer of up to 20,000 transitions |
| Optimization schedule | Every step | Every fourth step, once 32 samples exist |
| Target synchronization | Not applicable | Copy online weights every 250 optimizer updates |

DQN samples replay batches of 32 **with replacement**. Its implementation copies
current predictions into a target array and replaces the taken-action entry with
the TD target. The other action entries retain their current predictions.

Replay reduces sequential correlation; the target network slows changes to
bootstrap targets. Neither guarantees stable improvement. This is basic DQN,
not Double DQN or a policy-gradient algorithm.

#### Exploration versus exploitation

Training uses **epsilon-greedy** selection:

- Probability **ε**: choose a uniformly random action.
- Otherwise: choose an action with the highest estimated Q-value.
- After each completed training episode:
  **ε ← max(0.05, ε × decay)**.

| Setting | Q-learning | DQN |
| --- | --- | --- |
| Initial ε | 1.0 | 1.0 |
| Decay | 0.997 | 0.995 |
| Minimum ε | 0.05 | 0.05 |

Q-learning randomly breaks greedy ties during training. Evaluation uses the first
highest-valued action; DQN also chooses the first maximum. Watch AI and evaluation
disable exploration.

### 5. One training step

The sequence below shows browser training. The offline trainer uses one Python
DQN agent. The Node bridge runs the same TypeScript simulator, including
observations and rewards. NumPy handles action selection, replay, and network
updates. [Offline training command](#offline-dqn-training)

```mermaid
sequenceDiagram
    participant W as Agent worker
    participant P as Learner
    participant E as Training environment
    participant UI as React / Phaser
    W->>E: Read current state
    W->>P: Encode observation and choose an action with exploration
    P-->>W: Action
    W->>E: step(action)
    E-->>W: Next state, reward, terminal flag
    alt Q-learning
        W->>P: Update Q-table
    else DQN
        W->>P: Add transition to replay
        opt Fourth step and replay has 32 samples
            W->>P: Train batch and periodically sync target
        end
    end
    opt Rendering enabled
        W-->>UI: Throttled character snapshot
    end
    W-->>UI: Live statistics and end-of-episode history
```

There are **1/2/4/8 independent workers**, each with its own environment, learner,
replay buffer, and episode lifecycle. This is parallel independent learning,
not cooperative multi-agent RL or a shared policy.
Headless mode skips rendering/snapshots; it preserves learning rules.

### 6. Evaluation, best policies, and stopping

```mermaid
flowchart TD
    A["Train with exploration"] --> B{"Completed episode count is a multiple of 100, or step budget reached?"}
    B -->|No| A
    B -->|Yes| C["Run a fresh greedy episode"]
    C --> D{"First success or faster success?"}
    D -->|Yes| E["Save Best and reset patience"]
    D -->|No| F["Count a non-improvement if Best exists"]
    E --> G{"Step budget reached or five non-improvements?"}
    F --> G
    G -->|No| A
    G -->|Yes| H["Save Final and report outcome"]
```

Each evaluation runs **one greedy episode** from the normal spawn with no
exploration, weight or table updates, replay insertion, or epsilon decay. Its
steps are separate from the **1,000,000 training steps per agent** allowed by
default. The per-episode limit remains **1,200 steps**.

| Evaluation result | Effect |
| --- | --- |
| First success | Save Best and start tracking improvement. |
| Faster success | Replace Best and reset the non-improvement count. |
| Tie or slower success | Keep Best and count one non-improvement. |
| Failure | Count one non-improvement only if a successful Best exists. |

Five consecutive non-improvements stop that agent. A run can reach the step
budget before any success. The user can then add training steps for unsolved
agents without discarding their in-memory learner or episode state.

Separate greedy results from exploratory rewards. A later policy can take
longer or fail even after an earlier success. On this deterministic level,
replaying one greedy policy tests the same starting condition. To compare
algorithms, train with independent seeds under the same step budget. In a
100,000-step pilot, none of the three Q-learning runs or three DQN runs reached
the goal in evaluation. The app's default budget is provisional.

In one offline run with seed 11, the first greedy success came after 500,860
training steps. Best finished in 476 steps, and Final missed the goal.

### 7. Checkpoints and code map

SQLite stores `<runId>/<agentId>/best` after the first successful evaluation and
`<runId>/<agentId>/final` after automatic completion. The latest-run manifest
tracks browser runs. The Python trainer writes its checkpoints directly to the
same database. On localhost, Watch AI lists both sources in one dropdown and
prefers a successful Best. Stored DQN checkpoints preserve model weights and
evaluation metadata. Replay and optimizer state start fresh when training is
restarted from saved weights.

| Source | Responsibility |
| --- | --- |
| [Game domain](legacy-web/src/modules/game/domain/) | Level, physics, reward and episode termination |
| [RL domain and application](legacy-web/src/modules/reinforcement-learning/) | Observations and evaluation |
| [Algorithms](legacy-web/src/modules/reinforcement-learning/infrastructure/algorithms/) | Q-learning, DQN and replay |
| [Trainer worker](legacy-web/src/modules/reinforcement-learning/infrastructure/workers/trainer.worker.ts) | Browser training, evaluation and checkpoint saves |
| [Offline DQN trainer](legacy-web/tools/offline-dqn/) | Python DQN, TypeScript simulator bridge, and direct SQLite saves |
| [Policy persistence](legacy-web/src/modules/reinforcement-learning/infrastructure/persistence/checkpoints.ts) | Saved policies, compatibility and run manifest |

## Historical browser product requirements

This section records intended behavior, MVP acceptance criteria, and future
improvements. Use the implementation sections above for current operation
and the implementation boundaries below for known gaps.

### 1. Game Overview**Game Name:** Zawgyi: Quest for the Philosopher's Stone

**Game Type:** 2D Side-Scrolling Platformer

**Game Theme:** Burmese Mythology, Alchemy, Himalayan Jungle and Mountains

**Languages:** English and Burmese (မြန်မာ)

**Main Purpose:** Create a 2D platformer game where users can play manually, train an AI agent using Reinforcement Learning, and watch the AI learn and play the game.

### 2. Game Story

The main character is **Zawgyi (ဇော်ဂျီ)**, a mystical Burmese alchemist searching for the legendary **Philosopher's Stone (ဓာတ်လုံး)**.

Zawgyi travels through the mysterious Himalayan forests and mountains, overcoming dangerous terrain and obstacles to find the magical stone.

The game begins in the mystical **Himavanta Forest (ဟိမဝန္တာတော)**.

### 3. Main Character

The player controls Zawgyi, a traditional Burmese mystical alchemist.

**Appearance:**

- Traditional red clothing.
- Mystical alchemist appearance.
- Optional magical staff.
- Simple character animations.

**Abilities:**

- Move left.
- Move right.
- Jump.
- Land on platforms.
- Fall.
- Respawn after failure.

For the initial version, Zawgyi does not need fighting abilities, magic spells, or other advanced actions.

### 4. Game Environment

The game takes place in a 2D side-scrolling world inspired by Himalayan jungles and mountains.

**Initial level requirements:**

- One short, playable level.
- Forest and mountain background.
- Solid ground and platforms.
- Small gaps that require jumping.
- Starting position for Zawgyi.
- Philosopher's Stone at the end of the level.
- Camera follows the character as it moves.

The first level should be simple enough for both human players and AI agents to complete.

### 5. Game Objectives

**Main Objective:**

Reach the Philosopher's Stone at the end of the level.

**Success Conditions:**

- Zawgyi successfully reaches the stone.
- The game displays a success message.
- The level is marked as completed.

**Failure Conditions:**

- Zawgyi falls into a dangerous gap.
- The game displays a failure message or automatically restarts.

### 6. Game Modes

The game must support three modes.

#### 6.1 Human Play Mode

Users can play the game themselves.

**Requirements:**

- Control Zawgyi using a keyboard.
- Move left and right.
- Jump over gaps.
- Land on platforms.
- Reach the Philosopher's Stone.
- Pause and resume.
- Restart the level.

#### 6.2 Watch AI Mode

Users can watch an AI agent play the game automatically.

**Requirements:**

- The AI controls Zawgyi without human input.
- Users can see the AI moving and jumping.
- AI attempts to avoid gaps and obstacles.
- AI tries to reach the Philosopher's Stone.
- Stop at success or failure and keep the outcome visible until the user restarts.
- Pause and resume AI gameplay.
- Restart the current AI episode.
- Adjust gameplay speed (1×, 2×, 4×).
- Watch an untrained AI agent.
- Watch a trained AI agent.
- Select a specific saved run and agent, with algorithm, episode count, and
  save time shown. On localhost, list Python-trained checkpoints in the same
  dropdown and refresh the list while Watch AI is visible.
- Open a successful Best checkpoint when available and provide a shortcut to
  reload the recommended policy.
- Mark incompatible checkpoints and prevent selecting them for playback.
- Clearly identify whether the AI is trained or untrained.

**Important:** The AI must make its own decisions based on reinforcement learning rather than following predefined movements or scripted paths.

#### 6.3 Train AI Mode

Users can train an AI agent to play the platformer.

**Requirements:**

- Start AI training.
- Pause and resume training.
- Stop training.
- Restart training from the beginning.
- Set a hard simulator-step budget per agent. Default to 1,000,000 steps.
- Let users add steps for agents that reach their budget without a successful
  evaluation and resume those agents from their in-memory state.
- Allow the AI to learn through repeated attempts.
- Reward successful behavior.
- Penalize unsuccessful behavior.
- Automatically restart training after each attempt.
- Display training progress.
- Save training progress.
- Continue training a previously trained agent.
- Watch the AI playing during training.
- Watch the trained AI after training.
- Choose Q-learning or DQN.
- Select 1, 2, 4, or 8 independent agents.
- Switch between rendered and headless training during a run.
- Keep statistics and charts active when rendering is disabled.

#### 6.4 Offline DQN training

- Train one DQN agent from the terminal with a configurable step budget and seed.
- Reuse the game's TypeScript simulator, rewards, and observations.
- Save checkpoints directly to the app's SQLite database for Watch AI.

### 7. Reinforcement Learning Requirements

The AI must learn how to play through trial and error.

**AI Learning Behavior:**

- Initially, the AI does not know how to complete the level.
- The AI explores different movements and jumps.
- The AI receives rewards or penalties based on its actions.
- The AI gradually improves its decisions.
- The AI learns how to jump over gaps.
- The AI learns how to avoid falling.
- The AI learns how to reach the destination.

**Reward Examples:**

| AI Behavior                 | Reward                |
| --------------------------- | --------------------- |
| Reaches Philosopher's Stone | Large positive reward |
| Moves closer to the goal    | Small positive reward |
| Successfully crosses a gap  | Positive reward       |
| Falls into a gap            | Large negative reward |
| Takes unnecessary actions   | Small negative reward |

Current reward settings are centralized in [the level configuration](legacy-web/src/modules/game/domain/level.ts):

| Event | Reward |
| ----- | ------ |
| Each environment step | −0.01 |
| Signed horizontal progress | +0.05 × change in X |
| New forward walking progress on solid ground | +0.02 × newly reached distance |
| Actual jump takeoff | −0.5, once per takeoff |
| Safely pass each gap | +4, once per gap per episode |
| Reach the goal | +100 |
| Fall or timeout | −40 |

Walking bonuses must not be farmable by repeating already-covered ground.
Necessary jumps remain available. Walking and jumping use the same horizontal
speed; rewards encourage efficient completion and discourage unnecessary jumps,
but do not guarantee that the learned policy is optimal.

The AI should learn to complete the level successfully and efficiently, rather than simply memorize predefined movements.

### 8. AI Gameplay Visualization

Users must be able to watch how the AI behaves.

**During AI Gameplay:**

- Display the AI-controlled Zawgyi.
- Show running and jumping movements.
- Show mistakes and failures.
- Show successful attempts.
- Display the current AI action.
- Display the AI's progress toward the goal.

**During AI Training:**

- Allow users to observe learning attempts.
- Show how AI performance changes over time.
- Show both failed and successful episodes.
- Allow users to switch between watching gameplay and viewing training results.

The AI gameplay must be visually understandable and entertaining to watch.

### 9. AI Training Dashboard

Provide a dashboard for monitoring training.

**Training Controls:**

- Start Training
- Pause Training
- Resume Training
- Stop Training
- Reset Training
- Save AI
- Load AI
- Watch AI

**Training Information:**

- Current episode, steps used, and step budget per agent.
- Latest and best greedy outcomes and steps to goal.
- Furthest position in the latest greedy evaluation.
- Current AI status, including solved and budget reached.

**Training Charts:**

- Rewards over time.
- Average rewards.
- Exploratory training success rate over time.

All displayed information must reflect actual AI training results.

### 10. Language Requirements

Support two languages:

- English
- Burmese (မြန်မာ)

Users must be able to switch languages.

Translate:

- Main menu.
- Game buttons.
- Game instructions.
- Success and failure messages.
- AI training controls.
- AI training information.
- Gameplay status.
- Settings.

Burmese text must display correctly and be easy to read.

### 11. Game Interface

#### Main Menu

Include:

- Play Game
- Watch AI
- Train AI
- Language Selection

#### Gameplay Screen

Include:

- Main game area.
- Current game mode.
- Level progress.
- Pause / Resume.
- Restart.
- Return to main menu.

#### AI Gameplay Screen

Include:

- Main game area with AI-controlled character.
- Current episode.
- Current reward.
- AI status.
- AI action.
- Success / Failure information.
- Game speed controls.
- Pause / Resume.

#### Training Screen

Include:

- AI training controls.
- Live AI gameplay viewing area.
- Optional headless mode that removes the Phaser canvas and suppresses worker snapshots.
- Training statistics.
- Training charts.
- Desktop layout with controls, game, and statistics on the left and charts on
  the right; stack the columns on smaller screens.
- Watch Trained AI option.

### 12. Visual and Art Requirements

**Art Style:**

- 2D pixel art or simple illustrated graphics.
- Traditional Burmese mythology inspiration.
- Mystical forest atmosphere.
- Himalayan mountains.
- Natural forest colors.
- Magical lighting effects.

**Main Character:**

- Recognizable Burmese Zawgyi appearance.
- Traditional red clothing.
- Basic movement animations.

**Environment:**

- Forest background.
- Mountains.
- Ground and platforms.
- Dangerous gaps.
- Magical stone at the destination.

The initial version should prioritize clarity and playable gameplay over complex graphics.

### 13. Initial Version Scope (MVP)

The first version must include:

- One playable level.
- One Zawgyi character.
- Basic left/right movement.
- Jumping and gravity.
- Platforms and gaps.
- Philosopher's Stone as the goal.
- Human Play Mode.
- Watch AI Mode.
- Train AI Mode.
- Basic reinforcement learning.
- Visible AI gameplay.
- Automatic episode restart during training; explicit restart after Watch AI outcomes.
- Basic training statistics.
- Save and load trained AI.
- English and Burmese language switching.
- Simple menus and controls.

**Not required for the initial version:**

- Enemies.
- Combat.
- Magic spells.
- Inventory.
- Multiple levels.
- Multiplayer.
- Character customization.
- Complex storytelling.
- Advanced graphics.
- Online accounts.
- Leaderboards.

### 14. Future Improvements

After the initial version is working, the game may introduce:

- Multiple Himalayan jungle and mountain levels.
- Moving platforms.
- Different obstacles and traps.
- Enemies and creatures inspired by Burmese mythology.
- Magic abilities.
- Collectible items.
- Randomly generated levels.
- Additional multi-agent experiments beyond the independent 1/2/4/8-agent setup.
- Side-by-side AI gameplay comparison.
- Algorithms beyond Q-learning and DQN.
- AI competitions.
- More advanced training visualizations.
- Increasing level difficulty.

### 15. Success Criteria

The initial project is considered successful when:

1. A human can play and complete the level.
2. An AI agent can control Zawgyi independently.
3. Users can watch the AI playing in real time.
4. Users can start and monitor AI training.
5. The AI learns through rewards and penalties.
6. A trained AI demonstrates improved performance compared with an untrained AI.
7. Users can watch the trained AI attempt to complete the level.
8. AI gameplay and training results are visible and understandable.
9. Users can switch between English and Burmese.
10. The game is simple, playable, and ready for future expansion.

### 16. Multiple AI Agents in Train AI Mode

#### 16.1 Overview

**Multiple AI Agents** must be an optional feature integrated directly into **Train AI Mode**, not a separate game mode.

Users can choose to train a single AI agent or multiple AI agents simultaneously.

When rendering is enabled, all selected agents must be visible playing and
learning together in the same 2D side-scrolling scene. Headless training is an
option inside Train AI Mode, not a fourth mode.

#### 16.2 Agent Selection

Before starting training, users can select the number of AI agents.

**Available options:**

- 1 Agent (default)
- 2 Agents
- 4 Agents
- 8 Agents

The selected number of agents will be created when training starts.

#### 16.3 Simultaneous Training

When multiple agents are selected:

- All agents start training simultaneously.
- Each agent controls its own Zawgyi character.
- Each agent makes independent decisions.
- Each agent learns independently through reinforcement learning.
- Each agent receives its own rewards and penalties.
- Each agent has its own training episodes and progress.
- All agents use the same level, obstacles, and game rules.
- Agents do not collide with or interfere with one another.
- When an agent fails or completes the level, only that agent restarts.
- Other agents continue training without interruption.
- Agents may discover different strategies and improve at different rates.

#### 16.4 Live Training Visualization

Users must be able to watch all agents training together in **one shared game scene**.

Requirements:

- Display all active agents simultaneously when visualization is enabled.
- Give each agent a unique identifier (AI-1, AI-2, etc.).
- Use different colors or visual indicators to distinguish agents.
- Show their movements, jumps, successes, and failures.
- Show agents restarting independently.
- Allow selecting an agent to view its details.
- Allow the camera to follow a selected agent.
- Provide an overview camera to view the entire level.
- Keep the game visually clear when agents overlap.
- Allow visualization to be disabled without interrupting learning or charts.
- Do not imply that rendering off removes simulation work or DQN optimizer cost.

#### 16.5 Training Controls

Provide controls within Train AI Mode.

**Training controls:**

- Number of Agents: 1 / 2 / 4 / 8
- Start Training
- Pause Training
- Resume Training
- Stop Training
- Reset Training
- Training Speed: 1× / 2× / 4× / Maximum
- Save Trained Agents
- Watch Trained AI

Training speed controls must affect the simulation speed while keeping the interface responsive.

#### 16.6 Training Dashboard

When multiple agents are training, show individual performance statistics.

| Agent | Episode | Latest greedy | Best greedy | Status |
| --- | --- | --- | --- | --- |
| AI-1 | 600 | Missed goal | Goal in 491 steps | Solved |
| AI-2 | 600 | Missed goal | — | Training |

_Illustrative values only._

The dashboard must display actual training results and update during training.

Show exploratory rewards and success rates in the charts. Show greedy evaluation
results separately in the agent table.

#### 16.7 Single-Agent Training

When **1 Agent** is selected:

- The game behaves like the original single-agent Train AI Mode.
- Only one Zawgyi character appears.
- Training controls and statistics work normally.
- No unnecessary multi-agent interface elements are displayed.

#### 16.8 Watch AI Mode Integration

**Watch AI Mode remains a separate existing mode**, but it is not necessary to create a new Multiple AI Mode.

After training, users can:

- Select a saved trained agent.
- Watch the selected agent play.
- Compare trained and untrained behavior.
- Optionally watch multiple previously trained agents together in the same scene.

#### 16.9 Updated Train AI Mode Interface

```text
TRAIN AI MODE
────────────────────────────────────────

Training Settings

Number of AI Agents:
(●) 1    ( ) 2    ( ) 4    ( ) 8

Training Steps per Agent: 1,000,000
Training Speed: 1× / 2× / 4× / Max

[ Start Training ]  [ Pause ]  [ Stop ]

────────────────────────────────────────

           LIVE GAME SCENE

        AI-1       AI-2
          🧙        🧙

      AI-3                AI-4
       🧙                  🧙

  ━━━━━━━    ━━━━━━━    ━━━━━━━━━━
           Gaps and Platforms

────────────────────────────────────────

AGENT PERFORMANCE

Agent    Episode   Steps Used   Latest Greedy   Best Greedy
AI-1      600       300,000      Missed goal     Goal in 491 steps
AI-2      600       300,000      Missed goal     —

────────────────────────────────────────

[ Training Charts ]

[ Save Agents ]  [ Watch Trained AI ]
```

#### 16.10 MVP Acceptance Criteria

1. Train AI Mode provides a choice of 1, 2, 4, or 8 agents.
2. Single-agent training remains the default.
3. Multiple agents can train simultaneously.
4. All agents appear in the same game scene when visualization is enabled.
5. Each agent learns and makes decisions independently.
6. Each agent maintains independent episodes, rewards, and statistics.
7. Individual agent failures do not interrupt other agents.
8. Training progress is visible in real time.
9. Users can compare agent performance.
10. Users can save trained agents and watch their learned gameplay.
11. Training reports whether each agent solved the level or exhausted its step
    budget. Extending the budget continues only the unsolved agents.

### Final Requirement

**Train AI Mode must support optional multi-agent training within one shared game scene.**
Users choose how many agents to train. Each learns independently; gameplay is
displayed together when rendering is enabled, and metrics remain visible in headless mode.

The game must retain its three original modes:

1. **Human Play Mode** — Play the platformer manually.
2. **Watch AI Mode** — Watch trained or untrained AI gameplay.
3. **Train AI Mode** — Train one or multiple AI agents with live visualization and performance monitoring.

---

### Final Project Goal

**Develop a Burmese mythology-inspired 2D platformer where a Zawgyi alchemist searches for the Philosopher's Stone, while users can play manually, train an AI agent through reinforcement learning, and visually observe how the AI learns to overcome obstacles and complete the game.**

The main focus is not creating a complex platformer. It is creating an engaging and interactive environment for **learning, experimenting with, and visualizing Reinforcement Learning**.

### Evaluation and persistence

- Evaluate with exploration and learning disabled every 100 completed episodes
  and at the step budget. Use a fresh episode from the normal spawn.
- Save the first successful policy as Best. Replace it only with a faster
  successful policy. Stop early after five consecutive evaluations without
  improvement once Best exists. Report budget exhaustion when no evaluation
  reached the goal.
- Save Final on automatic completion, even if the last evaluation failed.
  Keep Final and Best under the same run ID. For browser training, publish
  the latest-run manifest after all agents save their checkpoints.
- Store policies and compatibility metadata in SQLite. Scope browser-trained
  policies to the browser session. Serve offline-trained policies to local
  Watch AI sessions through loopback.
- Pause on manual Save and wait for any in-flight DQN update before serialization.
- Watch AI lists saved policies across runs and disables incompatible entries.
  Train AI loads the latest browser-saved run as a starting point with fresh
  DQN replay and optimizer state.
- Validate the level, observation, and reward versions before loading. Current
  observation and reward versions are `v2`.

### Implementation boundaries

- Q-learning uses finer distance bins near gaps and reuses states for equivalent
  gap approaches.
- Keep canonical physics and reward logic in pure TypeScript. Phaser renders
  snapshots; it must not define a different collision model.
- Screen components own React state and layout. Controllers coordinate
  gameplay and training. Workers and learners live under
  [the reinforcement learning module](legacy-web/src/modules/reinforcement-learning/).
- English/Burmese coverage remains a product requirement. Some diagnostic strings,
  chart headings, and statistics labels are currently English-only.
- Existing sprite poses are selected from action and time; physically accurate
  grounded/jump/fall animation selection remains a refinement.
