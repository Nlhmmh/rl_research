# Project Context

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
- [Product requirements](#product-requirements)

## Setup

Use Node.js 22.12+ for the browser app and its SQLite policy service. For
the offline trainer, use Node 26.4, the version recorded in the trainer guide.
Run application commands from `zawgyi-rl-platformer/`.

```bash
cd zawgyi-rl-platformer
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

Keyboard mappings are defined in `zawgyi-rl-platformer/src/features/human-play/keyboard-controller.ts`.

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

From `zawgyi-rl-platformer`, install the app dependencies with `npm install` and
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

`zawgyi-rl-platformer/src/modules/game/domain/level.ts` centralizes geometry, physics constants, rewards, observation settings,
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
├── README.md                          GitHub project overview
├── PROJECT_CONTEXT.md                 Master project documentation
├── AGENTS.md                          Repository contribution instructions
├── .vscode/                           Editor settings and extension recommendations
└── zawgyi-rl-platformer/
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

The [Vite policy middleware](zawgyi-rl-platformer/server/policy-storage.ts)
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

Game art and branding live under `zawgyi-rl-platformer/public/assets/`.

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
| [Game domain](zawgyi-rl-platformer/src/modules/game/domain/) | Level, physics, reward and episode termination |
| [RL domain and application](zawgyi-rl-platformer/src/modules/reinforcement-learning/) | Observations and evaluation |
| [Algorithms](zawgyi-rl-platformer/src/modules/reinforcement-learning/infrastructure/algorithms/) | Q-learning, DQN and replay |
| [Trainer worker](zawgyi-rl-platformer/src/modules/reinforcement-learning/infrastructure/workers/trainer.worker.ts) | Browser training, evaluation and checkpoint saves |
| [Offline DQN trainer](zawgyi-rl-platformer/tools/offline-dqn/) | Python DQN, TypeScript simulator bridge, and direct SQLite saves |
| [Policy persistence](zawgyi-rl-platformer/src/modules/reinforcement-learning/infrastructure/persistence/checkpoints.ts) | Saved policies, compatibility and run manifest |

## Product requirements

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

Current reward settings are centralized in [the level configuration](zawgyi-rl-platformer/src/modules/game/domain/level.ts):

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
  [the reinforcement learning module](zawgyi-rl-platformer/src/modules/reinforcement-learning/).
- English/Burmese coverage remains a product requirement. Some diagnostic strings,
  chart headings, and statistics labels are currently English-only.
- Existing sprite poses are selected from action and time; physically accurate
  grounded/jump/fall animation selection remains a refinement.
