# Zawgyi: Quest for the Philosopher's Stone

Guide a Burmese alchemist through five sections of Himavanta Forest.
**Play Game** uses `forest_story` (16 gaps). **Watch AI**, Python training
and evaluation use `forest_classic` (the original three gaps).
The optional [combat bridge](PROJECT_CONTEXT.md#arcane-bolt-and-combat-v1)
supports separate research clients. Existing agents stay on classic.

## Working directory

From the repository root, enter the game directory with
`cd zawgyi-rl-platformer`. All paths below start here unless a section
specifies another directory.

## Make commands

The game `Makefile` wraps setup, play, training, and every export. It
resolves Godot from `PATH`, else `/Applications/Godot.app/Contents/MacOS/Godot`,
and requires Godot **4.8** (`make check-godot` verifies this; run it from
this directory — the root `Makefile` delegates only the targets below,
not `check-godot`/`check-platform`). Override with `GODOT=…` and
`PYTHON=…` when the executables are named differently.

| Command | What it does |
| --- | --- |
| `make setup` | Check Godot 4.8, create `ai-training/.venv` + install Python deps, import Godot assets |
| `make run` | Launch the game fullscreen (no Python needed); extra flags via `RUN_ARGS="…"` |
| `make train` | Q-learning, 3000 steps, seed 11, 1 agent, with charts |
| `make train ALGORITHM=dqn STEPS=100000 AGENTS=2 SEED=11` | Override algorithm, per-agent step budget, agent count (1/2/4/8), seed |
| `make build` | Release export to `builds/Web/` (default platform) |
| `make build PLATFORM=macos` | `PLATFORM=` is `web` (default), `android`, `ios`, `macos`, `windows`, or `linux` |
| `make pack` | Resource ZIP only (`builds/<preset>/resources.zip`), no executable |
| `make apk` | Android APK to `builds/Android/Zawgyi.apk` (templates + Android SDK/JDK) |
| `make a` | Install + launch on a connected phone, else boot the emulator, build, and install |
| `make w` | Build the Web export and serve it at `http://localhost:8000` (`WEB_PORT=` to change) |
| `make help` | List targets and defaults |

The root `Makefile` delegates `setup run train build pack apk a w` (and
`help`), so the same commands work from the repository root too. Budgets in
`make train` are per agent. Training always enables charts via make; use
`python train.py --help` (in `ai-training/`) for evaluation intervals, warm
starts, and Manual checkpoints.

## Play

Use the [standard Godot editor](https://godotengine.org/download/) **4.8 stable**.
Import
`godot-game/project.godot` and press F5. Or use the Makefile: `make setup`
once, then `make run` launches the game fullscreen. To launch from a terminal
without make, run these commands from the game directory.

```sh
export GODOT=godot  # When Godot 4.8 is on PATH
# For a standard macOS installation, use the following instead
# export GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --version
"$GODOT" --headless --path godot-game --import
"$GODOT" --path godot-game
```

- **Opening story** plays every time you select **Play Game**. Tap, click or press
  Space, Enter or Right to advance. **Skip Story** or Escape ends the story.
  Watching or skipping saves progress. **Main menu → Settings → Replay Story**
  plays it again and starts a human game. Reduced motion keeps the narration
  over still illustrations and skips the chapter walk-in.
- **Tay Yi** meets Zawgyi when he lands beyond the second gap.
  Tap, click or press Space, Enter or Right to reveal a line, then again to
  advance. **Skip Dialogue** or Escape ends only the current encounter.
  Continue to the arch to meet Tay Yi again for **Courage**. Pass the first two shrines
  to meet Tay Yi again for **Trust** and **Determination**. Each shrine marks
  one trial complete. Tay Yi returns about four seconds beyond the third shrine.
  Falls preserve completed meetings and trials. A chapter restart resets both.
  Reduced motion keeps the bird perched and reveals whole lines immediately.
- **Play Game** uses A/D or arrows to move and W, Up or Space to jump.
  On a controller use the D-pad and the south button (Xbox A, PlayStation Cross).
  During story scenes and dialogue use A/Cross to advance and B/Circle
  to skip. Start pauses or resumes human play.
  English and Burmese hints introduce movement, jumping and holding Jump
  for extra height. After Tay Yi, the staff lights up and a casting hint
  follows. Touch hints point to the glowing button. Keyboard and controller
  hints appear below progress. Completed lessons stay cleared on
  retries and reset on a fresh chapter.
  Hold a direction and Jump through ascent for wide gaps. Release Jump
  early for a shorter hop. Release and press again for each jump. You can
  press just before landing or shortly after leaving a ledge. Touch controls appear on touch devices and Web.
  P or Escape pauses and resumes. R restarts the chapter and clears shrines.
  Cross a shrine on solid ground to activate it. Jump over thorn bushes. Keep
  running across cracked ledges and jump before they collapse
  (1.2 seconds for the first ledge, 0.8 seconds after that). The ancient tree branch
  offers another way past the wide thorns before Shrine 2.
  When debris falls, move clear of the marked landing spot. The boulder
  starts falling after 1.2 seconds. Falls and hazard deaths return you
  to the last active shrine or entrance and reset the hazards. Checkpoints last only for this run.
  See [Chapter I layouts](PROJECT_CONTEXT.md#chapter-i-layouts) for positions
  and policy compatibility.
- **Arcane Bolt** unlocks after the first Tay Yi conversation. Tap the staff
  beside Jump, press F or use the west face button (Xbox X, PlayStation Square).
  Each press fires once in the direction you face. You can move and jump
  while casting. For high Spirits, try jumping and casting together.
  The bolt leaves the staff after 0.15 seconds. A press in the final
  0.1 seconds of cooldown queues the next cast. The ring clears after 0.6 seconds. Spirits take two hits
  and Nagas take three. Retries restore enemies and keep the ability.
  The Guardian and environmental hazards are immune.
- **Forest enemies** turn to face you. Nagas hold their ground and
  Spirits approach within their patrol area. Jump over low Spirits and Nagas.
  Walk under high Spirits and time your next jump clear of their patrols.
  Touching an enemy returns you to your shrine and resets patrols.
- **Ancient Stone Guardian** awakens about five seconds beyond Tay Yi. Use Tay Yi’s
  conversation controls to advance or skip. A full restart resets the meeting.
- **Heart of the Forest** starts automatically after you walk about four
  seconds beyond the Guardian. Press Continue, Enter or Space to hear Tay Yi’s last words.
  Finishing or skipping her dialogue saves Chapter I and starts the
  18-second ending. Use Skip Story or Esc to go straight to the results.
  Skipping discovery before Continue still awards the Heart and opens
  the results directly.
  Replay Chapter starts a fresh run and keeps your saved relic.
  Chapter II is coming soon.
- **Debug Tools** is available in debug builds from the main menu or pause.
  Jump to a trial, sanctuary, checkpoint or individual event. These runs
  show DEBUG and leave campaign flags untouched. Restart and Replay Chapter
  start normal runs. Choose **Replay Ending Cinematic** to preview the ending.
  Journey time includes dialogue and excludes pauses and the ending.
- **Watch AI** offers a random baseline and available JSON policies. Choose a
  policy and press Start. Cycle 1×, 2× and 4×. Details shows the episode,
  Decision shows the last input and values, and History shows recorded results.
  The menu switches English and Burmese and toggles music.

The optional Python combat bridge reports simulation `story-combat-v3`.
It retains the combat-v1 actions and 67 observations. Patrol locations and
the route have changed. Keep comparisons within the same simulation version.

### Explore the expanded forest · Phase 4.3.3

In a Godot debug build, open **Debug Tools → Expanded terrain**. Choose
A1 for the entrance, C9 for the ruins, T12 for the tree, D22 for the dry
falls, D29 for the upper ravine or J37 for the empty arena. Hold jump through
the apex and release before the next jump. At the end of a high path, step
off the right lip and release direction to drop onto the bank below.

For a specific [atlas](CHAPTER_1_EXPANSION_PLAN.md#route-atlas) bank, raised
top or checkpoint, launch with its ID and select **Play Game**.

```sh
"$GODOT" --path godot-game -- --expanded=E12
```

Falls return to the selected start. The nine checkpoint positions are inactive.
This preview skips story, saves, hazards and combat. Its goal is a temporary
finish marker. Normal Play Game and Watch AI keep their original layouts.

## Train and evaluate

Use Python 3.10+ and the same Godot binary. Set `GODOT` to its absolute path if
it is not named `godot` on PATH. The editor can stay closed. From the game directory
on macOS or Linux, run the following. On Windows activate with
`.\.venv\Scripts\Activate.ps1` in PowerShell.

```sh
cd ai-training
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python train.py --algorithm q-learning --steps 3000 --seed 11 --charts
python train.py --algorithm dqn --steps 3000 --seed 11 --agents 2 --charts
```

These short runs check integration. A successful policy can take much longer.
Budgets apply per agent. `make train` is the short form of the commands above
(charts included; override with `ALGORITHM=`, `STEPS=`, `AGENTS=`, `SEED=`).
Use `python train.py --help` for output paths,
evaluation intervals, warm starts and Manual checkpoints. Replace the example
folder below with an agent folder printed by training. Stay in `ai-training/`
for the following commands.

```sh
run=experiments/RUN_ID/AI-1
python evaluate.py --policy "$run/checkpoints/final.json"
python export_policy.py --checkpoint "$run/checkpoints/final.json" --output ../godot-game/policies/example.json
python report.py "$run"
```

Training defaults to `ai-training/experiments/` inside this game even when
invoked from elsewhere. Explicit relative CLI paths, including `--output` and
`--checkpoints`, resolve from the shell's current directory.

Inspect the agent's `summary.json`, CSV logs and `charts/`. Best exists only
after a greedy success. Export requires a new filename. Reopen Watch AI to
scan bundled policies, or use Import or Paste JSON for a local copy.
Generated policy JSON stays out of Git (except the tracked bundled
`policies/q.json` and `policies/dqn.json`). A fresh checkout starts Watch AI
with Random plus those two bundled legacy Best policies.

For a legacy checkpoint, install the npm dependencies in `legacy-web/` and use a recent
Node with TypeScript support (tested with 26.4). From `ai-training`, use its
metadata ID in the following read-only conversion.

```sh
python export_policy.py --database ../legacy-web/.data/policies.sqlite --id RUN_ID/AI-1/best --output ../godot-game/policies/legacy.json
```

## Export

Install matching Godot 4.8 export templates separately. The Makefile drives
the presets in `godot-game/export_presets.cfg`: `make build` (Web by
default, `PLATFORM=android|ios|macos|windows|linux` to choose),
`make pack` for a resource ZIP without an executable, `make apk` for the
Android APK, `make a` to install/launch it, and `make w` to build and serve
the Web export at `http://localhost:8000`. In the editor, **Project → Export**
selecting a preset does the same. Presets write to `../builds/<platform>/`
relative to `godot-game/` (make creates the folder). Check the
policies directory for files intended for distribution.

- **Web** uses a single-thread preset. Export index.html and serve the folder
  over HTTP or HTTPS with its generated files.
- **Android** requires a configured Android SDK and JDK. Set your application
  ID and signing details, then export an APK or configure an AAB.
- **iOS** requires macOS and Xcode. Set your bundle ID and team, export the
  Xcode project and configure signing in Xcode.
- Desktop presets cover Linux, Windows and macOS. Resource packs were checked.
  Runnable platform exports and device testing remain outstanding.

## Legacy research baseline

The original browser game, including Train AI and its SQLite policies, remains
in `legacy-web/`. With Node 22.12+, start from the game directory.

```sh
cd legacy-web
npm install
npm run dev
```

Open the Vite URL. The database stays in `legacy-web/.data/policies.sqlite`.
See [project context](PROJECT_CONTEXT.md) for
the migration contract, verification and historical experiments.
