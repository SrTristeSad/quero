"""Build the game-only LÖVE archive with Python 3; no third-party modules."""
from pathlib import Path
import zipfile
import argparse

ROOT = Path(__file__).resolve().parent
FILES = (
    "main.lua", "conf.lua", "sim.lua", "character.lua", "people.lua",
    "family.lua", "routine.lua", "farm.lua", "legacy.lua", "trade.lua",
    "factions.lua", "settlement.lua", "territory.lua", "politics.lua",
    "animals.lua", "story.lua", "gear.lua", "climate.lua", "tech.lua",
    "ui.lua", "art.lua", "soundscape.lua", "save_store.lua", "clock.lua", "population.lua", "households.lua", "economy.lua", "school.lua", "urban.lua", "routes.lua", "transport.lua", "sites.lua", "README.txt",
)
def build(output):
    missing = [name for name in FILES if not (ROOT / name).is_file()]
    if missing:
        raise SystemExit("Missing files: " + ", ".join(missing))
    output = Path(output).resolve()
    if output in [(ROOT / n).resolve() for n in FILES]:
        raise SystemExit("Output cannot replace game sources")
    output.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as archive:
        for name in FILES:
            archive.write(ROOT / name, name)
    with zipfile.ZipFile(output) as archive:
        if archive.testzip() is not None or set(archive.namelist()) != set(FILES):
            raise SystemExit("Archive verification failed")
    print(output)
if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", default=str(ROOT / "Vida-Apos-o-Fim.love"))
    build(parser.parse_args().output)
