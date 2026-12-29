# Backup — deleted/superseded PROJECT_CONTEXT content

> Snapshot of `PROJECT_CONTEXT.md` (3,045 lines) taken immediately before it
> was restructured into a single current-state document. Everything below
> this header is the verbatim pre-restructure file: dated update records,
> historical product requirements, RL guide, and superseded descriptions
> (e.g. Parallax2D layers, flock 0.21/0.16, songbird frames in game assets)
> that were removed or consolidated during the restructure.
>
> `PROJECT_CONTEXT.md` in this directory is the authoritative current-state
> document. This backup is kept only so no deleted information is lost.

---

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

## Update: 2026-12-29 — full-project audit: loading boot, chapter intro, responsive camera/parallax, current Godot/Python/legacy systems, verification status and discrepancy register

This section was appended on 2026-12-29 **without removing or rewriting any
earlier content**. It records the state of the whole repository at commit
`9654fa5` (HEAD). Where this dated update and older sections differ (scene
structure, flock parenting/scale, songbird asset location, asset counts,
script line counts, HUD buttons, main scene), **this update and the current
code win**; older text below is kept as historical record. Paths in this
section are relative to `zawgyi-rl-platformer/` unless prefixed with the
repository-root marker `/`.

### 0. How this document is organized

| Part | Status |
| --- | --- |
| Sections up to 2026-12-28 (architecture, HUD/flock/songbird, waterfall/terrain cleanup, fall-death) | Preserved verbatim |
| This 2026-12-29 update | Current authoritative description at HEAD `9654fa5` |
| "Preserved browser baseline" below | Historical legacy-web record (React/Phaser/TypeScript); still runnable, still protected |

### 1. Repository map at HEAD

Tracked files: **414** total — 9 at repository root, 405 under
`zawgyi-rl-platformer/`, of which 93 under `legacy-web/`.

| Location | Contents / role |
| --- | --- |
| `/README.md` (34 lines) | Monorepo framing: each top-level game is independent. Its layout tree omits root `Makefile`, `.github/`, `site/` (see discrepancy register §26) |
| `/AGENTS.md` (56 lines) | Repository policy: per-game independence; protect databases/policies/checkpoints/experiments/credentials; docs only when explicitly requested, separate from code; Conventional Commits; no commit/push/rewrite unless asked |
| `/Makefile` (7 lines) | Delegates `help setup run train build pack apk a w` to the game Makefile (`GAME ?= zawgyi-rl-platformer`). `check-godot`/`check-platform` are **not** delegated and fail from the root |
| `/.gitignore` (32 lines) | `.DS_Store`, temp/log/env, `.venv/`, Python caches, `node_modules/`, `dist/`, `.godot/`, signing material (`*.sqlite*`, `*.keystore`, `*.jks`, `*.p12`, `*.pfx`, `*.mobileprovision`, `*.key`, `export_credentials.cfg`), `_site/`, `godot-cache/` |
| `/.vscode/` | `settings.json`: Prettier default for TypeScript/JavaScript/JSON, format-on-save, TS `fixAll/organizeImports/sortMembers`, tab size 2, preview disabled; no GDScript formatter. `extensions.json`: no recommendations |
| `/scripts/` | Empty, untracked leftover directory; invisible to git |
| `/site/` | GitHub Pages landing page: `index.html` (31 lines, emblem, "Play in your browser" → `./zawgyi/`, controls note) + `alchemist-emblem.png` (favicon/emblem) |
| `/.github/workflows/pages.yml` | Web deployment; see §21.4 |
| `AGENTS.md` (game, 78 lines) | Godot owns play + sole simulator; Python owns new training and must never reproduce physics/rewards/encoding; legacy-web preserved/protected; contract, evaluation, best/final/manual, warm-start and verification rules (summarized in §25) |
| `Makefile` (game, 93 lines) | Build tooling; see §21.1 |
| `godot-game/` | Current Godot 4.8 game; 125 source files excluding `.godot/`, `android/`, `*.import`, `*.uid`, `.DS_Store` (34 `.gd`, 2 `.gdshader`, 3 `.tscn`, 2 tracked policy JSON, 78 asset files, `web/shell.html`, `web/icon.png`, `project.godot`, `export_presets.cfg`, `VISUAL_OVERHAUL.md`, `.gitignore`) |
| `godot-game/.godot/` (~66 MB) and `godot-game/android/` (~1.1 GB) | Generated/local only, gitignored; never count as source |
| `ai-training/` | Python training; see §22 |
| `legacy-web/` | Preserved browser baseline; see §23. Local-only bulk (gitignored): `node_modules/` ~627 MB, `dist/` ~19 MB, `.data/` ~3.2 MB including WAL |
| `builds/` | Local exports, gitignored except `builds/.gitignore` (`*` + `!.gitignore`); see §21.3 |
| `raw_assets/` | 50 tracked source/regeneration files; see §18.3 |
| `tools/` | Offline asset processors + Android scripts; see §21.2 and §26 |

### 2. Commit timeline (2026-12-26 → 2026-12-29)

| Date | Commit | Subject / significance |
| --- | --- | --- |
| 2026-12-26 | `947e970` | Godot migration: `legacy-web/` frozen as baseline, `godot-game/` + `ai-training/` become current |
| 2026-12-26 | `7e9ea40`, `85bda31`, `01b57ea` | Makefile targets; Android export/run scripts; Web preset + `make w` |
| 2026-12-26 | `a2b8c3f`, `3405df5` | GitHub Pages deployment; alchemist emblem + custom web shell/icon |
| 2026-12-26 | `b6c49f7`, `b513032`, `05651ed` | Burmese translations, inspector/settings, menu refactor; HUD click-through fix |
| 2026-12-26 | `743260c` | Plot visualization + game testing enhancements |
| 2026-12-26 | `4969ee7`, `04c2dac`, `4bc1628` | Living-forest FX/quality tiers; UI buttons; flock + songbird assets |
| 2026-12-26 | `f8bd9c0` | PROJECT_CONTEXT: HUD redesign, flock, reserved songbird |
| 2026-12-27 | `24f453f`, `7d0810b`, `f5fef35`, `602dd86`, `f725eda` | Terrain rendering iterations → complete-platform sprites; mipmap/filtering; cleanup |
| 2026-12-27 | `6037375` | Dedicated falling-death cinematic + `tools/process_fall_death_assets.py` |
| 2026-12-27 | `c1487f8` | PROJECT_CONTEXT: waterfall fix, asset cleanup, `raw_assets/` reorganization |
| 2026-12-28 | `b1fc764` | Responsive camera controller; device-rotation hints |
| 2026-12-28 | `1b8da8c` | Parallax zoom compensation (first form) |
| 2026-12-28 | `ea89e92` | Forest restructure to CanvasLayers; dynamic parallax scaling; `check_background` test |
| 2026-12-28 | `a7c3e97` | Camera during intro; intro duration tweak |
| 2026-12-28 | `b799086` | Cinematic chapter intro + skip (`chapter_intro.gd`, 444 lines initially) |
| 2026-12-28 | `8201ec9` | Emblem dynamic numeral offset/size (`Fantasy.numeral_offset`) |
| 2026-12-29 | `6ee365b` | Loading scene as main scene; Burmese loading strings; web shell rewrite; fullscreen JS bridge; touch-pad dynamic diameters |
| 2026-12-29 | `9654fa5` | Chapter-intro `entrance` signal + hero walk-in; HUD Restart buttons removed; human restart = full `play(false)` |

### 3. Boot flow and scenes

```mermaid
flowchart TD
    A["Engine boot<br/>project.godot main scene"] --> B["scenes/loading.tscn<br/>Startup → Loading CanvasLayer (layer 20)"]
    B --> C{"Web export?"}
    C -->|Yes| D["loading.gd defers enter_game()<br/>web/shell.html tracks download bytes<br/>dispatches zawgyi-ready"]
    C -->|No| E["ResourceLoader threaded load<br/>of scenes/main.tscn<br/>progress → percent/track"]
    D --> F["change_scene_to_packed(main.tscn)<br/>overlay reparented to tree.root"]
    E --> F
    F --> G["main.gd _ready:<br/>install locales, load user://settings.cfg,<br/>music loop (unless headless), menu()"]
    G --> H["Menu (menu.gd)"]
    H -->|Play Game| I["play(false): Forest instance,<br/>Human HUD, _reset_episode(true)"]
    H -->|Watch AI| J["play(true): Forest instance,<br/>spectator dock, policy select"]
    I --> K{"want_intro?<br/>start ∧ ¬reduced ∧ ¬headless"}
    K -->|Yes| L["ChapterIntro cinematic<br/>no sim steps; hero walk_in via entrance"]
    K -->|No| M["Running episode"]
    L --> M
```

| Scene | Lines | Structure |
| --- | --- | --- |
| `scenes/loading.tscn` | 9 | Root `Startup` (`Node`) → child `Loading` (`CanvasLayer`, layer 20, `scripts/loading.gd`). **Current main scene** (`project.godot:14`, changed by `6ee365b`; previously `main.tscn`) |
| `scenes/main.tscn` | 13 | Root `Himavanta` (`Node2D`, `scripts/main.gd`) → `Music` (`AudioStreamPlayer`, background loop MP3, `volume_db=-12`, loop enabled in code) + empty `UI` (`CanvasLayer` layer 0). Everything else is built in code |
| `scenes/forest.tscn` | 160, 28 ext-resources | See node table below |

`forest.tscn` node tree (current):

| Node | Type / notes |
| --- | --- |
| `DistantBackground` | `CanvasLayer` layer −2, `follow_viewport_enabled=false` → `Sky/Art`, `MountainsFar` (`FlockLayer` empty + `Art`), `MountainsTemple/Art`; textures 2172×724, `centered=false` |
| `MidgroundBackground` | `CanvasLayer` layer −1 → `CanopyMist/Art`, `CanopyTeal/Art`, `ForestNear/Art` + empty `WaterfallLayer` under `ForestNear` |
| `Ambience` | `forest_ambience.gd` (wildlife/FX roots are added under parallax layers, §15–16) |
| `Platforms` | Empty node; terrain sprite holders added by `TerrainRenderer.build` (§17) |
| `Decor` | `platform_decor.gd` — builds sprites then forces `visible=false` (inert, §16) |
| `StoneFx`, `Stone` | `stone_fx.gd`; `AnimatedSprite2D` (frames filled in code) |
| `Zawgyi`, `HeroFx` | Hero `AnimatedSprite2D` (frames filled in code); `hero_fx.gd` |
| `Foreground` | `foreground.gd`, which creates its own `Parallax2D` child also named `Foreground` (ferns) |
| `FoliageFrame` | `Parallax2D`, `z_index=30`, `scroll_scale=(1.15,1)` → `Art`; `forest.gd` duplicates a flipped continuation sprite at runtime. **The only background layer still using engine Parallax2D scrolling** |
| `ParallaxController` | `parallax_controller.gd` (§15) |
| `Camera` | `Camera2D` at (480,270) with `camera_controller.gd` (`ResponsiveCamera`) |
| 15 `AudioStreamPlayer`s | `Pickup`, `VictorySparkle`, `VictoryFanfare`, `Jump`, `Land`, `Footstep`, `Skid`, `Fall`, `Timeout`, `FallingWhistle`, `GapCleared`, `EpisodeStart`, `WaterfallLoop`, `BirdsLoop`, `StoneHumLoop` (streams: §19; note `VictorySparkle`/`VictoryFanfare` have **no stream assigned**) |

### 4. `project.godot` (35 lines)

Only `[application]`, `[display]`, `[rendering]` sections exist.

| Setting | Value |
| --- | --- |
| `config/name` | `Zawgyi: Quest for the Philosopher's Stone` |
| `run/main_scene` | `res://scenes/loading.tscn` |
| `config/features` | `PackedStringArray("4.8", "GL Compatibility")` |
| Boot splash | bg `Color(0.0471,0.1294,0.1059,1)`; image `assets/objects/philosopher-stone.png` but `show_image=false` |
| `config/icon` | `res://assets/branding/alchemist-emblem.png` |
| Display | viewport 960×540; stretch `canvas_items`; aspect `expand`; `handheld/orientation=4` (sensor-landscape). Runtime also forces `content_scale_aspect=EXPAND` in `menu()`/`play()` |
| Rendering | `gl_compatibility` desktop **and** mobile; `default_texture_filter=0` (nearest); `import_etc2_astc=true`; default clear color `Color(0.5701,0.5922,0.4966,1)` |

There is **no `[autoload]`, no `[input]`, no `[internationalization]` section**.
Input actions are created at runtime in `controls.gd._init()`; localization is
installed in code by `locales.gd.install()` (idempotent static flag), called
from both `loading.gd._ready()` and `main.gd._ready()`.

### 5. Simulator (sole current simulator): `scripts/environment.gd` (144 lines)

Deterministic, explicitly stepped `RefCounted` environment. No rendering,
camera or UI. Python never reproduces it; training drives it through the
headless bridge (§22).

