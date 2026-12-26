"""Read-only conversion. Verify the entire greedy episode before publishing."""

import argparse
import base64
import json
import math
import subprocess
import sqlite3
from pathlib import Path
from tempfile import TemporaryDirectory
from bridge import Bridge
from learning import load, learner, evaluate, NETWORK, np


def convert(db: Path, identifier: str, contract: dict) -> tuple[dict, dict]:
    connection = sqlite3.connect(db.resolve().as_uri() + "?mode=ro", uri=True)
    try:
        rows = connection.execute(
            "SELECT value FROM policy_records WHERE key=?",
            ("zawgyi/checkpoint/" + identifier,),
        ).fetchall()
    finally:
        connection.close()
    if len(rows) != 1:
        raise ValueError("Expected a unique legacy run/agent/kind ID")
    raw = json.loads(rows[0][0])
    m = raw["metadata"]
    run, agent, kind = identifier.split("/")
    info = m["details"]
    recorded = info["evaluation"]
    if (
        m["schemaVersion"] != 1
        or m["id"] != identifier
        or kind != info["kind"]
        or m["levelId"] != contract["level"]
        or m["observationVersion"] != contract["observation"]
        or m["rewardVersion"] != contract["reward"]
    ):
        raise ValueError("Incompatible legacy metadata")
    p = dict(
        contract=contract,
        name=f"Legacy {agent} · {run[:12]}",
        id=identifier,
        algorithm=m["algorithm"],
        agent=agent,
        run=run,
        kind=kind,
        created=m["savedAt"],
        episodes=m["episode"],
        steps=info.get("totalSteps"),
        seed=info.get("seed"),
        evaluation=recorded,
        best=recorded if kind == "best" and recorded["success"] else None,
    )
    if m["algorithm"] == "q-learning":
        pairs = raw["policy"]["table"]
        p["table"] = dict(pairs)
        if len(p["table"]) != len(pairs):
            raise ValueError("Repeated Q key")
    elif m["algorithm"] == "dqn":
        model = raw["model"]
        layers = model["modelTopology"]["config"]["layers"]
        if [
            (
                layer["class_name"],
                layer["config"]["activation"],
                layer["config"]["units"],
            )
            for layer in layers
        ] != [("Dense", "relu", 64), ("Dense", "relu", 64), ("Dense", "linear", 6)]:
            raise ValueError("Unsupported topology")
        specs = model["weightSpecs"]
        packed = base64.b64decode(model["weightData"]["$arrayBuffer"], validate=True)
        values = np.frombuffer(packed, dtype="<f4")
        offset = 0
        p.update(network=NETWORK, weights=[])
        for spec, shape in zip(
            specs, [[8, 64], [64], [64, 64], [64], [64, 6], [6]], strict=True
        ):
            suffix = "/kernel" if len(shape) == 2 else "/bias"
            if (
                spec["shape"] != shape
                or spec["dtype"] != "float32"
                or not spec["name"].endswith(suffix)
            ):
                raise ValueError("Invalid weight layout")
            end = offset + math.prod(shape)
            p["weights"].append(values[offset:end].reshape(shape).tolist())
            offset = end
        if offset != values.size:
            raise ValueError("Unexpected weight data")
    return p, raw


def export(args):
    with Bridge() as env, TemporaryDirectory() as temp:
        legacy = None
        if args.database:
            if not args.id:
                raise ValueError("Provide --id run/agent/kind")
            p, legacy = convert(args.database, args.id, env.contract)
        else:
            p = load(env, args.checkpoint)
        path = Path(temp) / "candidate.json"
        path.write_text(json.dumps(p, allow_nan=False), encoding="utf8")
        load(env, path)
        result = evaluate(
            env,
            learner(env.contract, p["algorithm"], 0, p),
            verify=True,
            legacy=legacy,
        )
        original = p.get("evaluation")
        if original and (
            any(result[k] != original[k] for k in ("steps", "success"))
            or abs(result["reward"] - original["reward"]) > 1e-6
        ):
            raise ValueError("Recorded evaluation differs. Retraining required.")
        args.output.parent.mkdir(parents=True, exist_ok=True)
        with args.output.open("xb") as target:
            target.write(path.read_bytes())
        print(result)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description="Validate and export a deployment policy to a new file"
    )
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--checkpoint", type=Path)
    source.add_argument(
        "--database",
        type=Path,
        help="Legacy SQLite (read only, requires Node for parity)",
    )
    parser.add_argument("--id", help="Legacy metadata ID")
    parser.add_argument("--output", type=Path, required=True)
    try:
        export(parser.parse_args())
    except (
        subprocess.CalledProcessError,
        sqlite3.Error,
        KeyError,
        TypeError,
        ValueError,
        RuntimeError,
        OSError,
    ) as error:
        parser.error(str(error))
