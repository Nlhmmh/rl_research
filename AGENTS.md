# Repository guidelines

This file is for coding agents. It is read at the start of every task. Follow it
over generic advice; be specific and small in every change.

## 1. Purpose and scope

- This project is an **educational reinforcement-learning platformer** (Zawgyi
  crossing three gaps in Himavanta Forest), not a complex commercial game.
  Optimise for teaching, experimenting with, and visualising RL — not content scale.
- These rules apply to the whole repo. Almost all code lives in
  `zawgyi-rl-platformer/`; run app commands from there.
- The agent's job: implement the requested change correctly, with **no
  regressions**, minimal diff, and proportionate verification (see §13).

## 2. Source of truth

| Source | Role |
| --- | --- |
| `AGENTS.md` (this file) | Engineering rules for coding agents |
| `PROJECT_CONTEXT.md` | Architecture, requirements, RL theory, hyperparameters, reward tables |
| `README.md` | Public overview and quick-start only |
| Source code + config under `zawgyi-rl-platformer/` | **Actual current behaviour** |

- Read only the relevant sections of `PROJECT_CONTEXT.md` (use its Contents
  anchors); do not reload it wholesale each task.
- Code = what the app does today. Requirements in `PROJECT_CONTEXT.md` = what it
  should do. If they conflict, **report the discrepancy** — do not silently pick
  one, and do not "fix" unrelated docs (see §15).
- Never invent commands, APIs, or patterns that do not exist. Check
  `zawgyi-rl-platformer/package.json` before citing a command.

## 3. Non-negotiable rules

- **MUST** preserve existing functionality unless the task explicitly says otherwise.
- **MUST** keep the TypeScript simulator the single source of truth for physics,
  rewards, and termination. Never re-implement physics in Phaser or in Python.
- **MUST NOT** script movements to fake successful learning (no hard-coded routes).
- **MUST NOT** fabricate training statistics, evaluation results, or test outcomes.
- **MUST NOT** delete trained policies or `.data/policies.sqlite` without explicit permission.
- **MUST NOT** make unrelated changes, or silently change public interfaces,
  checkpoint formats, observation/action ordering, or saved-policy behaviour.
- If a change must break compatibility, say so, bump the version metadata (§8),
  and reject old checkpoints safely instead of loading them wrongly.

## 4. Mandatory workflow

1. Restate the change and its acceptance criteria in your head; note anything unclear.
2. Read the relevant doc sections and the existing implementation.
3. Identify affected modules, dependencies, and integration points.
4. List regression / compatibility risks (simulator, RL, checkpoints, workers, UI).
5. Choose the **smallest complete** implementation; reuse existing components.
6. Implement. Keep the diff focused; no drive-by refactors.
7. Review your own diff (`git diff`) before finishing.
8. Verify proportionately (§13). Report results honestly (§17).

Scale effort to size: a typo/one-line fix needs a skim, not a design doc. A
cross-module change needs steps 3–4 written down before you code. Do **not**
pause for user confirmation on routine, reversible decisions.

## 5. Architecture and boundaries

Larger structure is documented in `PROJECT_CONTEXT.md` §Architecture — do not
copy it here. Dependency direction: features → application/domain modules →
infrastructure. Domain logic MUST NOT import React, Phaser, or TensorFlow.js.

| Change area | Edit here |
| --- | --- |
| Physics, rewards, termination, level/timing constants | `src/modules/game/domain/` (`level.ts`, `physics.ts`, `environment.ts`) |
| Snapshots sent to rendering | `src/modules/game/application/snapshot.ts` |
| Phaser scene / canvas | `src/modules/game/infrastructure/phaser/scenes/`, `src/modules/game/presentation/` |
| Human keyboard/play | `src/features/human-play/` (`keyboard-controller.ts`, `humanGame.ts`) |
| Watch AI playback | `src/features/watch-ai/` (`watchGame.ts`) |
| Train AI screen/charts | `src/features/train-ai/` |
| Observations, DQN config | `src/modules/reinforcement-learning/domain/policies/` |
| Greedy evaluation | `src/modules/reinforcement-learning/application/evaluation.ts` |
| Q-learning / DQN / replay buffer | `src/modules/reinforcement-learning/infrastructure/algorithms/` |
| Checkpoints, SQLite client, IndexedDB migration | `src/modules/reinforcement-learning/infrastructure/persistence/` |
| Worker protocol/lifecycle/training loop | `src/modules/reinforcement-learning/infrastructure/workers/` |
| Training run coordination, save sequencing | `src/modules/training/application/trainGame.ts` |
| Policy storage API (dev/preview server) | `server/policy-storage.ts` (mounted in `vite.config.ts`) |
| Offline Python trainer | `tools/offline-dqn/` (`train.py`, `dqn.py`, `simulator.mjs`, `policy_store.py`) |
| Translations / shared UI | `src/shared/i18n/`, `src/shared/ui/` |