| Constant | Value |
| --- | --- |
| `WIDTH / HEIGHT / FLOOR_Y / SPAWN / GOAL` | 1550 / 540 / 420 / 80 / 1470 |
| `GROUND` | `[[0,280],[345,650],[715,1050],[1125,1550]]` (gaps 280–345, 650–715, 1050–1125) |
| `DT` | 1/60 (fixed step in Human Play, Watch AI, training and bridge) |
| `SPEED / GRAVITY / JUMP` | 180 px/s horizontal; 900 px/s²; `vy=-390` only from grounded |
| `LIMIT` | 1200 steps — **AI/training timeout only** (`timed` flag; Human Play sets `env.timed=false`, untimed) |
| `GAP_SCALE / VERTICAL_SCALE` | 300 / 450 (observation normalization) |
| Actions (IDs 0–5) | Idle, Left, Right, Jump, Jump left, Jump right |

Step order: derive `vx` from action; jump takeoff or gravity; clamp x to
[0,1550]; land only when falling, crossing y=420 from above, inside a ground
segment. Termination priority: grounded goal (`x ≥ 1470`) → fall (`y > 590`)
→ timeout (`timed and steps ≥ 1200`).

Reward (v2): per step `−0.01 + 0.05·Δx` (signed) `+ 0.02·new-furthest`
(only when grounded before **and** after; cannot be farmed by revisiting)
`− 0.5` on jump takeoff (once) `+ 4` per newly crossed gap (grounded at or
beyond next segment start + 8 px); terminal `+100` Goal / `−40` otherwise.

Observation v2 — 8 ordered features (`snapshot().obs`):

| # | Feature | Computation |
| --- | --- | --- |
| 0 | `x` | x / 1550 |
| 1 | `gapDistance` | distance to next gap edge / 300, clamped (negative when airborne past the near edge) |
| 2 | `gapWidth` | next gap width / 100 |
| 3 | `height` | (420 − y) / 220, clamped |
| 4 | `vx` | vx / 180 |
| 5 | `vy` | vy / 450, clamped |
| 6 | `grounded` | 1 or 0 |
| 7 | `goalDistance` | max(0, (1470 − x) / 1550) |

Q-learning state key (`Sim.key(obs)`): `near:<d/10>|…` when |gap distance|
≤ 120 px, else `far:<d/50>`; then width bucket (×3 floor), height bucket
((h+1)×4 floor), vertical-velocity bucket ((vy+1)×4 floor), grounded flag.
Keys are opaque strings to Python (`snapshot().key`).

### 6. Policy deployment contract

JSON schema 1. `Sim.CONTRACT` is the handshake first line of the bridge and
the exact object every policy must carry:

```json
{"schema":1,"simulation":"explicit-1","level":"himavanta-01","observation":"v2",
 "reward":"v2","mapping":"v1",
 "actions":["Idle","Left","Right","Jump","Jump left","Jump right"],
 "features":["x","gapDistance","gapWidth","height","vx","vy","grounded","goalDistance"]}
```

| Aspect | Rule (`policy.gd`, 108 lines; `catalog.gd`, 53 lines) |
| --- | --- |
| Size limit | `read()` rejects files > 16 MiB (`MAX_BYTES=16777216`) / unreadable |
| Contract | Must equal `Sim.CONTRACT` field-by-field, else `"Incompatible version"` (schema numeric) |
| Metadata | Strings `name,id,run,agent,created,kind` non-empty; `algorithm` string; optional numerics `episodes,steps,seed,seconds` finite ≥ 0 |
| Kinds | `kind ∈ {best, manual, final}`; `best` requires a successful evaluation; `best`/`evaluation` if present need bool `success` + numeric `steps,reward` |
| Q-learning | `table` keys match `near:-?(0..12)` or `far:(2..6)` prefix with width 0–3, height 0–8, vy 0–8, grounded 0/1; each row exactly 6 finite numbers, abs ≤ 1e30 |
| DQN | `network="8x64:relu,64x64:relu,64x6:linear,input-major"`; `weights` = 6 alternating matrix/bias tensors with dims [8,64,64,6]; ReLU/ReLU/linear; input-major |
| Inference | Read-only greedy. Q: unseen key → empty values → action 0 (Idle). DQN: input-major matvec. Argmax = first-index tie (`values.find(values.max())`). No learning, ever, in the game |
| Catalog | Scans `res://policies` then `user://policies` for `*.json`. `entries[0]` is the Random baseline (empty dict). Invalid files are kept as `{}` + translated issue string (disabled). `preferred` = imported file else first successful `best`. `store_data()` validates, writes SHA-256-named JSON to `user://policies/` |

Bundled tracked policies (the only two tracked `policies/*.json`; others gitignored, `!policies/q.json` / `!policies/dqn.json` exceptions):

| File | Size | Identity | Recorded evaluation |
| --- | --- | --- | --- |
| `policies/q.json` | 95,766 B | `Legacy AI-1 · run-b9772609…`, kind `best`, created 2026-11-22, `episodes=3400`, `steps=null`, `seed=null` | success, **500 steps**, reward 195.5 (`evaluation == best`) |
| `policies/dqn.json` | 109,252 B | `Legacy AI-1 · run-a4691274…`, kind `best`, `episodes=1000`, `steps=760893`, `seed=null` | success, **466 steps**, reward 190.18, furthestX 1472 |

Both are legacy-trained conversions (§22.6); they reproduce under the Godot
simulator and are asserted exactly by `tests/game.gd` playback (§24).

### 7. Application shell: `scripts/main.gd` (1605 lines)

Owns menu, Human Play, Watch AI, inspector, pause/settings dialogs, policy
import, HUD wiring, chapter intro, episode resets. Builds UI in code over
`scenes/main.tscn`/`fantasy.gd` helpers. Key behaviours:

- **Settings** (`user://settings.cfg`, section `game`): `language` (en),
  `reduced` (false), `music` (true), `volume` (1.0), `effects` (1.0),
  `touch` (mobile-detected default), `speed` (1), `effects_quality`
  ("Medium"). Language/reduced changes additionally sync to the web shell
  via JS `zawgyiDisplayPreferences(locale, reduced)`.
- **Human Play** (`play(false)`): top-left level banner (emblem, `LEVEL 01`
  kicker 11pt, `Himavanta Forest` 22pt, 150px divider, soft backdrop),
  top-centre journey track (`clampf(hud.x·0.22,168,248)`), **only a Pause
  button top-right** (the HUD Restart button was removed by `9654fa5`),
  bottom-centre notice hint, touch pads. Restart paths that remain: `R`
  key (`restart` action), pause-menu "Restart" button, result-dialog
  "Try again"/"Play again" button. **Human restart is a full `play(false)`**
  (new screen + chapter intro). Focus-out suspends and auto-pauses;
  focus-in resumes audio.
- **Watch AI** (`play(true)`): spectator dock (no Restart button since
  `9654fa5`): progress/steps/reward/action readouts, toggle button
  (Start/Pause), speed button cycling 1×→2×→4×→1× (persisted), Details
  button. Inspector tabs **Decision / History / Details** (Decision = last
  pre-action observation + actual action values, "unavailable" for random
  or unseen states; History = saved config, exploration rate, recent
  rewards, evaluations; Details = identity/metrics). Dashboard updates are
  throttled (terminal or ≥12 steps since last refresh). **Watch restart
  keeps the selected policy** (`restart()` → `_reset_episode(true)`) instead
  of reloading the catalog default. `select()` (policy change) uses
  `_reset_episode(false)` — no chapter intro.
- **Chapter intro gating**: `_reset_episode(start)` computes
  `want_intro = start and not reduced and not headless`; therefore the
  cinematic plays on Human Play entry, on Human restart (via `play(false)`),
  and on Watch AI **restart** (`_reset_episode(true)`), but not on policy
  select, menu, reduced-motion or headless runs. No simulation steps run
  while `not intro_done` in either mode (§11).
- **Dialogs**: modal dim `030e0b99`, ornamented frame, scrollable body +
  footer; height fractions 0.85 Policies / 0.80 default / 0.65–0.68
  Paused/Result; `_back()` is a dialog state machine (including
  Details→Result inspector reparenting in `_final_details`).
  `check_dialog` in tests asserts the frame fits and footer is outside scroll.
- **Policy import**: native `FileDialog`, web hidden
  `<input type=file accept=.json>` + FileReader (16 MiB check), or Paste
  JSON (`TextEdit`, 195px). `_import_text` validates/stores/rescans/selects
  preferred; errors surface as a dialog. Games never need network/DB/Python.
- **Pause**: blocked during intro and when terminal; pause menu first
  cancels a running intro. Pause freezes the `ResponsiveCamera`
  (`set_camera_frozen(true)`).
- **Rotate hint**: created only on native mobile (`OS.has_feature("mobile")`
  and not web) by `_clear_screen()`; padded dim (z_index 100), phone icon
  with a 0.55s rotate tween loop (disabled under reduced motion), shown
  whenever portrait. Web portrait is handled by `web/shell.html` instead.
- **Lifecycle cleanup**: `_exit_tree()` stops music + all forest audio;
  `_clear_screen()` cancels intro, disconnects web callbacks, stops/frees
  the forest. HUD root is `MOUSE_FILTER_IGNORE` so Pause (and pads)
  stay reachable; decorative HUD children also ignore mouse.

### 8. Menu system (`menu.gd` 231, `menu_button.gd` 123, `menu_forest.gd` 179, `menu_magic.gd` 165, `menu_type.gd` 48 + 2 shaders)

| File | Role |
| --- | --- |
| `menu.gd` | Landing screen: emblem (aura pulse, float 3.3px/5.2s, 4 orbiting sparks), `ZAWGYI` title (Cinzel 53 / Myanmar 40, gold-sheen shader sweep ~every 7.4s), lotus ornament, subtitle, Play/Watch buttons (appear 0.55/0.65s), top-right Music/Language/Settings utility buttons (≥56 physical px targets, scale-clamped 64–110), hover/focus tracking (default focus = Play) |
| `menu_button.gd` | Illustrated `Choice` buttons: `MenuMagic` carrier, light/highlight tween, utility square-fit, red tint when music off |
| `menu_forest.gd` | Backdrop: `menu-background-1920x1080.png` cover-fit in 960×540 design space + `menu_light.gdshader` overlay (stone glow, sun shafts, valley mist); motes (fireflies 20, dust 16, leaves 4, embers 10) |
| `menu_magic.gd` | Per-button aura/wings/motes/sweep carrier; PLAY period 4.8s, WATCH 5.6s |
| `menu_type.gd` | Custom-shaped text: measures glyph-contour ink rect so Burmese combining marks centre correctly |
| `menu_gold.gdshader` (15 lines) / `menu_light.gdshader` (30) | Gold sweep band (glyph-local) / backdrop light overlay |

### 9. HUD / fantasy UI (`scripts/fantasy.gd`, 755 lines) — presentation only

Palette: GOLD `#e8c987`, IVORY `#f2e5cc`, MUTED `#bdb69d`, DARK `0c211bfa`,
FOREST `17332aed`, EDGE `#b58c46`, HUD golds `#F5E8C8/#D6B875/#FFF0B3`,
`#8D8058`, `#142C27`, `#081B16`, `#FFF5D6`; `GAP=8`, `QUICK=0.11`,
`FADE=0.22`, `SAFE_MARGIN=(14,10)`. Default theme font is the bundled
Myanmar font (the Noto Myanmar font file `Myanmar.ttf`, OFL-licensed);
`display_font()` uses Cinzel for Latin and Myanmar for Burmese via
`FontVariation` weight axis. Safe-area handling maps web CSS insets
(`zawgyiSafeInsets()`) or `DisplayServer.get_display_safe_area()`.

| Component | Behaviour |
| --- | --- |
| `LevelEmblem` (44px) | Breathing diamond emblem, vertex ticks, numeral `"01"` at `NUMBER_SIZE=15`, drawn at `centre + number_offset` in `#FFF0B3` |
| `level_backdrop()` | 256×64 radial-gradient soft plate (`#142C27` α0.55→0) behind the banner; positioned at viewport origin with banner+96×56 size |
| `OrnamentalDivider` | 120×9 minimum (150px in Human HUD); reveal + shimmer tweens |
| `JourneyTrack` | Slim gold track, milestone thresholds 0.25/0.50/0.75 with crossing pulses, luminous diamond marker, Philosopher's Stone destination (AtlasTexture region (0,210,249,272)), centred percentage; `set_target(frac,duration)` tweened 0.25s Human / 0.08s Watch 1× / snapped at ≥2×; idle breathe/shimmer (static under reduced motion); resets on episode restart |
| `numeral_offset(font,text,points)` (added `8201ec9`) | Static helper: shapes text via `TextLine`, walks glyph contours accumulating pen advance, returns `−(bbox centre)` for optical centring (fallback: `−width/2,(ascent−descent)/2`). Used by `level_emblem()` and chapter-intro emblem with dynamic size |

### 10. Input (`controls.gd` 53, `touch_pad.gd` 221)

Runtime InputMap actions: `move_left` [A,←], `move_right` [D,→],
`leap` [W,↑,Space], `pause_game` [P,Esc], `restart` [R]. `controls.action()`
returns Sim action IDs directly (direction 0/1/2 + 3 if leap). Touch: pads
tracked by screen-touch index against pad rects (hit rect = diameter+12,
visuals centred on the disc); released touches always clear pads; fresh
touch press vibrates handheld 28ms unless reduced motion. Discs: left/right
102px, leap 126px visible — scaled by `clamp(pads.h/540,1,1.35)` via
`set_diameters()` on resize (dynamic diameters from `6ee365b`); leap disc
bottom-right with breathe glow, activation ripple + 4 particles on fresh
press only. `S` has no assignment.

### 11. Cinematic chapter intro (`chapter_intro.gd` 447; `main.gd` §7; `forest.gd` walk-in)

