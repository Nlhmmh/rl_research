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
├── .gitignore
├── .vscode/
└── zawgyi-rl-platformer/
    ├── README.md
    ├── AGENTS.md
    ├── PROJECT_CONTEXT.md
    ├── godot-game/
    ├── ai-training/
    ├── legacy-web/
    └── builds/             Local exports
```

Start with the game's README for setup and commands. The
[Zawgyi project context](zawgyi-rl-platformer/PROJECT_CONTEXT.md) covers
architecture, evaluation and historical results. New games belong in sibling
directories with their own instructions.
