"""Independent, seeded runs. A loaded checkpoint starts a new experiment."""

import argparse
import csv
import json
import time
import uuid
from collections import deque
from concurrent.futures import ProcessPoolExecutor
from datetime import datetime, timezone
from pathlib import Path
from bridge import Bridge
from learning import CONFIG, QLearning, evaluate, learner, load, parameters


def save(path: Path, data: dict):
    temp = path.with_suffix(".tmp")
    temp.write_text(json.dumps(data, allow_nan=False), encoding="utf8")
    temp.replace(path)


class Selection:
    def __init__(self):
        self.best = None
        self.stale = 0

    def update(self, result: dict) -> bool:
        if result["success"] and (
            not self.best or result["steps"] < self.best["steps"]
        ):
            self.best = result
            self.stale = 0
            return True
        if self.best:
            self.stale += 1
        return False


def train(args: argparse.Namespace, index: int):
    agent_id = f"AI-{index + 1}"
    seed = args.seed + index
    folder = args.output / args.run / agent_id
    folder.mkdir(parents=True)
    checkpoints = (
        args.checkpoints / args.run / agent_id
        if args.checkpoints
        else folder / "checkpoints"
    )
    checkpoints.mkdir(parents=True)
    with (
        Bridge() as env,
        (folder / "training_history.csv").open("w", newline="") as training,
        (folder / "evaluation_history.csv").open("w", newline="") as evaluation,
    ):
        source = load(env, args.load) if args.load else None
        if source and source["algorithm"] != args.algorithm:
            raise ValueError("Warm start algorithm mismatch")
        agent = learner(env.contract, args.algorithm, seed, source)
        tabular = isinstance(agent, QLearning)
        config = dict(
            **CONFIG[args.algorithm],
            budget=args.steps,
            everyEpisodes=args.interval,
            patience=5,
            evaluation="fresh greedy",
            agents=args.agents,
            source=source["id"] if source else None,
        )
        metadata = dict(
            contract=env.contract,
            run=args.run,
            agent=agent_id,
            seed=seed,
            algorithm=args.algorithm,
            config=config,
        )
        save(folder / "config.json", metadata)
        log = csv.writer(training)
        log.writerow(
            [
                "episode",
                "steps",
                "reward",
                "average100",
                "success",
                "success_rate",
                "furthest",
                "epsilon",
                "mean_loss",
            ]
        )
        greedy = csv.writer(evaluation)
        greedy.writerow(
            [
                "episode",
                "training_steps",
                "success",
                "steps",
                "reward",
                "furthest",
                "reason",
            ]
        )
        recent = deque(maxlen=100)
        evaluations = deque(maxlen=10)
        selection = Selection()
        episode = wins = updates = 0
        loss = 0.0
        last = None
        start = time.perf_counter()
        state = env.send()

        def summary():
            seconds = time.perf_counter() - start
            return dict(
                **metadata,
                steps=steps,
                episodes=episode,
                seconds=round(seconds, 4),
                throughput=round(steps / seconds),
                epsilon=agent.epsilon,
                rewards=list(recent)[-10:],
                success_rate=wins / episode if episode else None,
                evaluations=list(evaluations),
                evaluation=last,
                best=selection.best,
            )

        def checkpoint(kind: str):
            data = summary()
            data.update(
                id=f"{args.run}/{agent_id}/{kind}",
                name=f"{args.run} · {agent_id}",
                kind=kind,
                created=datetime.now(timezone.utc).isoformat(),
                **parameters(agent),
            )
            save(checkpoints / (kind + ".json"), data)

        for steps in range(1, args.steps + 1):
            action = agent.act(state["key" if tabular else "obs"])
            nxt = env.send(action)
            done = nxt["done"]
            if tabular:
                agent.update(state["key"], action, nxt["reward"], nxt["key"], done)
            else:
                agent.replay.add(state["obs"], action, nxt["reward"], nxt["obs"], done)
                if (steps - 1) % agent.config["updateEvery"] == 0:
                    value = agent.train_batch()
                    if value is not None:
                        loss += value
                        updates += 1
            state = nxt
            if done:
                episode += 1
                wins += int(state["success"])
                recent.append(state["total"])
                agent.finish_episode()
                log.writerow(
                    [
                        episode,
                        steps,
                        state["total"],
                        sum(recent) / len(recent),
                        int(state["success"]),
                        wins / episode,
                        state["furthest"],
                        agent.epsilon,
                        loss / updates if updates else None,
                    ]
                )
                loss = 0.0
                updates = 0
            at_budget = steps == args.steps
            manual = steps == args.manual_at
            scheduled = at_budget or (done and episode % args.interval == 0)
            if scheduled or manual:
                last = evaluate(env, agent) | dict(
                    episode=episode, training_steps=steps
                )
                if scheduled:
                    evaluations.append(
                        [
                            steps,
                            last["success"],
                            last["steps"],
                            round(last["reward"], 3),
                        ]
                    )
                    greedy.writerow(
                        [
                            episode,
                            steps,
                            last["success"],
                            last["steps"],
                            last["reward"],
                            last["furthest"],
                            last["reason"],
                        ]
                    )
                    if selection.update(last):
                        checkpoint("best")
                if manual:
                    checkpoint("manual")
                training.flush()
                evaluation.flush()
            if steps % 10000 == 0 or at_budget or selection.stale >= 5:
                print(
                    json.dumps(
                        dict(
                            algorithm=args.algorithm,
                            agent=agent_id,
                            episode=episode,
                            steps=steps,
                            budget=args.steps,
                            epsilon=agent.epsilon,
                            latest=recent[-1] if recent else None,
                            average=sum(recent) / len(recent) if recent else None,
                            success_rate=wins / episode if episode else None,
                            greedy=last,
                            best=selection.best,
                            furthest=state["furthest"],
                            seconds=round(time.perf_counter() - start, 2),
                            throughput=round(steps / (time.perf_counter() - start)),
                        )
                    ),
                    flush=True,
                )
            if at_budget or selection.stale >= 5:
                break
            if done:
                state = env.send()
        checkpoint("final")
        save(
            folder / "summary.json",
            summary()
            | dict(stop="budget" if at_budget else "patience", last_state=state),
        )
    return folder


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--algorithm", choices=CONFIG, required=True)
    parser.add_argument("--steps", type=int, default=1000000)
    parser.add_argument("--agents", type=int, choices=[1, 2, 4, 8], default=1)
    parser.add_argument(
        "--interval", type=int, default=100, help="Completed episodes per evaluation"
    )
    parser.add_argument("--seed", type=int, default=11)
    parser.add_argument(
        "--output",
        type=Path,
        default=Path(__file__).resolve().parent / "experiments",
        help="Experiment directory (default: experiments beside train.py)",
    )
    parser.add_argument("--checkpoints", type=Path)
    parser.add_argument(
        "--load",
        type=Path,
        help="Warm start from a policy, fresh counters and optimizer",
    )
    parser.add_argument(
        "--manual-at", type=int, help="Save a Manual policy at this training step"
    )
    parser.add_argument("--charts", action="store_true")
    args = parser.parse_args()
    if (
        args.seed < 0
        or args.interval < 1
        or not 1 <= args.steps <= 50000000
        or (args.manual_at is not None and not 1 <= args.manual_at <= args.steps)
    ):
        parser.error("Invalid seed, interval, budget (1–50000000), or manual step")
    args.run = (
        datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S")
        + "-"
        + uuid.uuid4().hex[:8]
    )
    try:
        if args.agents == 1:
            paths = [train(args, 0)]
        else:
            with ProcessPoolExecutor(args.agents) as pool:
                paths = list(pool.map(train, [args] * args.agents, range(args.agents)))
        for folder in paths:
            print(folder)
            if args.charts:
                from report import report

                report(folder)
    except (ValueError, RuntimeError, OSError, ImportError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
