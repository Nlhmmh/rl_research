# Zawgyi: Quest for the Philosopher's Stone

An educational browser platformer inspired by Burmese mythology. Guide Zawgyi,
a Burmese alchemist, across Himavanta Forest to find the Philosopher's Stone.
Humans and AI agents play the same level. The game supports English and Burmese.

## Game modes

- **Human Play.** Use the keyboard to run and jump across three gaps.
- **Watch AI.** See how a saved policy plays, or try the random baseline for comparison.
- **Train AI.** Train independent Q-learning or deep Q-network (DQN) agents.
  Track how often they reach the goal and how quickly they finish.

## Quick start

Use Node.js 22.12 or later.

```bash
cd zawgyi-rl-platformer
npm install
npm run dev
```

Open the local address printed by Vite.

[Project documentation](PROJECT_CONTEXT.md) covers the controls, architecture,
reinforcement learning, offline training, and product requirements.
