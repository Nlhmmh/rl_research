"""Fixed action traces are test inputs only. No gameplay controller uses these."""

import json
import subprocess
import time
from pathlib import Path
from bridge import Bridge


def compare(actions, snapshots, legacy=None):
    output = subprocess.check_output(
        ["node", str(Path(__file__).with_name("reference.mjs"))],
        text=True,
        input=json.dumps(dict(actions=actions, legacy=legacy)),
    )
    for i, (line, state) in enumerate(zip(output.splitlines(), snapshots, strict=True)):
        expected = json.loads(line)
        for field, value in expected.items():
            actual = state[field]
            if field == "obs":
                ok = all(abs(x - y) < 1e-10 for x, y in zip(value, actual, strict=True))
            elif isinstance(value, float):
                ok = abs(value - actual) < 1e-10
            else:
                ok = value == actual
            if not ok:
                raise ValueError((i, field, value, actual))


if __name__ == "__main__":
    actions = (
        [None]
        + [0] * 1201
        + [None]
        + [2] * 110
        + [None]
        + [1] * 35
        + [4] * 3
        + [3] * 55
        + [5] * 5
        + [None]
        + [5 if i in (60, 180, 315) else 2 for i in range(470)]
    )
    with Bridge() as bridge:
        t = time.perf_counter()
        states = [bridge.send(a) for a in actions]
        print(
            len(states),
            (time.perf_counter() - t) * 1e6 / len(states),
            "us per round trip",
        )
        compare(actions, states)
        print({(s["reason"], s["x"], s["steps"]) for s in states if s["done"]})
        assert {s["reason"] for s in states} == {"", "Timeout", "Fall", "Goal"}