Presentation-only full-rect overlay. **Never advances the simulator** —
`_physics_process` returns early while `not intro_done`. Signals:
`finished`, `entrance(progress)`. Colours: ivory `#f5ebd5`, antique gold
`#d9bc80`, letterbox bar `Color("020806",0.96)`. `BASE_DURATION=4.2s`.

| Inner class | Draws |
| --- | --- |
| `Emblem` | Triple-halo diamond, inner diamond, vertex ticks, sweep shimmer, numeral centred via `Fantasy.numeral_offset` (size `clamp((emblem_px·0.5−3)·0.78,12,28)`, emblem 52–92px) |
| `Divider` | Centre-expanding 22-segment line per side, tip diamonds, centre diamond |
| `Particles` | 26 seeded points (RNG seed 20261228), drift up, twinkle |

Timeline (`_begin_timeline`, sine ease-in-out, parallel):

| Time | Event |
| --- | --- |
| 0.00–0.45s | Dim α→0.38, letterbox bars reveal (bar height 4.5% of viewport height) |
| 0.00–0.65s | Radial vignette (256² gradient 0→0.1→0.42) fades in |
| 0.20s | Emblem fade+scale 0.88→1 (0.4/0.5s); sweep at 0.55s |
| 0.45s | `CHAPTER I` label fades in (spacing 0 for Burmese) |
| 0.55s | Skip hint visible; `VictorySparkle` chime scheduled by host at 0.45s |
| 0.60s | Title `Himavanta Forest` (46pt·scale, clamped 26–54) fades in |
| 0.65s | Golden particles α→0.7 |
| 0.90s | Divider reveal (0.4s) |
| 1.15s | Subtitle `The beginning of an ancient journey` fades in |
| 1.60–3.65s | **`entrance` emitted linearly 0→1** over `4.2−1.6−0.55=2.05s` → `forest.walk_in` |
| 3.65–4.20s | Fade-out 0.55s → `finished` |

Host wiring (`main.gd._begin_intro`): numeral `"၁"` (my) / `"I"` (en);
`entrance.connect(forest.walk_in)`; music dipped −7dB (0.35s, restored over
0.45s at finish); HUD hidden then faded in 0.45s; `_begin_level_enter()`
fade/slide; deferred notice hint. Skip: any non-echo key press, screen-touch
press or left mouse press (`matches_skip`); host **swallows the held input
until release** (`_input_hold/_hold_index/_hold_key`, checked against
touches + physical A/D/←/→/W/↑/Space) so the skip press cannot move/jump.
`skip()` kills the tween, emits `entrance(1.0)`, 0.28s fade. `cancel()` is
instant teardown **without** emitting `finished` (used by resets/leaving).
Reduced motion: static show (dim 0.16, bars+vignette 0.5) + 0.5s → finish.

Hero walk-in (`forest.walk_in(progress)`, `9654fa5`): camera frozen
(`set_camera_frozen(true)` in `set_intro_active`); hero starts at the
visible left edge minus half the walk-frame width and walks to the spawn x
braking over the final fifth — `distance = p if p<0.8 else 0.9−2.5(1−p)²`,
normalised by 0.9; plays `walk` while 0<p<1 else `idle`; footstep SFX on
walk frames 1 and 3 at `effects_db−12` (via `align_feet`, bypassing the
usual `_can_play` gate); `hero_fx.present(...)` each update. On intro end:
frame 1.0/idle, footsteps stopped, camera unfrozen.

### 12. Forest presentation (`forest.gd` 597) and hero animation

`render(env)` reads simulator snapshots only. Sprite frames are built in
code from atlases: stone 9 frames @8fps (custom EDGES
[0,249,497,743,989,1238,1478,1715,1950,2172], region y210 h272); hero idle
2@2fps, walk 4@0.14s, rise/fall 1@6fps, win 8 non-loop @6fps (victory
sheet), lose 8 non-loop @8fps (defeat sheet), fall-death row (§13).
Normal pose: scale 82/444, offset (0,−196), `flip_h = vx<0`. Win pose:
scale 82/362, offset (60,−156), victory zoom (§14), one-time celebration
(stone ring + hero burst/ring + Pickup/Sparkle/Fanfare). Lose pose scale
82/512; `FEET=[476,477,478,478,450,441,439,440]` supplies lose offsets.
Stone at GOAL, base_y 403, scale 36/272, bob ±3px @1.4 rad/s unless reduced.

Transition-only feedback (fires only on real step edges, gated by
`_can_play()` = not headless ∧ speed==1 ∧ not intro): run-start dust burst,
skid on vx sign flip, land burst+squash+shake when previous vy>300, jump
burst+ring, gap-cleared chime, footstep every 14 grounded steps, falling
whistle (≥10 airborne steps ∧ vy>20, once), episode-start on first step.
Ambient loops set volume by proximity (§19).

### 13. Falling-death cinematic (unchanged since 2026-12-28; recap)

Presentation-only, for `reason=="Fall"` only; simulator terminates at the
same step. Ground-collapse/`lose` staging is not used. Total 0.9s, driven by
`forest._process`: phase A 0–0.2s intro frames 01–02 (10fps, no loop);
phase B 0.2–0.5s loop frames 03–06, body tilt ramps to 8°, golden
`FallDeathTrail` CPUParticles2D only here, decaying camera-offset shake
0–0.45s (background never faded); phase C 0.5–0.7s hero fade, trail off,
hero hidden; phase D 0.7–0.9s staging. Assets:
`raw_assets/zawgyi-fall-death-spritesheet.png` →
`tools/process_fall_death_assets.py` → `assets/characters/zawgyi/fall_death.png`
(6 cells, 387×444). Sounds at sequence start: `FallingWhistle` + `Fall`;
`VictorySparkle` chime at ~0.6s during the fade (but see §19 stream warning).
Skipped entirely at playback speed ≠1 or under reduced motion.
`main.gd` defers the result dialog until `fall_death_in_progress()` is
false; `_reset_episode` calls `forest.cancel_fall_death()`.

### 14. Responsive camera (`camera_controller.gd` 203, class `ResponsiveCamera`)

Presentation-only; `forest.gd` feeds targets via `set_follow_target` and
the camera smooths in its own `_process`. It replaced the old fixed
`camera.zoom = vp.y/HEIGHT` + manual look-ahead in `forest.gd`.

| Constant | Value |
| --- | --- |
| `HERO_HEIGHT_WORLD` | 82 px (target hero height fraction, by aspect/touch) |
| Position / look / zoom smoothing | 7.0 / 4.5 / 9.0 (exponential `1−exp(−kΔ)`) |
| `LOOK_AHEAD_FRACTION` | 0.125 of visible width (only while moving, never under reduced motion) |
| Dead zones | X 0.10, Y 0.175 (of visible size) |
| `GROUND_SCREEN_FRACTION` | 0.78 (ground anchor refreshed only while grounded) |
| Victory zoom | ×1.12 over 0.9s smoothstep; cancelled by reduced-motion/snap |
| `MIN_VISIBLE_WIDTH` | 460 px |

Hero height ratio by viewport aspect (`hero_height_ratio_for`): aspect<0.9
→ 0.25; touch/mobile: ≥2.3→0.25, ≤1.45→0.24, else 0.275; desktop:
≤1.45→0.24, else 0.22. `visible_height = clamp(82/ratio, min 460/aspect,
max Sim.HEIGHT)`; zoom = `vp.y/visible_height`. Because stretch is
`canvas_items+expand`, zoom derives directly from the effective viewport
(no double scaling). Camera limits 0,0–1550,540; position clamped to world
(centred when the view covers the whole world). Playback speed scales
smoothing delta. API: `set_follow_target`, `set_frozen`, `set_reduced_motion`,
`reset_smoothing_state`, `begin/cancel_victory_zoom`, `refresh_zoom_target`,
`visible_size`, `viewport_params`. `forest.gd` snaps on episode start,
`_fog_reset`, and intro activation.

```mermaid
flowchart LR
    E["Sim snapshot<br/>x, y, vx, grounded"] --> F["forest.render()<br/>set_follow_target(…, snap)"]
    F --> C["ResponsiveCamera._process<br/>zoom target → smooth zoom<br/>look-ahead + dead zones → smooth position"]
    C --> P["ParallaxController._apply()<br/>runs after camera (process_priority+1)"]
```

### 15. Parallax system (`parallax_controller.gd` 64) — supersedes the Parallax2D description above

