"""Plot measured data, thinning large logs to bound plot memory."""

import argparse
import csv
from pathlib import Path
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt


def report(folder: Path):
    charts = folder / "charts"
    charts.mkdir(exist_ok=True)
    for log, fields in [
        (
            "training",
            dict(
                reward="Episode reward",
                average100="Mean reward (last 100 episodes)",
                success_rate="Cumulative exploratory success fraction",
                furthest="Training furthest x",
                epsilon="Epsilon",
                mean_loss="Mean episode DQN loss",
            ),
        ),
        (
            "evaluation",
            dict(
                reward="Greedy reward",
                steps="Steps to goal (greedy successes only)",
                furthest="Greedy furthest x",
                success="Greedy success (1) or failure (0)",
            ),
        ),
    ]:
        with (folder / (log + "_history.csv")).open() as f:
            stride = max(1, (sum(1 for _ in f) - 1) // 5000)
            f.seek(0)
            rows = [r for i, r in enumerate(csv.DictReader(f)) if i % stride == 0]
        for key, title in fields.items():
            points = [
                (
                    int(r.get("training_steps", r["steps"])),
                    float({"True": 1, "False": 0}.get(r[key], r[key])),
                )
                for r in rows
                if r[key] and (key != "steps" or r["success"] == "True")
            ]
            if points:
                fig, ax = plt.subplots()
                ax.plot(*zip(*points), ".-", color="#146154")
                ax.set(title=title, xlabel="Training steps")
                fig.tight_layout()
                fig.savefig(charts / f"{log}_{key}.png")
                plt.close(fig)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    report(parser.parse_args().folder)
