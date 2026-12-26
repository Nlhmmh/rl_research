import argparse
import json
from pathlib import Path
from bridge import Bridge
from learning import learner, load, evaluate

if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description="Greedy evaluation with Godot inference parity checks"
    )
    parser.add_argument("--policy", type=Path, required=True)
    args = parser.parse_args()
    try:
        with Bridge() as env:
            p = load(env, args.policy)
            print(
                json.dumps(
                    evaluate(
                        env, learner(env.contract, p["algorithm"], 0, p), verify=True
                    )
                )
            )
    except (OSError, RuntimeError, ValueError) as error:
        parser.error(str(error))