(All paths above are under `zawgyi-rl-platformer/` unless stated.)

- Extend existing modules rather than creating parallel implementations.
- Avoid circular dependencies, needless wrappers/abstractions, and singleton-itis.
- Phaser renders simulator snapshots; it owns no gameplay rules. React components
  own layout/state only — no training or simulation logic inside components.
  Controllers (`humanGame.ts`, `watchGame.ts`, `trainGame.ts`) coordinate and
  report via callbacks; dispose them on unmount.

## 6. Coding standards (TypeScript / React / Python)

- Strong typing; avoid `any` unless interfacing an untyped boundary, and narrow it.
- Small, focused functions/components; descriptive names; no arbitrary length limits.
- Reuse existing constants/config — no magic numbers, no duplicated logic. Put
  gameplay values in `level.ts` / `dqnConfig.ts`, not in components.
- Handle errors and edge cases explicitly (missing/incompatible checkpoint,
  worker failure, empty policy list). Consistent async handling; no floating promises.
- Comment only non-obvious *why* (RL invariants, ordering, disposal), not *what*.
- Match existing formatting (Prettier/ESLint configs in the app dir). Remove
  imports/variables your change made unused.

## 7. Game simulation rules

- Preserve determinism and fixed **1/60 s** steps in every mode (Human Play,
  Watch AI, Train AI, offline). Speed settings (1×/2×/4×/Max, headless) MUST NOT
  change physics, rewards, or termination — only how many steps run per frame.
- Preserve collision, episode termination (goal / fall / 1,200-step limit), and
  reset behaviour. Rendering stays independent of simulation rules.
- Centralise geometry/physics/reward/timing values in `domain/level.ts`.

## 8. Reinforcement learning rules

Detailed formulas/hyperparameters live in `PROJECT_CONTEXT.md` §Learning
configuration and §Reinforcement learning guide — reference, do not duplicate.

- Training explores (epsilon-greedy); **evaluation is greedy: exploration and
  learning OFF**, on a fresh episode, and MUST NOT mutate learner state
  (weights, Q-table, replay buffer, episode counters).
- Each agent (up to 8) owns an independent environment, policy, replay buffer,
  and episode state. Agents never share learning, collide, or interfere.
- Preserve observation feature order/dimensions and action order
  (idle, left, right, jump, jump-left, jump-right). Changing them is a breaking
  change: bump `OBSERVATION_VERSION`/`REWARD_VERSION` in `level.ts`.
- Do not change hyperparameters, reward function, observation encoding, or
  stopping rules (evaluate every 100 episodes + at budget; five non-improving
  evaluations after first success stops) unless the task requires it.
- Preserve checkpoint semantics: **Best** = first successful greedy policy,
  replaced only by a faster success; **Final** = policy at automatic end;
  **Manual** = Save button. Guard against reward exploitation/duplication
  (e.g. walking bonuses must not be re-collectable over the same ground).
- Headless and rendered training are logically identical; headless only drops
  rendering/snapshots. Label exploratory training success rates and greedy
  evaluation results separately. Never claim a policy is optimal/generalises —
  the benchmark covers one fixed level only.

## 9. Browser ↔ Python compatibility

The browser trainer (TensorFlow.js in workers) and offline trainer
(NumPy, `tools/offline-dqn/dqn.py`) MUST produce interchangeable checkpoints in
SQLite (`zawgyi-rl-platformer/.data/policies.sqlite`).

Before changing any shared learning behaviour, check impact on: observation/action
dimensions and ordering, network architecture (two 64-unit hidden layers) and
activations, rewards, evaluation, weight serialisation, checkpoint metadata,
compatibility versions, and SQLite rows. Python reaches the TS simulator only
via the Node bridge `tools/offline-dqn/simulator.mjs` — keep it that way.

- Validate level/observation/reward versions before loading (see
  `infrastructure/persistence/checkpoints.ts`); reject incompatible checkpoints
  with a clear error and disable them in the Watch AI picker.
- If a change affects only one runtime, do not touch the other.
- Loading saved weights ≠ restoring training state: Train AI "Load" starts a new
  run with fresh DQN replay/optimizer state. Preserve that distinction.

## 10. Workers and resource management

- Keep DQN optimisation inside Web Workers, off the React main thread. One
  worker per agent; preserve independent lifecycles and the protocol in
  `infrastructure/workers/protocol.ts`.
- Dispose workers, TensorFlow.js tensors/models, timers, listeners, and Phaser
  instances on stop/unmount. Guard against stale callbacks, races, and
  overlapping training runs.
