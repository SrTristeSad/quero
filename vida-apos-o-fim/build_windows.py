"""Create a portable Windows ZIP from an official LÖVE 11.5 runtime folder."""
import argparse
from pathlib import Path
import shutil
import tempfile
import zipfile
import build

ROOT = Path(__file__).resolve().parent
EXE = "Vida-Apos-o-Fim.exe"

def package(runtime, output):
    runtime = Path(runtime).resolve()
    output = Path(output).resolve()
    exe = runtime / "love.exe"
    dlls = sorted(p for p in runtime.iterdir() if p.is_file() and p.suffix.lower() == ".dll") if runtime.is_dir() else []
    licenses = sorted(p for p in runtime.iterdir() if p.is_file() and p.name.lower().startswith(("license", "licence", "copying")) and p.suffix.lower() in (".txt", ".md", "")) if runtime.is_dir() else []
    if not exe.is_file() or not any(p.name.lower() == "love.dll" for p in dlls):
        raise ValueError("Choose the folder containing official Windows love.exe and love.dll.")
    if not licenses:
        raise ValueError("Include the license files from the official LÖVE distribution.")
    with exe.open("rb") as stream:
        if stream.read(2) != b"MZ":
            raise ValueError("love.exe is not a Windows executable.")
    if output.suffix.lower() != ".zip":
        raise ValueError("The output filename must end in .zip.")
    if output == runtime or runtime in output.parents:
        raise ValueError("Choose an output outside the runtime folder.")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        temp = Path(temp)
        game = temp / "game.love"
        build.build(game)
        fused = temp / EXE
        with fused.open("wb") as dest:
            for part in (exe, game):
                with part.open("rb") as source:
                    shutil.copyfileobj(source, dest)
        with zipfile.ZipFile(fused) as game_zip:
            if game_zip.testzip() is not None or "main.lua" not in game_zip.namelist():
                raise ValueError("The embedded game archive failed verification.")
        staged = temp / "portable.zip"
        with zipfile.ZipFile(staged, "w", zipfile.ZIP_DEFLATED) as archive:
            archive.write(fused, EXE)
            for dll in dlls:
                archive.write(dll, dll.name)
            for license_file in licenses:
                archive.write(license_file, license_file.name)
            archive.write(ROOT / "README.txt", "LEIA-ME.txt")
        with zipfile.ZipFile(staged) as archive:
            if archive.testzip() is not None or EXE not in archive.namelist():
                raise ValueError("Portable ZIP verification failed.")
        shutil.copyfile(staged, output)
    print(output)
    return output

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runtime", help="Extracted official Windows LÖVE runtime folder")
    parser.add_argument("--output", default=str(ROOT / "Vida-Apos-o-Fim-Windows.zip"))
    args = parser.parse_args()
    try:
        package(args.runtime, args.output)
    except (ValueError, OSError) as error:
        parser.exit(1, str(error) + "\n")
