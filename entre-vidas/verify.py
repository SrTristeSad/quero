"""Run each regression suite in a fresh process, then optionally package."""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
SUITES = ("tests.lua", "tests_stability.lua", "tests_ui.lua", "tests_touch.lua", "tests_art.lua")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lua", help="Lua 5.1+, LuaJIT or texlua executable")
    parser.add_argument("--package", action="store_true")
    args = parser.parse_args()
    lua = args.lua or next((p for name in ("lua", "luajit", "texlua") if (p := shutil.which(name))), None)
    if not lua:
        parser.exit(2, "Install Lua or set --lua. No package was generated.\n")
    failed = []
    commands = [(name, [lua, name]) for name in SUITES]
    commands.append(("tests_build.py", [sys.executable, "tests_build.py"]))
    for name, command in commands:
        print("\n=== " + name + " ===", flush=True)
        try:
            result = subprocess.run(command, cwd=ROOT, check=False)
            if result.returncode:
                failed.append(name)
        except OSError as exc:
            print(str(exc), file=sys.stderr)
            failed.append(name)
    if failed:
        parser.exit(1, "Failed suites: " + ", ".join(failed) + "\n")
    print("All 6 suites passed.")
    if args.package:
        subprocess.run([sys.executable, "build.py", "love"], cwd=ROOT, check=True)

if __name__ == "__main__":
    main()
