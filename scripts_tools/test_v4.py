"""Run every Godot self-test on Windows in an isolated user profile."""

import argparse
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

PROJECT = Path(__file__).resolve().parents[1] / "game_project"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("godot", type=Path, help="Path to Godot 4.7.2")
    parser.add_argument("--logs", type=Path, default=PROJECT.parent / "snapshots/v4-tests")
    args = parser.parse_args()
    exe = args.godot.resolve()
    logs = args.logs.resolve()
    logs.mkdir(parents=True, exist_ok=True)
    if os.name != "nt":
        parser.error("This runner isolates Godot user data using Windows APPDATA.")
    total = 0
    failures = []
    scripts = sorted((PROJECT / "scripts").rglob("*Selftest.gd"))
    with tempfile.TemporaryDirectory(prefix="ming-v4-") as profile:
        env = dict(os.environ, APPDATA=profile, MING_V4_SHOTS="")
        for script in scripts:
            log = logs / (script.stem + ".log")
            scene = "res://" + script.relative_to(PROJECT).as_posix()
            command = [str(exe), "--headless", "--path", str(PROJECT),
                       "--log-file", str(log), "--script", scene]
            try:
                result = subprocess.run(command, env=env, timeout=150,
                                        stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
            except subprocess.TimeoutExpired:
                print(script.stem, "TIMEOUT", flush=True)
                failures.append(script.stem)
                continue
            text = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
            count = text.count("[PASS]") + text.count("[V11 SELFTEST] PASS")
            errors = re.findall(r"^.*(?:ERROR:|WARNING:|\[FAIL\]|SELFTEST\] FAIL|[1-9]\d* failed).*$", text, re.M)
            if result.returncode or not count or errors:
                failures.append(script.stem)
            total += count
            print(script.stem, result.returncode, count, *errors[:3], flush=True)
    print(f"{len(scripts)} suites, {total} checks passed, failed suites: {failures}")
    return int(bool(failures) or not scripts)


if __name__ == "__main__":
    sys.exit(main())
