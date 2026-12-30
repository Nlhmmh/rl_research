"""One Godot process per learner with isolated training and evaluation states."""

import json
import os
import subprocess
from pathlib import Path
from queue import Queue, Empty
from threading import Thread

GAME = Path(__file__).resolve().parents[1] / "godot-game"


class Bridge:
    def __init__(self, *, combat_v1: bool = False) -> None:
        self.combat_v1 = combat_v1

    def __enter__(self):
        self.lines = Queue()
        self.process = subprocess.Popen(
            [
                os.environ.get("GODOT", "godot"),
                "--headless",
                "--path",
                str(GAME),
                "--script",
                "res://tools/bridge.gd",
                *(["--", "--combat-v1"] if self.combat_v1 else []),
            ],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            text=True,
            encoding="utf8",
        )
        Thread(target=self.read, daemon=True).start()
        try:
            self.contract = self.receive()
            return self
        except BaseException:
            self.close()
            raise

    def read(self):
        for line in self.process.stdout:
            if line.startswith("{"):
                self.lines.put(line)
        self.lines.put(None)

    def receive(self):
        try:
            line = self.lines.get(timeout=15)
        except Empty as error:
            raise RuntimeError("Godot bridge timed out") from error
        if not line:
            raise RuntimeError("Godot stopped. Check GODOT and script errors.")
        result = json.loads(line)
        if "error" in result:
            raise ValueError(result["error"])
        return result

    def send(self, action=None, index=0):
        self.process.stdin.write(json.dumps([index, action], allow_nan=False) + "\n")
        self.process.stdin.flush()
        return self.receive()

    def close(self):
        try:
            self.process.stdin.close()
            self.process.wait(timeout=2)
        except (BrokenPipeError, subprocess.TimeoutExpired):
            self.process.kill()
            self.process.wait()
        self.process.stdout.close()

    def __exit__(self, *args):
        self.close()
