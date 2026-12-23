"""Runs a test script inside a private copy of the game. Never touches the real install.

    python tests/test_in_game.py tests/smoke.gd [extra_mod.zip ...] [--gles2] [--timeout 90]
    python tests/test_in_game.py --source        unpack the game's scripts to .sandbox/source

Builds GearHUD.zip first. Screenshots land in .sandbox/shots. Steam is stubbed out and
the copy has its own user folder, so saves, settings and Steam status are untouched.
"""
import argparse, hashlib, os, shutil, struct, subprocess, sys

GAME = r"E:\SteamLibrary\steamapps\common\YourOnlyMoveIsHUSTLE"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOX = os.path.join(ROOT, ".sandbox")
if os.environ.get("GEAR_BOX"):  # a second copy of the game, to run tests side by side
    BOX = os.path.join(BOX, "box_" + os.environ["GEAR_BOX"])
PCK = os.path.join(GAME, "YourOnlyMoveIsHUSTLE.pck")
DRIVER = """extends Node
func _ready():
	var f = File.new()
	if f.open(OS.get_environment("HUD_DRIVE"), File.READ) != OK:
		return
	var s = GDScript.new()
	s.source_code = f.get_as_text()
	if s.reload() == OK:
		add_child(s.new())
	else:
		print("TEST SCRIPT DID NOT COMPILE")
"""


def entries(path):
    f = open(path, 'rb')
    assert f.read(4) == b'GDPC', 'not a bare pck'
    ver = struct.unpack('<4I', f.read(16))
    f.read(64)
    n = struct.unpack('<I', f.read(4))[0]
    out = []
    for _ in range(n):
        ln = struct.unpack('<I', f.read(4))[0]
        name = f.read(ln).rstrip(b'\0').decode('utf8', 'replace')
        off, size = struct.unpack('<QQ', f.read(16))
        f.read(16)
        out.append((name, off, size))
    return f, ver, out

def write_pck(out, files):
    names = sorted(files)
    pad = lambda n: n.encode() + b"\0" * (-len(n.encode()) % 4)
    start = (4 + 16 + 64 + 4 + sum(4 + len(pad(n)) + 32 for n in names) + 15) // 16 * 16
    with open(out, "wb") as w:
        w.write(b"GDPC" + struct.pack("<4I", 1, 3, 5, 1) + b"\0" * 64 + struct.pack("<I", len(names)))
        at = start
        for n in names:
            p, d = pad(n), files[n]
            w.write(struct.pack("<I", len(p)) + p + struct.pack("<QQ", at, len(d)) + hashlib.md5(d).digest())
            at += (len(d) + 15) // 16 * 16
        w.write(b"\0" * (start - w.tell()))
        for n in names:
            w.write(files[n] + b"\0" * (-len(files[n]) % 16))


def read_pck():
    f, _, es = entries(PCK)
    out = {}
    for name, offset, size in es:
        f.seek(offset)
        out[name] = f.read(size)
    return out


def make_sandbox():
    stamp = os.path.join(BOX, "stamp")
    current = str(os.path.getmtime(PCK))
    if os.path.exists(stamp) and open(stamp).read() == current:
        return
    print("Copying the game into .sandbox (once per game update)...")
    os.makedirs(BOX, exist_ok=True)
    for f in os.listdir(GAME):
        if f.endswith((".exe", ".dll")):
            shutil.copy2(os.path.join(GAME, f), BOX)
    files = read_pck()
    steam = files["res://Steam.gd"].decode("utf8")
    assert steam.count('if not Engine.has_singleton("Steam"):') >= 1, "Steam.gd changed; update the stub"
    files["res://Steam.gd"] = steam.replace('if not Engine.has_singleton("Steam"):', "if true:", 1).encode("utf8")
    files["res://ModOverride.gd"] = DRIVER.encode()  # an empty autoload in the game, used to host the test
    write_pck(os.path.join(BOX, "YourOnlyMoveIsHUSTLE.pck"), files)
    open(stamp, "w").write(current)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("script", nargs="?")
    a.add_argument("mods", nargs="*")
    a.add_argument("--gles2", action="store_true")
    a.add_argument("--stock", action="store_true", help="omit GearHUD for baseline measurements")
    a.add_argument("--timeout", type=int, default=90)
    a.add_argument("--source", action="store_true")
    a = a.parse_args()
    if a.source:
        for name, data in read_pck().items():
            if name.endswith((".gd", ".tscn", ".tres", ".gdshader")):
                p = os.path.join(BOX, "source", name.replace("res://", "").replace("..", "_"))
                os.makedirs(os.path.dirname(p), exist_ok=True)
                open(p, "wb").write(data)
        return print("Unpacked to .sandbox/source")
    make_sandbox()
    if not os.environ.get("GEAR_BOX"):  # side by side runs share one build made beforehand
        subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(ROOT, "build_mod.ps1")], check=True)
    mods, shots, user = (os.path.join(BOX, d) for d in ("mods", "shots", os.path.join("appdata", "YourOnlyMoveIsHUSTLE")))
    shutil.rmtree(mods, ignore_errors=True)
    for d in (mods, shots, user):
        os.makedirs(d, exist_ok=True)
    for z in ([] if a.stock else [os.path.join(ROOT, "GearHUD.zip")]) + a.mods:
        shutil.copy2(z, mods)
    open(os.path.join(user, "modded.json"), "w").write('{"modsEnabled":true,"lastLaunchOk":true}')
    drive = os.path.join(BOX, "run.gd")
    here = os.path.dirname(os.path.abspath(__file__))
    if os.path.exists(os.path.join(shots, "steps.txt")):
        os.remove(os.path.join(shots, "steps.txt"))
    open(drive, "w").write(open(os.path.join(here, "base.gd")).read() + "\n" + open(a.script).read())
    env = dict(os.environ, APPDATA=os.path.join(BOX, "appdata"), HUD_DRIVE=drive.replace("\\", "/"), HUD_SHOTS=shots.replace("\\", "/"))
    cmd = [os.path.join(BOX, "YourOnlyMoveIsHUSTLE.exe"), "--no-window", "--audio-driver", "Dummy"]
    if a.gles2:
        cmd += ["--video-driver", "GLES2"]
    try:
        r = subprocess.run(cmd, cwd=BOX, env=env, timeout=a.timeout, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        log, code = r.stdout, r.returncode
    except subprocess.TimeoutExpired as e:
        log, code = e.stdout or b"", "timed out"
    log = log.decode("utf8", "replace")
    open(os.path.join(BOX, "log.txt"), "w", encoding="utf8").write(log)
    for line in log.split("\n"):
        if any(k in line for k in ("CHK", "DRIVE", "SCRIPT ERROR", "GearHUD/", "Loaded ", "DID NOT COMPILE")):
            print(line.rstrip())
    if code not in (0, 1) and os.path.exists(os.path.join(shots, "steps.txt")):
        print("last steps:", open(os.path.join(shots, "steps.txt")).read().split("\n")[-4:])
    print("exit", code, "- full log in .sandbox/log.txt")


if __name__ == "__main__":
    main()
