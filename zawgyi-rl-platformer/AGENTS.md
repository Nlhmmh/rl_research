# Zawgyi development guidelines

These rules supplement the [repository guidelines](../AGENTS.md).
Paths here are relative to the game directory, `zawgyi-rl-platformer/`.

## Current systems and scope

- Read the relevant part of PROJECT_CONTEXT.md and inspect the implementation
  before editing. Report discrepancies. README.md is the quick start.
- Godot 4.8 GDScript in `godot-game/` owns Human Play, Watch AI and the only
  current simulator, `scripts/environment.gd`. Keep both modes independent of
  Python, Node, databases and network access. Keep training out of the game.
- Python in `ai-training/` owns all new training, evaluation coordination,
  experiments and deployment export. Reuse the headless Godot process. Never
  reproduce the physics, rewards or state encoding in Python.
- `legacy-web/` is the preserved browser research baseline with its
  own TypeScript simulator, Train AI and offline DQN trainer. Keep it independently
  runnable. Its existing SQLite database, policies and results are protected.
  Never delete policies, reset data, run destructive migrations or expose
  browser session data. Preserve cookie isolation and offline loopback scope.

## Game and interoperability

- Use typed GDScript, explicit preloads, small scenes and Control nodes.
  Render simulation state. Keep camera, animation and UI out of simulation.
  Preserve explicit 1/60 s steps and independent resets in every path.
  Human Play has unlimited time. Classic AI stops on goal, fall or step 1,200. Combat-v1 allows 6,000 steps.
- Human Play selects `Sim.new(Sim.STORY, Sim.HUMAN_V2)`. Keep held jump,
  release cuts, grace windows and faster casts on that profile. Keep the
  default story constructor compatible with combat-v1. Run the full-hold
  routes for human and combat, the P11 lookout and simultaneous jump/cast checks in `tests/game.gd` after changes.
- Keep Chapter I hazards in `godot-game/scripts/forest_hazards.gd` and their
  presentation in `godot-game/scripts/hazard_view.gd`. Only story creates
  hazard state. Keep fixed-tick patrols in `scripts/forest_patrol.gd` and
  their sprites in `scripts/enemy_view.gd`. Keep the guardian in human
  presentation only. Never append story sensors to classic observations.
  Verify the route, retries and classic policies with
  `tests/game.gd` after changing placements or timings.
- Keep story combat in `scripts/arcane_bolt.gd` and patrol HP in
  `scripts/forest_patrol.gd`. Render events in `scripts/bolt_view.gd`.
  Preserve unlock on checkpoint retries and clear live shots. Award no
  damage or defeat rewards. Use the opt-in combat-v1 bridge for expanded
  actions and observations. The current story simulation is `story-combat-v3`.
  Bump the simulation revision for incompatible terrain, trap or patrol changes.
  Keep the optional P11 lookout separate from the 16 mandatory gap credits.
  Keep classic training and deployment separate.
- Route grounded human encounters through `main.gd`’s `_dispatch_story()`.
  Keep banners, skip handling, journey timing and debug jumps outside the
  simulator. Keep debug actions gated by `OS.is_debug_build()` and exclude
  debug and AI sessions from campaign writes. When changing the final path,
  check speed-derived triggers, terrain joins, HUD endpoint and story goal.
- Keep the Compatibility renderer, landscape controls, focus reset, keyboard
  and multitouch. Check desktop and compact layouts. Route text through
  TranslationServer with English and Burmese support. Keep font licenses.
  Dispose screens, callbacks and audio. Throttle dashboard updates.
- Keep platform exports under `builds/`. Keep resources read-only and save imports/settings under user://. Treat
  imported JSON as untrusted. Validate the complete contract, parameters and
  metadata before use. Change versions for incompatible changes and reject
  mismatches safely. Preserve ordered features, six action IDs, Q keys and
  input-major 8–64–64–6 ReLU/ReLU/linear weights.
- Use seeded independent learners, replay, optimizer and environment state.
  No scripted success or invented metrics. Prevent repeated reward collection.
  Keep exploration and greedy results separate. Greedy evaluation starts
  fresh, resolves ties by first index and must leave the learner untouched.
- Evaluate every 100 completed episodes by default and at budget. Best starts
  at first success and improves only on faster success. Stop after five
  consecutive non-improvements after success or at budget. Save Final at
  automatic end and Manual only on request. Warm starts reset training state.
- Use Python type hints, bounded histories and explicit process cleanup.
  Preserve failures, seeds, versions, budgets and configurations. Avoid
  unrequested dependencies, SDKs, signing secrets or export templates.

## Chapter I terrain preview

Keep `forest_story_expanded_v1` debug-only with explicit HUMAN_V2. Use
`godot-game/scripts/expanded_layout.gd` for bank, raised top, save and arena
coordinates. Preserve the original story indices, LOOKOUT and combat bridge.
Keep artwork registration in `terrain/expanded_art.gd` under the scripts
directory. Only the atlas defines collision. Keep the two bridge pieces and
three corruption groups independently removable. Do not infer checkpoint
activation, story progress or Guardian state from preview markers.

Run `godot --headless --path godot-game --script tests/expanded.gd --quit-after 15`
for route and preview changes, alongside the existing game checks. Require
`Expanded routes and preview passed` and no script errors.

## Verification

Run relevant commands from the game directory with Godot on PATH. If using
a custom executable set GODOT for Python and invoke that binary for game tests.

```sh
godot --headless --path godot-game --import
godot --headless --path godot-game --script tests/game.gd --quit-after 60
cd ai-training
python -m unittest discover -s tests
python -m tests.parity
```

Require the game success marker and inspect script errors. The parity test
requires Node with TypeScript support. Legacy DQN conversion also needs the npm dependencies in `legacy-web/`. For Python changes run a short seeded
CLI smoke test and check deployed inference. Never run long experiments for
routine checks. For legacy changes check package.json and run targeted Vitest
tests from `legacy-web/`. Keep strict TypeScript and worker isolation.
For docs check paths and commands. Leave visual, gameplay and device checks
to the owner with concise steps. Distinguish pack validation from platform
builds. Never claim an unverified result.

## Research reproducibility

- Keep the simulator deterministic; support seeded runs where the code already
  does (e.g. `train.py --seed`, seeded benchmark). Record config (seed, steps,
  algorithm, versions) when reporting experiments.
- Compare algorithms only under equal budgets/conditions; report failures as
  well as successes; never claim superiority from one run. Separate "verified"
  from "expected/theoretical" in your reply.
