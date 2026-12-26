import copy
import json
import tempfile
import unittest
from pathlib import Path

from bridge import Bridge
from learning import QLearning, evaluate, learner, load, parameters, np
from train import Selection


class TrainingTests(unittest.TestCase):
    def test_q_learning(self):
        agent = QLearning(6, 1)
        self.assertEqual(agent.act("a", False), 0)
        self.assertEqual(agent.table, {})
        agent.update("a", 1, 3, "b", True)
        agent.update("b", 3, 2, "a", False)
        self.assertAlmostEqual(agent.table["b"][3], 0.1 * (2 + 0.95 * 0.3))
        agent.table["a"][2] = agent.table["a"][1]
        self.assertEqual(agent.act("a", False), 1)
        agent.finish_episode()
        self.assertAlmostEqual(agent.epsilon, 0.997)

    def test_selection(self):
        selection = Selection()
        self.assertFalse(selection.update(dict(success=False, steps=2)))
        self.assertEqual(selection.stale, 0)
        self.assertTrue(selection.update(dict(success=True, steps=500)))
        for _ in range(5):
            self.assertFalse(selection.update(dict(success=True, steps=500)))
        self.assertEqual(selection.stale, 5)
        self.assertTrue(selection.update(dict(success=True, steps=499)))
        self.assertEqual(selection.stale, 0)

    def test_bridge(self):
        with Bridge() as env:
            env.send(2)
            self.assertEqual(env.send(0, 1)["steps"], 1)
            with self.assertRaises(ValueError):
                env.send(6)
            self.assertEqual(env.send(1)["steps"], 2)
        self.assertEqual(env.process.returncode, 0)

    def test_replay_and_target(self):
        with Bridge() as env:
            agent = learner(env.contract, "dqn", 2)
            obs = env.send()["obs"]
            original = agent.target[0].copy()
            self.assertIsNone(agent.train_batch())
            for _ in range(agent.config["batchSize"]):
                agent.replay.add(obs, 2, 1, obs, False)
            self.assertGreater(agent.train_batch(), 0)
            self.assertFalse(np.array_equal(original, agent.weights[0]))
            np.testing.assert_array_equal(original, agent.target[0])
            agent.updates = agent.config["targetUpdateEvery"] - 1
            agent.train_batch()
            np.testing.assert_array_equal(agent.weights[0], agent.target[0])
            self.assertFalse(np.shares_memory(agent.weights[0], agent.target[0]))

    def test_deployment(self):
        with Bridge() as env, tempfile.TemporaryDirectory() as folder:
            for algorithm in ("q-learning", "dqn"):
                agent = learner(env.contract, algorithm, 11)
                if algorithm == "q-learning":
                    agent.update(env.send()["key"], 2, 1, "unused", True)
                model = copy.deepcopy(parameters(agent))
                path = Path(folder) / "policy.json"
                p = dict(
                    algorithm=algorithm,
                    contract=env.contract,
                    kind="final",
                    run="r",
                    agent="a",
                    name="test",
                    created="2026-01-01",
                    id="test",
                    **model,
                )
                path.write_text(json.dumps(p))
                load(env, path)
                before = copy.deepcopy(agent.rng.bit_generator.state)
                evaluate(env, agent, verify=True)
                self.assertEqual(before, agent.rng.bit_generator.state)
                self.assertEqual(model, parameters(agent))
                self.assertEqual(agent.epsilon, 1)
                if algorithm == "dqn":
                    self.assertEqual(agent.replay.size, 0)
                    p["weights"][0].pop()
                else:
                    p["table"]["invalid"] = [0] * 6
                path.write_text(json.dumps(p))
                with self.assertRaises(ValueError):
                    load(env, path)
