"""Learner state stays entirely in Python. Godot supplies both encodings."""

import json
from pathlib import Path

try:
    import numpy as np
except ImportError:
    raise SystemExit(
        "Install dependencies with python -m pip install -r requirements.txt"
    )
from dqn import DQN
from bridge import Bridge

CONFIG = {
    "q-learning": dict(
        alpha=0.1, gamma=0.95, epsilon=1, minEpsilon=0.05, epsilonDecay=0.997
    ),
    "dqn": dict(
        hiddenUnits=[64, 64],
        replayCapacity=20000,
        batchSize=32,
        updateEvery=4,
        targetUpdateEvery=250,
        learningRate=0.001,
        gamma=0.99,
        epsilon=1,
        minEpsilon=0.05,
        epsilonDecay=0.995,
    ),
}
NETWORK = "8x64:relu,64x64:relu,64x6:linear,input-major"


class QLearning:
    def __init__(self, actions: int, seed: int):
        self.table = {}
        self.actions = actions
        self.rng = np.random.default_rng(seed)
        self.config = CONFIG["q-learning"]
        self.epsilon = self.config["epsilon"]

    def act(self, key: str, explore: bool = True) -> int:
        if explore and self.rng.random() < self.epsilon:
            return int(self.rng.integers(self.actions))
        if not explore:
            row = self.table.get(key, [0.0] * self.actions)
            return row.index(max(row))
        row = self.table.setdefault(key, [0.0] * self.actions)
        largest = max(row)
        return int(self.rng.choice([i for i, v in enumerate(row) if v == largest]))

    def update(self, key: str, action: int, reward: float, nxt: str, done: bool):
        row = self.table.setdefault(key, [0.0] * self.actions)
        future = 0 if done else max(self.table.setdefault(nxt, [0.0] * self.actions))
        row[action] += self.config["alpha"] * (
            reward + self.config["gamma"] * future - row[action]
        )

    def finish_episode(self):
        self.epsilon = max(
            self.config["minEpsilon"], self.epsilon * self.config["epsilonDecay"]
        )


def learner(contract: dict, algorithm: str, seed: int, p: dict | None = None):
    actions = len(contract["actions"])
    if algorithm == "q-learning":
        q = QLearning(actions, seed)
        if p:
            q.table = p["table"]
        return q
    dqn = DQN(
        dict(
            actions=list(range(actions)),
            observationSize=len(contract["features"]),
            dqn=CONFIG["dqn"],
        ),
        seed,
    )
    if p:
        dqn.weights = [np.asarray(w, dtype=np.float32) for w in p["weights"]]
        dqn.target = [w.copy() for w in dqn.weights]
    return dqn


def parameters(agent) -> dict:
    if isinstance(agent, QLearning):
        return dict(table=agent.table)
    return dict(network=NETWORK, weights=[w.tolist() for w in agent.weights])


def load(env: Bridge, path: Path) -> dict:
    env.send(str(path.resolve()), "load")
    p = json.loads(path.read_text(encoding="utf8"))
    if p["contract"] != env.contract:
        raise ValueError("Incompatible simulator contract")
    return p


def evaluate(env: Bridge, agent, verify=False, legacy=None) -> dict:
    state = env.send(None, 1)
    actions = [None]
    trace = [state]
    while not state["done"]:
        q = isinstance(agent, QLearning)
        action = agent.act(state["key" if q else "obs"], False)
        if verify:
            actual = env.send("infer", 1)
            values = (
                agent.table.get(state["key"], [])
                if q
                else DQN.forward(
                    np.asarray(state["obs"], dtype=np.float32), agent.weights
                )[-1]
            )
            if action != actual["action"] or not np.allclose(
                values, actual["values"], atol=1e-4, rtol=1e-5
            ):
                raise ValueError(f"Inference differs at step {state['steps']}")
        state = env.send(action, 1)
        if legacy:
            actions.append(action)
            trace.append(state)
    if legacy:
        from tests.parity import compare

        compare(actions, trace, legacy)
    return {
        k: state[k] for k in ["success", "steps", "reason", "gaps", "furthest"]
    } | dict(reward=state["total"])
