"""Plays one networked match between two private copies of the game on this PC.

    python tests/online_match.py [--stock host|join|both]

Both copies must report the same positions, health and meters at the start of every turn.
"""
import argparse, os, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOX = os.path.join(ROOT, ".sandbox")


def play(side, stock):
    home = os.path.join(BOX, "online", side)
    os.makedirs(os.path.join(home, ".sandbox"), exist_ok=True)
    for d in ("tests", "GearHUD"):
        shutil.rmtree(os.path.join(home, d), ignore_errors=True)
        shutil.copytree(os.path.join(ROOT, d), os.path.join(home, d))
    shutil.copy2(os.path.join(ROOT, "build_mod.ps1"), home)
    for f in os.listdir(BOX):
        if f == "stamp" or f.endswith((".exe", ".dll", ".pck")):
            shutil.copy2(os.path.join(BOX, f), os.path.join(home, ".sandbox"))
    cmd = [sys.executable, "tests/test_in_game.py", "tests/online_match.gd", "--timeout", "90"]
    cmd += ["--stock"] if stock in (side, "both") else []
    out = subprocess.run(cmd, cwd=home, env=dict(os.environ, GEAR_NET=side, GEAR_PORT="47811"), capture_output=True, text=True).stdout
    turns = open(os.path.join(home, ".sandbox", "shots", "turns.txt")).read().split("\n")[:-1]
    print("==", side, "\n" + "\n".join(l for l in out.split("\n") if l.startswith(("CHK FAIL", "CHK finished", "CHK online", "last steps", "exit"))))
    return turns, "online done" in out  # an exit message can land in the middle of the line


if __name__ == "__main__":
    a = argparse.ArgumentParser()
    a.add_argument("--stock", choices=("host", "join", "both"), help="which copy plays without GearHUD")
    a = a.parse_args()
    with ThreadPoolExecutor(2) as pool:
        (one, ok1), (two, ok2) = pool.map(play, ("host", "join"), (a.stock,) * 2)
    good = ok1 and ok2 and one == two and len(one) > 0
    print("turns", len(one), len(two), "PASS" if good else "FAIL")
    sys.exit(not good)