Since `ea89e92` the six backdrop sheets live on two independent
`CanvasLayer`s (`DistantBackground` layer −2, `MidgroundBackground` layer
−1, both `follow_viewport_enabled=false`) and are positioned **in code** by
`ParallaxController` — not by engine `Parallax2D.scroll_scale`. (The
2026-12-26 section's Parallax2D table is therefore historical.) Only
`FoliageFrame` (foreground) and `foreground.gd` ferns still use Parallax2D.

Each layer's travel is `Vector3(x-travel, y-travel, zoom-influence)`:

| Layer (CanvasLayer) | x | y | zoom influence |
| --- | --- | ---: | ---: |
| `DistantBackground/Sky` | 0.05 | 0.00 | 0.00 |
| `DistantBackground/MountainsFar` | 0.15 | 0.00 | 0.00 |
| `DistantBackground/MountainsTemple` | 0.30 | 0.05 | 0.00 |
| `MidgroundBackground/CanopyMist` | 0.50 | 0.10 | 0.10 |
| `MidgroundBackground/CanopyTeal` | 0.65 | 0.15 | 0.20 |
| `MidgroundBackground/ForestNear` | 0.78 | 0.30 | 0.40 |

Per frame (`_apply`, also on `size_changed`; runs after the camera via
`process_priority = camera.process_priority + 1`): each sheet's `Art` is
scaled to `Sim.HEIGHT/tex_height` at ready (single sheet, **no sideways
copies** — contrast `VISUAL_OVERHAUL.md` §26.5). Then
`base = vp.y/540`; `lens = zoom.x/base` (removes the expand-height factor);
`factor = max(vp.x/sheet_width, base·lerp(1,lens,zoom_influence))`;
origin x clamped by the horizontal margin, y from camera centre, plus an
`extra_height·0.7` vertical registration term so the lower canopy stays
registered as the lens changes. Sky/peaks have no vertical travel or zoom
influence — their canvas scale is invariant to camera zoom, which
`tests/game.gd:check_background` asserts (§24).

**Parenting rule (depth lesson, still in force):** effects that belong to a
layer must be parented into that layer's sheet node — the flock under
`DistantBackground/MountainsFar/FlockLayer`, waterfalls under
`MidgroundBackground/ForestNear/WaterfallLayer`. Current code looks these
up by the full CanvasLayer path with **no Ambience fallback** (the
2026-12-26 "falls back to Ambience" note is superseded); if the nodes are
absent the flocks/waterfalls simply are not built there. The scene nodes
exist, and `check_background` asserts `FlockLayer/Flock0` and
`WaterfallLayer/Waterfall0` are created.

### 16. Living-forest ambience and FX (presentation only, own RNGs)

| File | Lines | Role |
| --- | --- | --- |
| `fx_config.gd` | 56 | Quality tiers LOW0/MEDIUM1/HIGH2 (default Medium, `user://settings.cfg` key `effects_quality`); seeded RNG `0x5EED+20261226`; knobs: ambient particles [10,26,44], petals [4,10,16], mist layers [1,3,4], rays/wildlife/decor on at ≥MEDIUM, hero particles [6,12,20], particle scale [0.7,1.0,1.25], glow α [0.4,0.7,1.0], wind 14 |
| `fx_textures.gd` | 115 | Cached procedural textures: soft disc/glow 64², 6² spark, 256×64 mist puff, 10×7 petal, 96² frond sprig, `glow_sprite()` |
| `forest_ambience.gd` | 418 | Fireflies 44 gold (7s) + 18 pale-green low (9s); petals 16/leaves 12 drift; 4 mist bands (y 300/372/452/508) wrapping; 5 sun-ray holders @18°; 4 cloud wisps parented to `Sky`; butterflies ×2; distant flocks (§18); waterfalls (§15). Own RNG seed `0xA17B+77`. `fx_zoom_inverse()=1/camera.zoom` counter-scales world-space particle sizes so sparkles keep design size at any responsive zoom. Waterfalls and clouds are **not** hidden by tier/reduced (waterfall roots forced visible in `apply_quality`); rays/wildlife require tier ≥ MEDIUM ∧ ¬reduced; reduced motion cuts counts to ×0.35 and mist to band 0 |
| `hero_fx.gd` | 190 | Pools: staff glow+sparks at tip, run dust 14, burst 20, magic burst 18, trail 16, ring pulse 0.7s, squash 0.16s. Budgets scale with tier particles, ×0.4 reduced, and 1/playback-speed |
| `stone_fx.gd` | 73 | Stone halo (120px pulsing), orbit sparks [6,14,22], celebrate ring 0.5→3.2× over 0.9s |
| `foreground.gd` | 44 | Parallax2D 1.12, z20 fern silhouettes (`fern-fronds.png`, tops ≤~y482, tint `#274A3C` α0.4–0.6); hidden under reduced motion |
| `platform_decor.gd` | 123 | **Disabled**: builds grass/moss/vine/mushroom sprites from `Sim.GROUND` in `_ready`, then `visible=false`, hides all children, and `apply_quality()` always sets `visible=false`. Its assets (`grass-flowers/moss-garden/vines-*.png`) ship but render nothing. Do not re-enable without intent |

Waterfalls: `FALLS=[(148,378),(1290,278)]` (measured on `forest-near.png`
at 1550×540). Roots are placed at `x·3·540/1550 ≈ ×1.045` because the
parent sheet is scaled; 22 streak particles (0.55s, downward 90–140), base
mist at y+62, 8 splash sparks at y+64. `forest.gd` `FALLS_X=[148.0,1290.0]`
drives proximity audio (§19). This supersedes both the pre-2026-12-27
level-space coordinates and the `VISUAL_OVERHAUL.md` coordinates.

### 17. Terrain: complete-platform rendering (`scripts/terrain/`)

- **`terrain_renderer.gd` (124, ACTIVE)** — `TerrainRenderer.build(parent,…)`
  creates exactly **one primary `Sprite2D` per `Sim.GROUND` segment** (4)
  from `assets/terrain/platforms/platform-01…04-*.png` (1050×960, 1088×913,
  1130×864, 1275×768 RGBA). Measured source anchors (px): P1 L18/R1033/Y209;
  P2 L19/R1069/Y147; P3 L10/R1120/Y120; P4 L7/R1267/Y171. Holder at
  `(x0−L·s, FLOOR_Y−Y·s)`, `z_index=2`, `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`.
  No tiles/foundations/edges/vegetation underlay. Debug drawing (red floor,
  cyan bounds, yellow anchors) only in editor or `ZAWGYI_TERRAIN_DEBUG=1`.
  `apply_quality()` is a deliberate no-op (call compatibility with `forest.gd`).
- **`terrain_segment.gd` (65), `terrain_theme.gd` (14), `terrain_decor.gd`
  (87) — RETIRED**, headers state "kept on disk for reference/recovery; not
  preloaded or built at runtime. Do not re-enable modular assembly."
  `terrain_segment.gd` references `grass-platform.png` and
  `assets/terrain/cliffs/foundations/foundation-%d.png`, neither of which
  exists under `godot-game/assets/` any more (moved to
  `raw_assets/terrain/unused/`); re-enabling it would break. Minor stale
  comments survive in `terrain_renderer.gd` (cites `assets/terrain/platform-0*.png`;
  says "camera Y is fixed at 270" — superseded by §14).

Verified alignment (`tests/terrain_check.gd`, run 2026-12-29 — §24):

| Platform | Texture | Scale | Left | Right | Surface line | Bottom | Depth |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| P1 forest entrance | 1050×960 | 0.2759 | 0 | 280 | 420 | 627 | 207 |
| P2 rocky trail | 1088×913 | 0.2905 | 345 | 650 | 420 | 643 | 223 |
| P3 root sanctuary | 1130×864 | 0.3018 | 715 | 1050 | 420 | 645 | 225 |
| P4 alchemist sanctuary | 1275×768 | 0.3373 | 1125 | 1550 | 420 | 621 | 201 |

### 18. Creatures, songbird correction, and `raw_assets/`

#### 18.1 Distant flock (current values supersede 2026-12-26)

Two flocks parented under `DistantBackground/MountainsFar/FlockLayer`,
`AnimatedSprite2D` "fly" at 6fps looping over
`assets/creatures/flock-frame-0..3.png` (485×152, white background keyed by
darkness, union-cropped so flap phases stay registered). **Current scales
are 0.16 / 0.12** (about 78px / 58px wide at source size) with alpha
1.0 / 0.88 — *not* the 0.21/0.16 recorded on 2026-12-26; the mid-teal
treatment (roughly 82–85% of source colour, alpha ramp to 55) was retained
when the smaller size was applied on 2026-12-28. Drift 14–20px/s rightward
with bobbing, y clamped 60–170, wrap across the layer. Gated by
`wildlife_on(tier) and not reduced`; reduced motion pauses flapping. The
owner accepted the earlier, larger treatment ("nice. it is okay now");
whether the 2026-12-28 reduction to 0.16/0.12 was re-accepted visually is
**unverified** — see the manual checklist (§28).

#### 18.2 Reserved songbird — corrected location

The teal-gold songbird remains a **reserved future story character, never
spawned as ambient wildlife** (decision unchanged). **Correction:** the
extracted frames do **not** exist in the game any more. Current reality:

| Location | Files |
| --- | --- |
| `godot-game/assets/creatures/` | only `flock-frame-0..3.png` |
| `raw_assets/creatures/` | `songbird-frame-0..3.png` (512×512), `songbird-flight-sequence.png`, `teal-gold-songbird-flight.png` (byte-identical duplicate), `songbird-flap-animation.png`, plus flock source sheets `flock-flight-sequence.png` / `flock-teal-flight-sequence.png` (also byte-identical duplicates) |

Extraction notes (historical, still valid): the flight-sequence sheet was
premultiplied against black and was correctly extracted by
un-premultiplying alpha (a naive black-key attempt produced yellow spill
and was discarded). One stale code comment in `forest_ambience.gd:17–18`
still cites the old `assets/creatures/songbird-frame-*.png` path;
no code preloads any songbird asset (grep-clean). Do not re-add it as
ambient wildlife; use it only when a story/NPC role is designed.

#### 18.3 `raw_assets/` inventory (50 tracked files, kebab-case)

| Subdirectory | Count | Contents |
| --- | ---: | --- |
| `audio/` | 1 | Unused `zawgyi_fall.m4a` (superseded by `.mp3`) |
| `backgrounds/` | 1 | Retired flattened `himavanta-forest.png` |
| `creatures/` | 9 | §18.2 |
| `foliage/` | 4 | `fern-fronds.webp`, `forest-grass-flowers.webp`, `hanging-vines.webp`, `moss-garden.webp` |
| `terrain/` | 34 | Source sheets (`himavanta-forest-asset-sheet.png`, `ledge-cliffside.png`, `meadow-terrain-strip.png`, `mossy-rocky-cliff-tile.png`), `platforms/platform-01..04-*.png`, and `unused/` (26 retired sprites preserving original subfolder layout: atmosphere, cliffs+foundations, grass-platform, hanging-vines, roots, structures, surfaces, vegetation) |
| (root) | 1 | `zawgyi-fall-death-spritesheet.png` |

### 19. Audio inventory and the victory-stream discrepancy

16 MP3s under `assets/audio/` (1 music loop 40s at −12dB base + 15 effects).
Forest SFX are gated by `_can_play()` (silent when headless, at Watch speed
≠1, or during the chapter intro — except intro walk footsteps, §11).
Proximity loops (volumes set per frame in `forest.gd`):

| Loop | Behaviour |
| --- | --- |
| `zawgyi_birds_loop.mp3` (16s) | Constant −24dB + effects volume |
| `zawgyi_waterfall_loop.mp3` (12s) | −30dB→−10dB within 420px of falls x=148/1290 |
| `zawgyi_stone_hum_loop.mp3` (8s) | −30dB→−12dB within 260px of the goal |

Effects: pickup 2.15s, episode_start 0.6s, jump 0.4s, land 0.3s, footstep
0.15s, skid 0.3s, fall 1.34s, falling_whistle 0.8s, gap_cleared 0.5s,
timeout ~1.45s, victory_magic_sparkle 3.15s, victory_fanfare 6.1s.

> ⚠️ **Likely bug (verified by inspection, not by listening):**
> `VictorySparkle` and `VictoryFanfare` players in `forest.tscn` have **no
> `stream` assigned**, and no script loads `zawgyi_victory_magic_sparkle.mp3`
> or `zawgyi_victory_fanfare.mp3`. Code nevertheless plays them: victory
> celebration (`forest.gd:529–530`), fall-death chime (`forest.gd:460`),
> chapter-intro chime (`main.gd:_play_chime`). As-is these three plays are
> almost certainly silent. Fix = assign streams in the scene or in code.
> Recorded here; not fixed by this documentation-only change.

### 20. Localization and fonts

- `scripts/locales.gd` (157 lines): static `MY` dictionary with **139
  EN→Burmese entries**; `install()` creates one `Translation` (locale `my`)
  and is idempotent. English is the source text itself (no `.po`/`.csv`
  files, no `[internationalization]` section). Keys include chapter-intro
  strings (`CHAPTER I`, `The beginning of an ancient journey`,
  `Press any key or tap to skip`), loading strings (`ZAWGYI`,
  `Entering Himavanta Forest…`, `Unable to load Zawgyi.`), effects-quality
  labels, rotate-hint strings, HUD/journey labels, policy/error strings.
- Fonts: `Cinzel.ttf` (Latin display, OFL), `Cormorant.ttf` (serif/italic,
  OFL), `Myanmar.ttf` — the **Noto Myanmar** font file (OFL text in
  `assets/fonts/OFL.txt`: "Copyright 2022 The Noto Project Authors"), which
  is why older sections call it "Noto Sans Myanmar". Licenses are kept and
  `assets/fonts/OFL.txt` is in every export preset's `include_filter`.
- The web shell (`web/shell.html`, 556 lines) mirrors the loading screen in
  HTML/CSS (stone splash from the sprite sheet, progress bar/percent,
  rotate hint, `:lang(my)` rules, safe-area insets) and exposes the JS API
  the game calls: `zawgyiSafeInsets()`, `zawgyiDisplayPreferences(locale,reduced)`,
  `zawgyiCanFullscreen()`, `zawgyiFullscreenActive()`, `zawgyiSetFullscreen(bool)`;
  events `zawgyi-ready` (dispatched by `loading.gd` on web) and
  `zawgyi-fullscreen` (settings switch listens and cleans up on tree exit).

### 21. Build tooling, exports, Android scripts, Pages deployment

#### 21.1 `Makefile` (game directory)

Resolution: `GODOT ?= $(or $(shell command -v godot), $(wildcard /Applications/Godot.app/Contents/MacOS/Godot), godot)` (exported);
`PYTHON ?= python3`; venv at `ai-training/.venv`. `check-godot` requires
version `4.8.*`. Defaults: `ALGORITHM=q-learning STEPS=3000 AGENTS=1 SEED=11
PLATFORM=web WEB_PORT=8000`.

| Target | Behaviour |
| --- | --- |
| `setup` | `check-godot` + create venv & `pip install -r ai-training/requirements.txt` (stamp `.ready`) + Godot `--headless --import` |
| `run` | Import if `uid_cache.bin` missing, then `--path godot-game --fullscreen $(RUN_ARGS)` |
| `train` | `train.py --algorithm … --steps … --agents … --seed … --charts` (charts always on via make) |
| `build` | `mkdir -p builds/$(PRESET)`; Android via `tools/export-android.sh`, others direct `--export-release` |
| `pack` | `--export-pack "$(PRESET)" "../builds/$(PRESET)/resources.zip"` (resources only, no executable — pack validation ≠ platform build) |
| `apk` | `tools/export-android.sh`, asserts `builds/Android/Zawgyi.apk` |
| `a` | `tools/run-android.sh` (install/launch on device or emulator) |
| `w` | Export Web, assert `index.html`, serve `builds/Web` on `http://localhost:8000` (single-thread preset: HTTP required, no COOP/COEP needed) |
| `check-platform` / `prepare-export` | Validate `PLATFORM` ∈ web/android/ios/macos/windows/linux; create output dir |

The **root** `/Makefile` delegates only `help setup run train build pack apk a w`;
`check-godot`/`check-platform` work only inside the game directory.

#### 21.2 `tools/` scripts

| File | Lines | Behaviour / risks |
| --- | --- | --- |
| `export-android.sh` | 22 | Exits 1 if `~/.android/zawgyi-release.password` is missing. Injects the release password into the **tracked** `export_presets.cfg` with `perl -i` (backup in `mktemp`, restored on EXIT/INT/TERM trap), then exports. ⚠️ SIGKILL/power loss mid-export can strand the clear-text password in a tracked file/dirty tree. The preset also contains a local absolute keystore path/user (password field empty in file) — keep secrets out of docs/commits |
| `run-android.sh` | 45 | `make a`: SDK from `${ANDROID_HOME:-$HOME/Library/Android/sdk}`; picks first physical `adb` device else boots AVD `${AVD:-Medium_Phone_API_36.1}` (`-no-snapshot-save`), polling `sys.boot_completed` every 2s up to ~240s (script text says 120s — message/loop mismatch). Rebuilds iff APK missing or any of `project.godot/export_presets.cfg/scenes/scripts/assets/policies` is newer than the APK (records a past stale-APK bug). Installs `-r`; on signature-mismatch failure **uninstalls `org.himavanta.zawgyi` wholesale (destroying on-device app data/settings)** and retries; launches via `am start` with `monkey` fallback |
| `process_fall_death_assets.py` | 141 | Healthy/current: `raw_assets/zawgyi-fall-death-spritesheet.png` → `assets/characters/zawgyi/fall_death.png`; detects 6 alpha bands, crops, zeroes stray RGB (alpha<8), rescales to height 444 (LANCZOS), centres into equal cells; fails loudly if frame count ≠ 6. Original never modified |
| `process_terrain_assets.py` | 65 | ⚠️ Stale outputs: inputs correctly repointed (4 sheets in `raw_assets/terrain/`), but all six output subdirectories under `godot-game/assets/terrain/` (`surfaces/`, `cliffs/`, `cliffs/foundations/`, `roots/`, `vegetation/`, `structures/`, `atmosphere/`) were pruned on 2026-12-27 — re-running **resurrects the deleted tree**. Compile-checked only; export not re-run |
| `build_cliff_foundations.py` | 311 | ⚠️ Broken as written: hard-coded input/output paths all moved to `raw_assets/terrain/unused/…` in the 2026-12-27 cleanup; will `FileNotFoundError` on first open. Do not run without repointing |
| `terrain-seam-before.png` / `terrain-seam-after.png` | images | Tracked review artifacts for the cliff-seam work; referenced nowhere, no Makefile target |

#### 21.3 Export presets (`export_presets.cfg`, 123 lines) and local `builds/`

All 6 presets: `script_export_mode=2` (compiled),
`include_filter="policies/*.json,assets/fonts/OFL.txt"`,
`exclude_filter="tests/*,tools/*"`, output under `../builds/<preset>/`
relative to `godot-game/`.

| Preset | Output | Notes |
| --- | --- | --- |
| Web | `../builds/Web/index.html` | Single-thread (`thread_support=false`), `canvas_resize_policy=2`, custom shell `web/shell.html`, custom icon `web/icon.png` |
| Android | `../builds/Android/Zawgyi.apk` | Gradle build; package `org.himavanta.zawgyi`, name `Zawgyi`, `arm64-v8a` only; splash disabled (bg colour set) |
| iOS | `../builds/iOS/Zawgyi.ipa` | Bundle `org.himavanta.zawgyi` (same id as macOS) |
| macOS | `../builds/macOS/Zawgyi.zip` | |
| Windows Desktop | `../builds/Windows Desktop/Zawgyi.exe` | `x86_64` |
| Linux | `../builds/Linux/Zawgyi.x86_64` | `x86_64` |

Local `builds/` (all gitignored, ~247 MB present locally): `Web/` (~64 MB:
html/js/wasm/pck/icons/audio worklets), `Android/` (~100 MB: APK +
`.idsig`), and `parallax-review/` (~83 MB: ~30 `<width>-<zoom>.png`
screenshots + `baseline.png`/`review.png` + stray `capture.gd`) — the last
is a review artifact, not a preset output, and risks confusion with real
exports. No iOS/macOS/Windows/Linux folders exist locally. `make build/pack`
create `builds/<Preset>/` on demand. Runnable platform executables, signing,
native file pickers, browser upload, audio and device layout remain manual
checks (§28); packs were validated historically, platform builds were not
claimed. Matching Godot 4.8 export templates must be installed separately
(preset availability ≠ templates installed).

#### 21.4 GitHub Pages (`.github/workflows/pages.yml`)

Triggers: push to `main` **only** when `zawgyi-rl-platformer/godot-game/**`,
`.github/workflows/pages.yml` or `site/**` change, plus manual dispatch —
changes to the game `Makefile`/`tools/`/`legacy-web/` do **not** redeploy.
Permissions `contents:read, pages:write, id-token:write`; concurrency group
`pages`, no cancel. Build job (ubuntu-latest): cache `godot-cache/` under
the static key `godot-4.8-stable-v1` (a corrupt cache persists until the key
is bumped); downloads Godot 4.8-stable + export templates, installs only
the two web template zips, `--headless --import`, exports Web to
`_site/zawgyi/index.html` (asserts `index.html`+`index.wasm`), asserts the
two tracked policies exist, copies `site/.` over `_site/`, adds `.nojekyll`,
uploads the Pages artifact. Deploy job uses `configure-pages@v5` /
`deploy-pages@v4` in environment `github-pages`.

### 22. Python training system (`ai-training/`)

Python owns **all new training**. It drives the Godot simulator through a
headless process and must never reproduce physics, rewards or encoding in
Python. Files: `bridge.py` 71, `learning.py` 131, `dqn.py` 131, `train.py`
297, `evaluate.py` 24, `export_policy.py` 149, `report.py` 62,
`requirements.txt` (`numpy>=1.24`, `matplotlib>=3.7` — no upper bounds, no
Python pin; code needs 3.10+).

#### 22.1 Bridge protocol (`bridge.py` + `godot-game/tools/bridge.gd` 44 lines)

```mermaid
sequenceDiagram
    participant Py as Python (Bridge)
    participant G as Headless Godot (bridge.gd)
    participant S0 as Sim slot 0 (training)
    participant S1 as Sim slot 1 (evaluation)
    Py->>G: start --headless --script res://tools/bridge.gd
    G-->>Py: handshake line = Sim.CONTRACT JSON
    Py->>G: ["load", "<policy path>"] (optional)
    G-->>Py: {"loaded": true} or {"error": …}
    loop per step
        Py->>G: [0, action]  (slot 0, training)
        G->>S0: step(action)
        S0-->>Py: snapshot {obs, key, reward, total, done, success, steps, reason, gaps, furthest}
        opt scheduled evaluation
            Py->>G: [1, null] reset slot 1, then [1, action]…
            G->>S1: step(action)
            S1-->>Py: slot-1 snapshots (learner untouched)
        end
        opt verify mode (evaluate/export only)
            Py->>G: [1, "infer"]
            G-->>Py: {action, values} from loaded policy (no step)
        end
    end
    Py->>G: close stdin (EOF ends Godot loop)
```

| Aspect | Behaviour |
| --- | --- |
| Process | One Godot process per `Bridge` context (hence one per agent). Executable from `GODOT` env or PATH name `godot`; args `--headless --path <godot-game> --script res://tools/bridge.gd`; stdin/stdout piped (UTF-8 text), stderr inherited |
| Framing | One compact JSON array per line + `\n`, flushed, `allow_nan=False`. Reader thread queues only lines starting with `{` (other stdout lines silently ignored); EOF queues `None` |
| Slots | `0` = training env, `1` = evaluation env, `"load"` = slot-independent policy load (GDScript owns two independent `Sim` instances + one shared `Policy`) |
| Requests | `[env,null]` reset+snapshot · `[env,"infer"]` → `{action,values}` (requires loaded policy; does not reset/step) · `[env,int 0–5]` step+snapshot · `["load",path]` validate+load policy |
| Errors | `{"error":…}` → Python `ValueError`. Messages: `Expected [environment, action]`, `Invalid environment`, `Invalid action`, policy issues from `policy.gd` |
| Timeouts | Receive 15s per response (`RuntimeError("Godot bridge timed out")`); close waits 2s after stdin EOF then kills (Python never sends the GDScript `"quit"` literal — EOF ends the loop). No total-episode timeout in Python; the simulator's 1200 cap is the episode limit |
| Loading order | `learning.load()` asks Godot to read+validate first, then Python reads the JSON and checks only exact contract equality — shape safety is delegated to `policy.gd` |

#### 22.2 Learners (`learning.py`, `dqn.py`)

| | Q-learning | DQN |
| --- | --- | --- |
| Config | α=0.1, γ=0.95, ε₀=1.0, ε_min=0.05, decay 0.997/episode | hidden [64,64], replay 20000, batch 32, update every 4 steps, target sync every 250 updates, lr 0.001, γ=0.99, ε₀=1.0, ε_min=0.05, decay 0.995/episode |
| Representation | `{key: [6 floats]}` table | NumPy MLP 8→64→64→6, ReLU/ReLU/linear, input-major |
| Update | Immediate Bellman `Q += α(r + γ·maxQ′ − Q)` (terminal target = r) | Replay sample (uniform, with replacement) → MSE on taken action only (other entries' target = current prediction; gradient `(pred−target)·2/(batch·6)`) → Adam (β₁0.9, β₂0.999, ε1e-7, bias-corrected, hardcoded — not in CONFIG) |
| Init | Empty table, seeded RNG | Glorot uniform `√(6/(in+out))` float32 kernels, zero biases; target = copy; Adam moments zero |
| Exploration | ε-greedy; **training** greedy ties broken uniformly at random among maxima; **evaluation** first-index (no row creation, no RNG draw) | ε-greedy; argmax first-index ties |
| Episode end | `ε = max(0.05, ε·0.997)` | `ε = max(0.05, ε·0.995)` |

`ReplayBuffer`: preallocated float32 state/next-state arrays, intp actions,
float32 rewards, bool done; circular writes; `sample()` uniform with
replacement (no priorities). `train_batch()` returns `None` below 32 samples
(first successful batch at global step 33 under the every-4 cadence).
Logged loss = mean over selected-action squared error divided by 6.

Recorded edge semantics (code-verified):

- `learner()` treats **every algorithm other than `"q-learning"` as DQN**
  (no explicit unknown-algorithm check; the train CLI restricts choices and
  Godot load rejects unknown exported models, but direct API use with a bogus
  name silently builds a DQN).
- `hiddenUnits` generality is illusory: shapes are generated from config,
  but forward/backprop hardcode exactly two hidden layers and `NETWORK` is a
  fixed string. Changing hidden sizes would break consistency.
- No environment seed is transmitted (bridge reset = `null`; GDScript
  `reset()` ignores its seed). Determinism comes from the simulator itself;
  only learner RNGs are seeded (`seed + agent_index`).
- Warm starts reload only table/weights (DQN target = copies); RNG sequence,
  ε=1, empty replay, zeroed Adam, zero counters all restart fresh. With the
  same seed, exploration randomness replays from the same sequence (actions
  may still diverge because the loaded values differ).

#### 22.3 Training CLI and lifecycle (`train.py`)

| Arg | Default | Rule |
| --- | --- | --- |
| `--algorithm` | required | `q-learning` or `dqn` |
| `--steps` | 1,000,000 | Budget per agent, validated 1–50,000,000 |
| `--agents` | 1 | ∈ {1,2,4,8}; one worker process + one Bridge each |
| `--interval` | 100 | Completed episodes between scheduled evaluations (≥1) |
| `--seed` | 11 | ≥0; per-agent seed = base + index |
| `--output` | `<ai-training>/experiments` | Experiment root (run/agent folders created without `exist_ok`) |
| `--checkpoints` | inside experiment folder | Else `<path>/<run>/AI-n` |
| `--load` | none | Warm-start policy file (algorithm must match) |
| `--manual-at` | none | Step at which to save a Manual checkpoint (1–steps) |
| `--charts` | off | Regenerate PNG charts per finished agent folder |

Run ID: UTC timestamp + `-` + 8 hex chars. Single agent runs in-process;
multi-agent uses `ProcessPoolExecutor` (results in agent order). Top-level
`ValueError/RuntimeError/OSError/ImportError` → CLI error exit 2; other
exceptions propagate. Missing NumPy → `SystemExit` with install hint before
CLI parsing.

```mermaid
flowchart TD
    A["Open Bridge (handshake)<br/>optional warm load (Godot validate)"] --> B["learner(seed+index)<br/>config.json + CSV headers<br/>reset slot 0"]
    B --> C["act → step slot 0<br/>Q update / DQN replay+train"]
    C --> D{"episode done?"}
    D -->|Yes| E["counters, ε decay,<br/>training_history.csv row"]
    E --> F{"scheduled?<br/>episode % interval == 0 or at budget"}
    D -->|No| F
    F -->|Yes| G["fresh greedy eval on slot 1<br/>evaluation_history.csv row<br/>Selection.update"]
    G --> H{"first/faster success?"}
    H -->|Yes| I["save checkpoints/best.json<br/>stale = 0"]
    H -->|No| J["stale += 1 only if Best exists"]
    I --> K{"budget or stale ≥ 5?"}
    J --> K
    F -->|No, manual step| L["save checkpoints/manual.json<br/>(extra eval; Selection/CSV untouched)"]
    L --> K
    K -->|No| C
    K -->|Yes| M["save checkpoints/final.json<br/>summary.json (stop=budget|patience)"]
```

`Selection` (best/patience): first success becomes Best and resets stale;
a later success replaces Best only if **strictly fewer steps**; equal-steps
success counts as non-improvement; failures increment stale **only after a
Best exists** (unbounded failed scheduled evaluations are possible before
the first success — matches the "after success" wording). `patience=5` is
recorded in `config.json` but the break checks use the literal `5`.
Evaluation steps never consume the training budget and use slot 1, so the
training episode state is preserved across evaluations. A Manual snapshot
runs an extra evaluation that **does** update `last` (hence the
`evaluation` field later written into summary/final checkpoints) but does
not touch `Selection`, the scheduled-evaluations list, or the evaluation
CSV; if manual coincides with a scheduled evaluation, Best is saved first.

Per-agent output tree (`<output>/<run>/AI-n/`):

| File | Contents |
| --- | --- |
| `config.json` | `{contract, run, agent, seed, algorithm, config:{…CONFIG, budget, everyEpisodes, patience:5, evaluation:"fresh greedy", agents, source}}` |
| `training_history.csv` | Header `episode,steps,reward,average100,success,success_rate,furthest,epsilon,mean_loss` (steps = cumulative global step; epsilon logged **after** decay; mean_loss empty when no DQN batch in the episode) |
| `evaluation_history.csv` | Header `episode,training_steps,success,steps,reward,furthest,reason` (success is `True`/`False`) |
| `summary.json` | Metadata + `steps,episodes,seconds,throughput,epsilon,rewards` (last 10), `success_rate`, `evaluations` (last 10 scheduled `[steps,success,eval_steps,round(reward,3)]`), `evaluation` (last, incl. manual), `best`, `stop` (`budget` precedence over `patience`), `last_state`. On patience break `last_state` is the terminal training snapshot; on budget break mid-episode it is a mid-episode snapshot |
| `checkpoints/best.json?` | Only after first/faster greedy success |
| `checkpoints/manual.json?` | Only at `--manual-at` |
| `checkpoints/final.json` | Always, on normal loop exit (not after a mid-loop exception) |
| `charts/*.png` | With `--charts` (§22.4) |

Checkpoint JSON = `{contract, id:"<run>/<agent>/<kind>", name, agent, run,
kind, created (UTC ISO), …parameters (table | network+weights), steps,
episodes, seconds, throughput, epsilon, rewards (≤10), success_rate,
evaluations (≤10), evaluation, best}`. Writes are atomic
(`<file>.tmp` → replace, `allow_nan=False`). Partial episodes count toward
the budget but not completed-episode rates. Progress JSON lines are printed
every 10,000 steps, at budget, and on patience break. **Deployment export
carries no replay/optimizer state** (by design — warm starts reset them).

#### 22.4 Standalone evaluate / export / report

| Tool | Behaviour |
| --- | --- |
| `evaluate.py --policy P` | Load via Godot validation, construct learner (seed 0), one greedy slot-1 episode **with per-step `"infer"` parity checks** (action exact; values `atol=1e-4, rtol=1e-5`), print one-line JSON `{success,steps,reason,gaps,furthest,reward}` |
| `export_policy.py --checkpoint P --output Q` | Load → rewrite temp candidate → reload (full Godot validation) → verify greedy episode → if recorded `evaluation` exists compare only `steps` (exact), `success` (exact), `reward` (≤1e-6) — `reason/gaps/furthest` unchecked → exclusive-create output (`xb`; existing file fails). Prints result dict |
| `report.py <folder>` | `matplotlib` Agg; thins series to ~5000 points (`stride=(lines−1)//5000`); writes up to 10 PNGs to `charts/` in `#146154`: training `reward, average100, success_rate, furthest, epsilon, mean_loss`; evaluation `reward, steps` (successes only), `furthest, success`. Empty series produce no chart (Q-learning has no `mean_loss`) |
| `export_policy.py --database DB --id RUN/AGENT/KIND --output Q` | Legacy conversion (§22.6) |

#### 22.5 Training flow sequences (summary)

- **Single agent:** parse/validate → run ID → dirs → Bridge handshake →
  optional warm load → learner → `config.json` → CSV headers → reset slot 0 →
  loop (act/step/learn; episode bookkeeping; scheduled/manual evaluation;
  progress; break/reset) → `final.json` → `summary.json` → close.
- **Multi-agent:** identical per worker process; shared run ID; seeds offset
  by worker index; Bridge per worker; charts per folder after completion.
- **Export:** Bridge → load → temp candidate → reload → verify → recorded-
  evaluation comparison → exclusive output. **Legacy export** inserts the
  SQLite conversion + Node parity trace before the same verification.

#### 22.6 Legacy SQLite conversion (`export_policy.convert`)

Read-only SQLite URI (`mode=ro`) → `SELECT value FROM policy_records WHERE
key='zawgyi/checkpoint/<id>'` (exactly one row) → metadata gates
(`schemaVersion==1`, `m.id==identifier`, kind match, `levelId`,
`observationVersion`, `rewardVersion`) else `ValueError("Incompatible legacy
metadata")`. Q-learning: `policy.table` pairs → dict (repeated keys rejected).
DQN: topology must be Dense/relu/64 → Dense/relu/64 → Dense/linear/6;
base64 `$arrayBuffer` decoded as little-endian float32, sliced by
`weightSpecs` shapes [[8,64],[64],[64,64],[64],[64,6],[6]] with dtype/name
checks, exact consumption required. Candidate is stamped with the **current**
contract (legacy mapping/simulation/schema are not compared in `convert`;
Godot validation passes by construction — recorded quirk). Then the standard
export flow runs with `legacy=raw`: greedy episode on slot 1 while
`tests/reference.mjs` (Node, §24) simultaneously checks that legacy greedy
actions match and that Godot vs TypeScript simulator states/obs/keys/rewards
agree within 1e-10. Requires Node with TypeScript support + `legacy-web`
npm dependencies (incl. `@tensorflow/tfjs` for DQN records). Normal play
and new Python training have no Node dependency.

### 23. Preserved browser baseline (`legacy-web/`) — current-state recap

Self-contained Vite app, independently runnable; its TypeScript simulator is
the parity reference for §22.6. Full historical requirements remain below
this section; this recap records what the code actually does at HEAD.

#### 23.1 Stack and build

`package.json`: name `zawgyi-rl-platformer`, private, ESM, **no `engines`
field and no `.nvmrc`** (Node floors live only in docs: app 22.12+, offline
trainer/parity tested on Node 26.4). Scripts: `dev`, `build`
(`tsc -b && vite build`), `lint`, `format`, `preview`, `test` (watch),
`test:run`, `typecheck`. Runtime deps include Phaser ^4.2.1, React 19.3,
TensorFlow.js ^4.22, Recharts ^3.10, i18next/i18next stack, `idb-keyval`;
note **`zustand` is declared but never imported**, and **`vitest ^5.1` sits
under `dependencies`** (not devDependencies). DevDeps: Vite 8, TypeScript
~6.0, ESLint 10, Prettier 3. `vite.config.ts` (8 lines) registers
`[react(), policyStorage()]` unconditionally (the middleware self-skips in
test mode). TS: solution-style `tsconfig.json` → app (strict-ish:
`noUnusedLocals/Parameters`, `erasableSyntaxOnly`, `verbatimModuleSyntax`,
ES2023) and node (`vite.config.ts` only — the server file is checked
transitively). ESLint forbids `src/modules/*/domain/**` (non-test) from
importing app/features/presentation/infrastructure/React/Phaser/idb.
Prettier: semi, single quotes, trailing commas, width 100.

#### 23.2 Domain constants (`src/modules/game/domain/level.ts`) — parity source of truth

| Group | Values |
| --- | --- |
| Level | id `himavanta-01`, 1550×540, groundY 420, spawn 80, goal 1470, maxSteps 1200; ground `[0,280],[345,650],[715,1050],[1125,1550]` |
| Physics | `FIXED_DT=1/60`, run 180, gravity 900, jump −390 (grounded only); landing = falling, crossing 420 from above, inside a segment; fall when `y > 540+50=590` |
| Timing | tick 1000/60ms, max frame delta 0.1s, max 5 steps/frame, human snapshot 33ms, worker snapshot 80ms, paused poll 30ms, max-speed yield every 32 steps |
| Rewards | step −0.01, progress 0.05·Δx, walking 0.02·new-ground (grounded before∧after, anti-farming via `furthestX`), jump takeoff −0.5, gap +4 (first grounded ≥ segment start+8), goal +100, failure −40 |
| Evaluation / training | every 100 episodes, patience 5; default budget 1,000,000/agent, max 50,000,000 |
| Observation | size 8; scales gapDist 300, gapWidth 100, height 220, vy 450 (same formulas/clamps as §5) |
| Q bins | progress 16, gapDistance 6, gapWidth 3, height 4, verticalSpeed 4 (progress/gapDistance only used by the benchmark's legacy key — see below) |
| Versions | observation `v2`, reward `v2` |
| Sprite metrics | view 960×540 `#c4e3d2`; hero display height 82 vs ref 444, sheet edges x[0,444,887,1331,1774]×y[0,444,887]; victory 543×362 @6fps; defeat per-frame footY list; 8 agent colours; stone 9 uneven frames, originY 0.98, size 36 |

`types.ts` fixes action order `IDLE0 LEFT1 RIGHT(2) JUMP3 JUMP_LEFT4
JUMP_RIGHT5` (also Q/DQN output indices). `physics.ts` is pure
center-point collision; `environment.ts` (`HimavantaEnvironment`) owns
`crossedGaps`/`furthestX` reset state. Human Play passes `maxSteps:null`
(untimed); Watch/training default 1200.

#### 23.3 RL algorithms (legacy)

- **Observation (DQN)** `observation.ts`: the 8 §5 features, clamped;
  next gap = first whose right edge ≥ x; none → distance 1, width 0.
- **Q key** `observation-q.ts`: from the DQN observation — distance
  `near:floor(d/10)` if |d|≤120 else `far:floor(d/50)`; width `floor(v·3)`;
  height `floor((v+1)·4)`; vy `floor((v+1)·4)`; grounded raw. (Inline
  comments claiming "8 buckets" for height/vy are wrong — `Q_BINS` says 4.)
- **Q-learning**: Bellman α0.1/γ0.95; training exploration random, greedy
  **ties random during training, first-index in evaluation**; eval `act`
  does not create rows; serialize = `{table:[…entries], epsilon, alpha, gamma}`.
- **DQN (TF.js)**: `tf.sequential` 8→64 ReLU→64 ReLU→6 linear; Adam lr0.001
  + MSE on online net only; target sync every 250 `trainBatch` updates;
  replay 20000 ring buffer, sample 32 **with replacement**; targets copy
  current predictions and replace only the taken action (matches §22.2);
  CPU backend forced in worker/Watch load sites; tensors disposed
  (`tf.tidy`/finally); `replaceOnlineModel()` on load (dispose, recompile,
  copy to target).
- **Evaluation** `evaluation.ts`: fresh env (1200 cap), inference-only loop
  with per-step cancellation hook, returns `{episode,success,steps,reward,
  furthestX}` or null if cancelled; `isBetterEvaluation` = success ∧ (no
  best success ∨ fewer steps).

#### 23.4 Workers, training orchestration, UI

`workers/protocol.ts` wire contract — commands `start{id,runId,algorithm,
stepBudget,speed:1|2|4|'max',renderAgents?}`, `pause`, `resume`, `stop`,
`set-speed`, `set-rendering`, `save{checkpointId}`, `load{checkpointId,
algorithm}`; events `evaluation`, `snapshot`, `stats`, `history`, `saved`,
`loaded`, `complete{id,runId,reason:'step-budget'|'no-improvement',finalId,
bestId?}`, `error`.

`trainer.worker.ts` (360 lines): one env + one learner per worker (module
globals; `start` ignored while busy, `load` throws while busy). Q learns
every step; DQN awaits `trainBatch()` every 4th total step. Speeds 1/2/4
delay `tickMs/speed` per step; `max` = `delay(0)` every 32 steps. Pause
polls 30ms; snapshots/stats published at most every 80ms (suppressed when
headless, stats/history continue). Evaluation every 100 completed episodes
and at budget; better eval saves `best` **before** being adopted; stale
increments only if a successful best exists; stop at budget or stale ≥5,
then write `final` and emit `complete`. A mid-episode budget hit stashes a
`continuation{env,state,episodeReward,startSteps}` so **Extend** resumes
the same partial episode. `writePolicy` awaits any in-flight DQN update
first. Manual `save` pauses and writes with no `details.kind`. Load restores
ε/episode (Q: table/ε/α/γ) into a fresh worker (empty replay, zero updates).

`trainingManager.ts`: owns `Map<agentId,Worker>` (module workers), mints
`AI-1…AI-n`, routes events, `stop()` terminates all, `prepare(ids)` pre-creates
idle workers for load.

`trainGame.ts` (386 lines, React-side coordinator): start clamps budget to
[1,50M], mints `run-<uuid4>`; reuses prepared workers only when loaded
weights match algorithm+agent count, else fresh. All-workers `complete` →
publish manifest (promise-chained writes) + "all solved" vs
"budget reached" message; `extend(n)` adds steps and restarts **only
unsolved** agents (same runId → continuation). `save`: pause broadcast,
per-agent manual saves with 30s ack timeout; manifest published only after
**all** ack (previous manifest preserved on any failure). `load`: latest
manifest finals into fresh workers (new run/budget on next start; replay/
optimizer fresh).

UI (`src/features/`, `src/app/`, `src/shared/`): modes `menu|human|watch|
train`. `App.tsx` owns one looping background `<audio>` (started from the
navigation click for autoplay safety; Train AI silent). HumanPlay: untimed
env, RAF accumulator (≤5 steps/frame), 33ms snapshots, keys cleared on blur,
full dispose. WatchAI: auto-loads `preferredWatchPolicy` (fastest manifest
Best → any Best → any solved → manifest final → first compatible), 1/2/4
steps per tick, policy list refresh every 5s while mounted, incompatible
entries disabled. TrainAI defaults: algorithm `q-learning`, agents `1`,
budget 1,000,000, speed **`max`**, rendered, overview camera (selectable
follow-AI-n). Charts (Recharts): reward / averageReward100 / successRate100,
thinned to episode%10, no animation. i18n: i18next inline `en`/`my`
dictionaries, `localStorage['zawgyi-language']`, `fallbackLng:'en'`; some
diagnostic/chart headings remain English-only; no bundled Myanmar font
(system fallbacks). MainMenu: emblem + mode buttons. `main.tsx` awaits
`initializePolicyStorage()` (IndexedDB import, §23.5) before rendering
(errors logged, render proceeds).

Presentation: `GameCanvas.tsx` + Phaser `LiveScene.ts` (246 lines) draw
**snapshots only** (no physics): platforms from `LEVEL.ground`, one hero
sprite per agent (colour badge + `AI-n`/`HUMAN`/`WATCH-AI` label), pose
from action windows, terminal texture swap to victory/defeat sheets
(`defeat_nimation.png` — spelling is real), camera overview/follow. Scene
and controllers are destroyed/disposed on unmount.

#### 23.5 Persistence (SQLite + API + migration)

`checkpoints.ts`: metadata `{schemaVersion:1,id,algorithm,savedAt,levelId:
'himavanta-01',observationVersion:'v2',rewardVersion:'v2',episode,epsilon,
details?{kind?,evaluation?,stopReason?,totalSteps?,seed?}}`; record key
`` `zawgyi/checkpoint/${id}` `` with id `<runId>/<agentId>/best|final|manual`
(offline: `offline-<uuid>/AI-1/best|final`). Q saves `{metadata,policy}`; DQN
saves `{metadata,model}` (TF artifacts, weights base64 via the client) in one
record; loader falls back to legacy split key `<id>/model`. `validate()`
requires schema/level/versions (+algorithm); `listPolicies()` sorts
`savedAt` descending and marks incompatibles. Manifest key
`zawgyi/latest-manifest` = `{schemaVersion:1,runId,algorithm,levelId,
agentIds[],checkpoints?{agentId:{finalId,bestId?}},observationVersion,
rewardVersion,saveType:'policy-checkpoint',savedAt}`.

`sqlite-client.ts`: `fetch('/api/policies…',{credentials:'same-origin'})`;
ArrayBuffer ⇄ `{$arrayBuffer: base64}` (8KiB chunks); `set(…,importOnly)`
appends `&import=1`. `migrate-policies.ts`: on startup (serialised by
`navigator.locks` when available), seeds the session cookie, then once per
browser scope (marker `zawgyi/legacy-imported === true`) copies
`zawgyi/checkpoint/…` + `zawgyi/latest-manifest` from IndexedDB with
import-only semantics (never overwrites).

Server `server/policy-storage.ts` (167 lines, Vite plugin `serve`, dev +
preview; skipped in test mode): Node `node:sqlite` `DatabaseSync` at
`<root>/.data/policies.sqlite`, WAL, `busy_timeout=5000`; table
`policy_records(browser_id TEXT, key TEXT, value TEXT CHECK(json_valid(value)),
PRIMARY KEY(browser_id,key))`. Cookie `zawgyi_browser` (HttpOnly,
SameSite=Strict, Path=/api/policies, 365d; `Secure` iff TLS). `MAX_BODY_BYTES
=32MiB`; key regex allows `latest-manifest`, `legacy-imported`,
`checkpoint/<id>…` (including legacy bare `<id>` and `<id>/model`).

| Request | Behaviour |
| --- | --- |
| `POST /api/policies/session` | Reuse valid cookie or mint `randomUUID()`; returns `{}`. **No loopback check on this endpoint** |
| Other `/api/policies*` without cookie | `401 {"error":"Browser session is unavailable. Refresh the page."}` |
| `GET /api/policies` | Metadata only, own scope always; `offline-local` additionally iff loopback (Host ∈ localhost/127.0.0.1/[::1] ∧ remote socket loopback ∧ no `Forwarded`/`X-Forwarded-*` headers). Browser row wins id collisions over offline |
| `GET /api/policies?key=K` | Own scope, else offline iff loopback ∧ key under `checkpoint/`; stored JSON verbatim or literal `null`; invalid key → 400 |
| `PUT /api/policies?key=K` | ≤32MiB, valid JSON; `&import` → `INSERT OR IGNORE` (migration-safe), else upsert; always writes under the **cookie scope** (HTTP clients can never write offline scope) |
| Other | 400 `Invalid checkpoint request`; unhandled → 500 without stack leak. Headers always `no-store`/`nosniff`; DB closed on server close |

#### 23.6 Offline DQN trainer (`legacy-web/tools/offline-dqn/`)

Python + Node bridge, NumPy only (`numpy>=1.26,<3`). `simulator.mjs` (70
lines): Node `module.registerHooks` resolver appending `.ts` to extensionless
imports under `src/` (needs npm deps + native TS support; tested Node 26.4);
imports the real TS env/observation/`DQN_CONFIG` and captures TF model
topology/`weightSpecs` via a throwaway network. Two envs (slot 0 train,
slot 1 eval). First stdout line = spec JSON `{levelId, observationVersion,
rewardVersion, observationSize, actions, evaluation, dqn, model}`; then
JSON-lines `[index, action|null]` → `[observe,reward,done,success]` (null =
reset). `dqn.py` (102 lines) mirrors the browser hyperparams **read from the
spec** (Xavier float32, replay with replacement, taken-action-only MSE
gradient, hand-rolled Adam β₁0.9/β₂0.999, target sync 250, ε decay 0.995).
`train.py` (123 lines): `--steps` (default 1,000,000), `--seed` (default 11),
`--database` (default `.data/policies.sqlite`); `run_id=offline-<uuid4>`;
greedy eval on slot 1 every 100 episodes + at budget; saves `best` (faster
success) and `final` (`stop_reason step-budget|no-improvement`, patience 5);
prints JSON-lines events. `policy_store.py` (81 lines) validates shapes/
dtype/finiteness, packs float32-LE input-major weights → base64
`{$arrayBuffer}`, upserts under `browser_id='offline-local'`. Historical
recorded run: first greedy success after 500,860 training steps; Best 476
steps; Final missed the goal.

#### 23.7 Legacy data flows

```mermaid
sequenceDiagram
    participant UI as React screen
    participant W as Worker(s) / controller
    participant E as TS environment
    participant DB as SQLite (Vite middleware)

    UI->>W: start {algorithm, stepBudget, speed, renderAgents}
    W->>E: act → step (own env+learner per agent)
    E-->>W: snapshot, reward, done
    W-->>UI: stats/history (≤80ms) + optional snapshots
    opt every 100 episodes / at budget
        W->>E: fresh greedy evaluation (no learning)
        W->>DB: PUT best (faster success) / final (stop)
    end
    W-->>UI: complete {finalId, bestId?}
    UI->>DB: PUT latest-manifest (only after all agents ack)
```

Human Play and Watch AI follow the same snapshot path without workers
(§23.4). Offline flow: Python ⇄ `simulator.mjs` (two slots) ⇄
`policy_store` → SQLite `offline-local` → served only over loopback.

**Protected data actually present locally (counts only — never dump browser
IDs/cookies):** `.data/policies.sqlite` (576K) + `-wal` (2.0M) + `-shm`
(32K): 21 rows, 5 distinct browser scopes (19 browser + 2 `offline-local`),
14 distinct checkpoint ids (best 6, final 7, 2 without `details.kind`,
2 legacy bare `<id>` model keys, 2 offline best + 1 offline final, 4
`legacy-imported` markers, 2 manifests). ⚠️ **The WAL is larger than the
main file** — backing up only `policies.sqlite` loses uncheckpointed
records; checkpoint the DB or copy db+wal+shm. `.data/offline-dqn/` holds 3
legacy-format (`format:"zawgyi-offline-dqn-v1"`) run folders with
best+final JSONs — all three share identical evaluations (best: episode
1000, success, 476 steps, reward 179.64 @ step 695,656; final: episode
1500, fail, 1200 steps @ 994,106), apparently one deterministic run copied
three times; **no current code reads this format**. Protected like the DB:
do not delete without owner permission.

### 24. Tests and verification

#### 24.1 Suites

| Suite | Command (from game dir) | Coverage |
| --- | --- | --- |
| Godot game test | `godot --headless --path godot-game --script tests/game.gd --quit-after 60` | 214 lines, temp `user://ui-test-*.cfg`: Tab focus; Burmese title <730px @29pt + glyph coverage in Myanmar font; `check_background` (parallax zoom invariance + flock/waterfall nodes); movement step x==83; pause→leave→settings dialog heights (0.80/0.85); sliders/volume persistence; human untimed (1201 steps not terminal); synthetic touch pads; focus-out clearing; Watch dock ≤941px; collapse; paste-invalid → Error; speed cycle and steps/tick; inspector tabs non-overlap; **exact playback of bundled policies at 1×/2×/4×** (Q 500, DQN 466 steps, exact reward/success + result dialog); import `dqn.json` into temp user folder |
| Godot terrain check | `godot --headless --path godot-game --script tests/terrain_check.gd --quit-after 60` | Self-described temporary check (not a shipped test): 1 sprite/segment, uniform scale, endpoints + 420px line within 0.01; prints per-platform scale/depth |
| Python unit tests | `cd ai-training && python -m unittest discover -s tests` | 5 tests: Q update/ties/ε; `Selection` patience (equal-steps = stale); bridge slot isolation (`send(6)` errors without advancing slot 0; process exit 0); DQN replay/target sync (no copy until 250); deployment round-trip both algorithms with RNG/learner-untouched asserts + corruption rejection (DQN weight pop, Q bad key) |
| Python parity | `cd ai-training && python -m tests.parity` | Fixed 1883-action trace (resets interleaved: idle×1201 timeout leg, right×110, left×35, jump-left×3, jump×55, jump-right×5, then 470-step mixed leg with jumps at 60/180/315) vs legacy TS simulator via `tests/reference.mjs`: obs/floats within 1e-10, exact elsewhere, identical action selection required; asserts terminal reasons over all states = `{"", "Timeout", "Fall", "Goal"}` |
| Legacy Vitest | `cd legacy-web && npm run test:run` | 13 files (12 src + 1 server): physics parity + untimed idle; reward anti-farming/takeoff; evaluation best-ranking + learner untouched + cancellation; observation shape; DQN train/target syncs; replay bounds; Q terminal update/round-trip/ε floor; Q-key near/far sharing; **seeded benchmark** (120s timeout, seeds 11/29/47, 5000 episodes/seed old-vs-new key, asserts improved ≥ baseline); checkpoints sorting/preference/round-trip; policy-storage session isolation + import semantics; worker mid-episode continuation; trainGame manifest-after-all-ack/extend-unsolved |

`reference.mjs` (70 lines) resolves `legacy-web/src/modules/` relative to
itself, registers `.ts` hooks, and can also replay a legacy Q-table or TF.js
model greedily (throwing if the supplied action differs from the legacy
greedy choice) — used by legacy export parity (§22.6).

#### 24.2 Actual results on 2026-12-29 (this update; Godot 4.8.stable `6b1d9928d`, Python 3.13.9, Node v26.4.0)

| Check | Result |
| --- | --- |
| `godot --headless --path godot-game --import` | ✅ Clean |
| `tests/terrain_check.gd` | ✅ `TERRAIN CHECK PASSED` (values in §17); pre-existing exit warning: 1 leaked `CanvasItem` RID |
| `python -m unittest discover -s tests` (ai-training) | ✅ 5 tests OK (1.89s) |
| `python -m tests.parity` (ai-training) | ✅ 1883 snapshots compared; done-state set `{('Goal',1472.0,464), ('Fall',389.0,103), ('Timeout',80.0,1200)}` |
| `tests/game.gd` | ❌ **FAILS at HEAD `9654fa5`**: `SCRIPT ERROR: Invalid access to property or key 'visible' on a base object of type 'Nil'` at `game.gd:126` (`assert(game.result.visible)` after 301 Watch-AI steps), followed by 4 leaked CanvasItem RIDs / 4 ObjectDB instances. The success marker `Game checks passed` is **not** printed. This contradicts the Dec 26/27 record ("passed"); the failure arrived with the Dec 28–29 changes and is **pre-existing relative to this documentation change** (cause not diagnosed here — deterministic detail for the owner: check when/where `result` is created vs the random-baseline 301-step path and the `9654fa5` restart/button changes) |
| Legacy Vitest (`npm run test:run`) | ⚠️ **Not run** in this update (static audit only); includes TF.js + 120s benchmark, so expect minutes |

Not verified by this update: in-game visual feel (chapter intro walk-in,
flock size after the 0.16/0.12 reduction, waterfall alignment while
scrolling, parallax/camera at extreme aspects), all audio (especially the
§19 victory streams), device layouts, web-shell fullscreen/safe-area
behaviour, native file pickers/browser upload, platform executables/signing,
and long training runs. Do not claim any of these as verified.

### 25. Decision log

| Date/commit | Decision | Rationale / status |
| --- | --- | --- |
| Legacy era | Phaser renders snapshots; pure TS owns physics/rewards | One canonical simulation; presentation can never diverge |
| Legacy era | Cookie-scoped browser policies + shared `offline-local`, loopback-gated | Multi-session local research without accounts; offline readable by any local browser, writable by none over HTTP |
| Legacy era | Best = first successful greedy eval, replaced only by faster; stop after 5 non-improvements post-success; Final on automatic end, Manual on request | Prevents lucky/slower policies replacing good ones; bounds wasted budget |
| Legacy era | Observation v2 / reward v2 (8 features, anti-farming walking bonus) | Shared states across positions; rewards cannot be farmed |
| 2026-12-26 `947e970` | Godot 4.8 Compatibility + typed GDScript owns Human Play/Watch AI; Python owns all new training | Ship-able native/web builds; training kept out of the game |
| 2026-12-26 | Explicit-step `RefCounted` simulator (no engine physics scheduling) | Deterministic 1/60 steps, independent resets, exact parity with TS (1883 snapshots) |
| 2026-12-26 | JSON schema-1 contract + strict `policy.gd` validation (16MiB cap, ordered features, 6 actions, Q-key regex, input-major 8–64–64–6) | Imported JSON is untrusted; mismatches rejected safely; no replay/optimizer exported |
| 2026-12-26 | Python reuses the headless Godot process (slots 0/1); never reimplements physics | Single source of truth; Node only needed for legacy parity/conversion |
| 2026-12-26 | Greedy evaluation fresh, first-index ties, learner untouched; every 100 episodes + at budget | Comparable, reproducible measurements separate from exploration |
| 2026-12-27 | Complete platform sprites (one per segment, measured anchors) replace modular tile/foundation assembly; retired `terrain/*` kept on disk, marked do-not-re-enable | Seamless authored look; modular assets moved to `raw_assets/terrain/unused/` |
| 2026-12-27 | Waterfalls/flocks parented into their parallax layer sheets | Depth correctness under scrolling (level-space placement read wrong) |
| 2026-12-27 | `raw_assets/` kebab-case reorganization; unused game assets moved out of `godot-game/assets/` | Runtime tree ships only referenced assets (78 files); sources preserved for regeneration |
| 2026-12-27 | Dedicated fall-death cinematic (presentation only, skipped at speed/reduced) | Ravine deaths read clearly without touching termination timing |
| 2026-12-28 | Songbird reserved as future story character; frames moved to `raw_assets/` only, never spawned ambiently | Owner direction; ambient spawn was tried and removed |
| 2026-12-28 | ResponsiveCamera owns zoom/look-ahead/dead-zones (replacing fixed `vp.y/HEIGHT` zoom) | Hero size stays readable across desktop/tablet/portrait-ish aspects; canvas-stretch aware |
| 2026-12-28 | CanvasLayer sheets + code-driven `ParallaxController` with per-layer zoom influence (replacing Parallax2D scroll_scale + sideways copies) | Independent canvases use logical viewport units; sky/peaks stay registered under responsive zoom |
| 2026-12-28 | Cinematic chapter intro (4.2s, skippable, input-swallow) only on Human entry/restart + Watch restart; no sim steps during it | Story beat without simulation side effects; `9654fa5` extended it with the hero walk-in so the world is already moving when text fades |
| 2026-12-28 | Emblem numerals centred by shaped glyph-contour bounds (`Fantasy.numeral_offset`) | Optical centring for both `01` HUD and `I`/`၁` intro numerals |
| 2026-12-28 | HUD Restart buttons removed (Human top-right, Watch dock); restart remains via R key, pause menu, result dialog | Less clutter/mis-taps; Watch restart now preserves the selected policy |
| 2026-12-29 | `loading.tscn` is the main scene; threaded load → `main.tscn`; web defers to shell download tracking + `zawgyi-ready` | Real progress UI native; web exports are single-threaded so the shell owns download progress |
| 2026-12-29 | Fullscreen + display prefs bridged to the web shell JS API (`zawgyi*` functions/events); rotate overlay native-mobile in-game, web-shell in browser | Settings switch behaves identically in editor exports and browser |
| 2026-12-26 | Exports to sibling `builds/`; resources read-only, saves under `user://`; Makefile `check-godot` pins 4.8 | Pack validation deliberately distinguished from platform builds |

### 26. Discrepancy and known-issues register (2026-12-29)

Severity: 🔴 breaks a check / likely user-visible bug · 🟠 stale docs/tools that mislead · 🟡 minor/edge semantics.

| # | Sev | Item | Detail |
| --- | --- | --- | --- |
| 1 | 🔴 | `tests/game.gd` fails at HEAD | §24.2 line 126 Nil `result`. Success marker not printed. Needs a code fix (outside this docs change) |
| 2 | 🔴 | Victory audio likely silent | §19: `VictorySparkle`/`VictoryFanfare` have no streams; MP3s exist but are never loaded. Affects victory, fall-death chime, intro chime |
| 3 | 🟠 | Songbird path claimed in older sections + one code comment | Extracted frames are only in `raw_assets/creatures/` (§18.2); `forest_ambience.gd:17–18` comment still cites `assets/creatures/songbird-frame-*.png` |
| 4 | 🟠 | Flock scale changed again | 0.21/0.16 (Dec 26) → **0.16/0.12** (Dec 28 code); parenting now full CanvasLayer path with no Ambience fallback (§15, §18.1) |
| 5 | 🟠 | `VISUAL_OVERHAUL.md` is stale in at least 6 places | Intro "~2s" (now 4.2s); "grass-platform tiles (unchanged)" (now complete platforms §17); "three sideways copies per layer" (now single sheets §15); "ambient loops remain a gap" (loops implemented §19); waterfall coords x150/y352, x1075/y330 (now FALLS §16); "`himavanta-forest.png` remains on disk" in godot assets (not present there); `platform_decor` described active (disabled, §16); `foreground.gd` 1.12 vs FoliageFrame 1.15/z30 are different nodes — both exist. Treat `VISUAL_OVERHAUL.md` as historical-superseded; this update wins |
| 6 | 🟠 | `tools/process_terrain_assets.py` resurrects pruned tree | §21.2 — outputs target subdirs deleted 2026-12-27 |
| 7 | 🟠 | `tools/build_cliff_foundations.py` broken | §21.2 — all paths moved; `FileNotFoundError` if run |
| 8 | 🟠 | README "fresh checkout starts with Random" | `zawgyi-rl-platformer/README.md:72` wording vs reality: Random **plus** tracked bundled `q.json`/`dqn.json` (§6). README should be corrected in a separate docs change if desired |
| 9 | 🟠 | Root README layout incomplete | Omits `/Makefile`, `/.github/`, `/site/` (§1) |
| 10 | 🟡 | `learner()` unknown-algorithm fallthrough | §22.2 — any non-`q-learning` builds DQN via direct API |
| 11 | 🟡 | DQN `hiddenUnits` illusory | §22.2 — forward/backprop hardcode 2 hidden layers; `NETWORK` fixed |
| 12 | 🟡 | Manual checkpoint carries manual evaluation | §22.3 — `last` updated by manual eval flows into summary/final `evaluation`, while CSV/Selection ignore it |
| 13 | 🟡 | Export verification narrow | §22.4 — only steps/success/reward compared; reason/gaps/furthest may differ silently |
| 14 | 🟡 | Legacy conversion stamps current contract | §22.6 — mapping/simulation/schema not compared against legacy record |
| 15 | 🟡 | Patience literal `5` duplicated | Recorded in config, but break checks hardcode `5` (§22.3) |
| 16 | 🟡 | No Node version pin in legacy-web | No `engines`/`.nvmrc`; floors (22.12+ app, 26.4 offline/parity) in prose only (§23.1) |
| 17 | 🟡 | `zustand` unused; `vitest` under runtime deps | §23.1 |
| 18 | 🟡 | `observation-q.ts` "8 buckets" comments wrong | Actual height/vy buckets = 4 (§23.3) |
| 19 | 🟡 | `run-android.sh` boot message says 120s, loop allows ~240s; uninstall-on-mismatch destroys app data | §21.2 |
| 20 | 🟡 | `export-android.sh` password injection window | §21.2 — SIGKILL/power loss can strand secret in tracked preset |
| 21 | 🟡 | Pages cache key static; path-limited triggers | §21.4 — corrupt cache persists until key bump; Makefile/tools/legacy changes don't redeploy |
| 22 | 🟡 | Root Makefile delegation gap | `check-godot`/`check-platform` unreachable from repo root (§21.1) |
| 23 | 🟡 | Stale comments in terrain renderer | §17 (platform path, fixed-camera-Y claim) |
| 24 | 🟡 | Shipped-but-inert decor assets | `platform_decor.gd` disabled; grass/moss/vine PNGs ship unrendered (§16) — intentional-looking but undocumented until now |
| 25 | 🟡 | Stray artifacts | `.DS_Store` files inside `godot-game/assets/` (2 on disk; 80 files on disk vs 78 real), empty `godot-game/none/` dir, empty root `/scripts/`, `builds/parallax-review/capture.gd`, tracked `tools/terrain-seam-*.png` review images |
| 26 | 🟡 | Legacy offline JSON duplicates unread | §23.7 — `.data/offline-dqn/` format read by no current code; 3 identical runs |
| 27 | 🟡 | SQLite backup trap | §23.7 — WAL (2.0M) > main DB (576K); copy db+wal+shm or checkpoint first |

### 27. Protected data inventory (never delete/reset without explicit owner permission)

| Data | Where | Notes |
| --- | --- | --- |
| Legacy policy DB | `legacy-web/.data/policies.sqlite` **+ `-wal`/`-shm`** | 21 rows / 5 scopes (§23.7). Counts only in docs — browser IDs are session credentials; never dump them |
| Legacy offline JSONs | `legacy-web/.data/offline-dqn/` | 3 runs × best/final, legacy format |
| Tracked policies | `godot-game/policies/q.json`, `dqn.json` | Only tracked policy JSONs; all other `policies/*.json` gitignored |
| Source art | `raw_assets/**` (50 files) | Regeneration sources; runtime tree depends on their processed outputs |
| Training outputs | `ai-training/experiments/**`, checkpoints | Generated locally (gitignored); preserve failures/seeds/versions/budgets/configs when reporting |
| Signing material | `~/.android/zawgyi-release.password`, keystore (outside repo) | Injected transiently by `export-android.sh`; never commit secrets, keystores, or the injected preset state (§21.2) |
| Generated bulk | `godot-game/.godot/`, `godot-game/android/`, `builds/**`, `legacy-web/node_modules|dist` | All gitignored; regenerable, but `builds/` holds the only local Web/Android exports |

### 28. Manual verification checklist for the owner

Unverified by the 2026-12-29 automated run (§24.2) — each item needs eyes/ears/device:

1. **Chapter intro**: 4.2s timeline, letterbox/vignette, `entrance` walk-in (braking, footstep timing, camera frozen then released), skip by key/tap/click incl. held-input swallow, reduced-motion static path, intro on Human entry + Human restart + Watch restart (not on policy select).
2. **Loading**: native threaded progress (percent floors then rounds), web shell progress + `zawgyi-ready` handoff, failure message path, tiny-window layout fit.
3. **Camera/parallax**: hero size/look-ahead/dead zones at portrait-ish, 4:3, ultrawide and small windows; sky/peaks registration under zoom; canopy vertical registration; FoliageFrame edges; resize behaviour mid-episode.
4. **Flock/waterfall**: flock at current 0.16/0.12 scale on MountainsFar (accepted at 0.21/0.16 on Dec 26 — re-judge the reduction); waterfalls tracking ForestNear at Falls (148,378)/(1290,278) while scrolling; proximity audio fades.
5. **Audio**: everything in §19, especially whether VictorySparkle/Fanfare are silent (register #2); intro music dip/restore; pause/focus-out muting.
6. **HUD/menus**: emblem numeral centring (EN `01`, my digits), journey pulses at thresholds, dock/inspector overlap at compact sizes, touch discs at scaled sizes, rotate hint on a real portrait phone (native) and in mobile browser (shell).
7. **Platforms**: `make w` served page (file picker/paste import, audio autoplay policy), `make apk` on device/emulator (incl. install-over-existing signature behaviour), desktop presets, iOS/macOS/Windows/Linux exports + signing — pack validation alone does not prove these.
8. **Research**: long training runs (only 3000-step smoke scale is documented historically; Dec 26 short runs ended in timeout/fall — integration checks, not capability claims; never claim algorithm superiority from one run, compare at equal budgets/seeds and report failures).
9. **Tests**: fix `tests/game.gd:126` (register #1) and re-run; run legacy `npm run test:run` (minutes, incl. TF.js + benchmark) when legacy code is touched.

### 29. Source-of-truth map (where code wins)

| Concern | Authoritative file(s) |
| --- | --- |
| Current simulation physics/rewards/observation/actions | `godot-game/scripts/environment.gd` |
| Policy contract + validation + greedy inference | `godot-game/scripts/policy.gd`, `catalog.gd`, `Sim.CONTRACT` |
| Human Play / Watch AI / dialogs / settings / intro host | `godot-game/scripts/main.gd` |
| Chapter intro rendering/timeline | `godot-game/scripts/chapter_intro.gd` |
| Loading boot | `godot-game/scripts/loading.gd`, `scenes/loading.tscn`, `web/shell.html` |
| Camera | `godot-game/scripts/camera_controller.gd` |
| Parallax sheets | `godot-game/scripts/parallax_controller.gd`, `scenes/forest.tscn` |
| Terrain sprites | `godot-game/scripts/terrain/terrain_renderer.gd` |
| Ambience/FX tiers | `fx_config.gd`, `fx_textures.gd`, `forest_ambience.gd`, `hero_fx.gd`, `stone_fx.gd`, `foreground.gd` |
| Localization | `scripts/locales.gd` (Godot), `legacy-web/src/shared/i18n/` (legacy) |
| New training/evaluation/export/reports | `ai-training/{train,learning,dqn,bridge,evaluate,export_policy,report}.py` |
| Godot↔Python bridge | `godot-game/tools/bridge.gd`, `ai-training/bridge.py` |
| Legacy simulator/RL/persistence | `legacy-web/src/modules/**` (domain = truth, §23.2), `legacy-web/server/policy-storage.ts`, `legacy-web/tools/offline-dqn/` |
| Builds/deployment | Game `Makefile`, `tools/*.sh`, `export_presets.cfg`, `/.github/workflows/pages.yml`, `/site/` |
| Historical requirements/results | This file below (§"Preserved browser baseline") and `VISUAL_OVERHAUL.md` (stale — §26 #5) |

Working conventions reaffirmed (unchanged): keep game code/assets/tests/outputs
inside `zawgyi-rl-platformer/`; read the nearest `AGENTS.md` before editing;
smallest complete change; preserve user edits and research data; documentation
changes separate from code; never commit/push/rewrite history unless asked.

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
