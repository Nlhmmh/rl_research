# Zawgyi: Quest for the Philosopher's Stone

Guide a Burmese alchemist across three gaps in Himavanta Forest. Play the game
or watch a policy attempt the same level. Python handles training separately.

## Working directory

From the repository root, enter the game directory with
`cd zawgyi-rl-platformer`. All paths below start here unless a section
specifies another directory.

## Play

Use the [standard Godot editor](https://godotengine.org/download/) **4.8 stable**.
Import
`godot-game/project.godot` and press F5. To launch from a terminal,
run these commands from the game directory.

```sh
export GODOT=godot  # When Godot 4.8 is on PATH
# For a standard macOS installation, use the following instead
# export GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --version
"$GODOT" --headless --path godot-game --import
"$GODOT" --path godot-game
```

- **Play Game** uses A/D or arrows to move and W, Up or Space to jump.
  Hold a direction while jumping. Touch controls appear on touch devices and Web.
  P or Escape pauses and resumes. R restarts.
- **Watch AI** offers a random baseline and available JSON policies. Choose a
  policy and press Start. Cycle 1×, 2× and 4×. Details shows the episode,
  Decision shows the last input and values, and History shows recorded results.
  The menu switches English and Burmese and toggles music.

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
Budgets apply per agent. Use `python train.py --help` for output paths,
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
Generated policy JSON stays out of Git. A fresh checkout starts with Random.

For a legacy checkpoint, install the npm dependencies in `legacy-web/` and use a recent
Node with TypeScript support (tested with 26.4). From `ai-training`, use its
metadata ID in the following read-only conversion.

```sh
python export_policy.py --database ../legacy-web/.data/policies.sqlite --id RUN_ID/AI-1/best --output ../godot-game/policies/legacy.json
```

## Export

Install matching Godot 4.8 export templates separately. In **Project → Export**,
select a preset. Presets write to `../builds/<platform>/` relative to
`godot-game/`. Create the platform folder if needed. Check the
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