- Throttle high-frequency stats/snapshot updates; avoid needless React re-renders
  and unbounded history growth. Mind cost with 8 simultaneous agents.

## 11. Persistence and data protection

- Never delete/reset `.data/policies.sqlite` without explicit permission; never
  run destructive DB migrations. Preserve run IDs, agent IDs, and the
  latest-manifest consistency (manifest published only after all agents save).
- Browser-trained policies are scoped by session cookie; offline policies use
  the shared `offline-local` scope and are served **only over loopback**
  (no forwarding headers). Preserve both.
- Wait for in-flight DQN updates before serialising a model (Save pauses first).
- Handle missing/invalid/incompatible records safely — show an empty/error state,
  don't crash. Older compatible policies must remain selectable in Watch AI.

## 12. UI/UX and localisation

- Reuse existing styles/components and preserve the Burmese-mythology visual
  identity and responsive layout (desktop charts right; narrow screens stack).
- Every screen state needs a clear loading/empty/error/success/disabled treatment
  where applicable; keep behaviour consistent across the three modes.
- New user-facing text goes through i18next (`src/shared/i18n/`) in English and
  Burmese — do not hard-code English strings. (Known exception: some stats/
  chart/diag labels are still English-only; don't add new ones.)
- Preserve keyboard controls and accessibility. No gratuitous animation that
  could hurt gameplay or training performance.

## 13. Testing and verification

Actual scripts (in `zawgyi-rl-platformer/package.json`): `dev`, `build`
(typecheck + Vite), `typecheck`, `lint`, `format`, `preview`, `test`
(Vitest watch), `test:run` (once, incl. the slow seeded Q-learning benchmark).
There is **no Python test suite** and no single-file test script — run one file
with e.g. `npx vitest run src/modules/game/domain/physics.test.ts`.

| Change | Verify with |
| --- | --- |
| UI styling | `lint`/`typecheck` if touched + manual steps for the owner |
| React components | `typecheck` + nearest `.test.tsx`/component tests if present |
| Physics / rewards / observations | Targeted tests: `physics.test.ts`, `rewards.test.ts`, `observation*.test.ts` |
| Learning algorithms | `DQNAgent`, `ReplayBuffer`, `QLearningAgent`, `evaluation` tests; seeded benchmark only for algorithm changes |
| Workers | `trainer.worker.test.ts` (lifecycle + message protocol) |
| Persistence | `checkpoints.test.ts`, `server/policy-storage.test.ts` (isolation, compatibility) |
| Python trainer | Manual/CLI run only; check checkpoint loads in Watch AI. No automated suite exists — say so |
| Documentation only | Check links/paths exist; no build needed |

- Run only checks relevant to the change; prefer targeted tests over the full
  suite. Add/update tests when behaviour changes. Never run long RL training
  (default 1,000,000 steps/agent) for unrelated changes.
- Report pre-existing failures separately from ones you introduced. Never claim
  a check passed unless you actually ran it successfully.
- Manual gameplay/visual testing is the owner's job: give concise steps instead
  of expensive browser automation.

## 14. Research reproducibility

- Keep the simulator deterministic; support seeded runs where the code already
  does (e.g. `train.py --seed`, seeded benchmark). Record config (seed, steps,
  algorithm, versions) when reporting experiments.
- Compare algorithms only under equal budgets/conditions; report failures as
  well as successes; never claim superiority from one run. Separate "verified"
  from "expected/theoretical" in your reply.

## 15. Token and command efficiency

- Read only relevant files/sections; search for a symbol before opening big files.
- Batch related reads/checks in one call; limit output to the useful slice.
- Don't re-read unchanged files, rescan the repo, or narrate every step.
- No temp scripts/docs without a clear purpose. Minimum sufficient verification.
- Efficiency never excuses skipping a needed correctness check.

## 16. Documentation and Git

- Update docs **only when explicitly requested**, in a separate change from code.
  Keep docs concise; don't duplicate content across `README.md` /
  `PROJECT_CONTEXT.md` / this file. Report discrepancies (§2); don't silently rewrite.
- Conventional Commits: `type(scope): description` (imperative, lowercase);
  `feat`, `fix`, `docs`; breaking change = `!` before `:` or a
  `BREAKING CHANGE:` footer.
- Never revert/overwrite unrelated user changes; no destructive git commands.
  Do not commit, push, or rewrite history unless explicitly asked.
- Never commit secrets, `node_modules/`, `dist/`, `.data/`, or experiment artifacts.

## 17. Reporting completion

Keep the final reply short. Include only sections that apply:

- **Summary:** what changed.
- **Changes:** important files/modules touched.
- **Verification:** checks actually run and their real results (incl. pre-existing failures).
- **Manual testing:** steps for the owner, if applicable.
- **Limitations:** unverified behaviour, assumptions, known gaps.
