# Reinforcement learning games

This monorepo hosts independent games and experiments for studying how agents
learn to play. Each game keeps its own dependencies, assets, tests, research
notes and build configuration.

## Available games

| Game | Challenge | Technologies |
| --- | --- | --- |
| [Zawgyi: Quest for the Philosopher's Stone](zawgyi-rl-platformer/README.md) | Cross three gaps in Himavanta Forest or watch a trained agent attempt the level. | Godot 4.8 and GDScript, Python and NumPy, with a historical React, TypeScript and Phaser implementation |

## Repository layout

```text
.
├── README.md
├── AGENTS.md
├── Makefile                Delegates setup/run/train/build/pack/apk/a/w to the game
├── .gitignore
├── .vscode/
├── .github/workflows/      GitHub Pages web deployment
├── site/                   Pages landing page
└── zawgyi-rl-platformer/
    ├── README.md
    ├── AGENTS.md
    ├── PROJECT_CONTEXT.md  (+ PROJECT_CONTEXT_BACKUP.md: pre-restructure snapshot)
    ├── Makefile            Game commands; see the game README
    ├── godot-game/
    ├── ai-training/
    ├── legacy-web/
    └── builds/             Local exports
```

Start with the game's README for setup and commands — its Make section
documents `setup`, `run`, `train`, `build`, `pack`, `apk`, `a`, and `w`
with their variables, and the same targets work from this root via the
delegating `Makefile` (`check-godot`/`check-platform` run only inside the
game directory). The
[Zawgyi project context](zawgyi-rl-platformer/PROJECT_CONTEXT.md) covers
architecture, evaluation and verified results. New games belong in sibling
directories with their own instructions.
