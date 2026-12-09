"""Create a LÖVE game archive from an explicit runtime file list."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
FILES = (
    "main.lua", "conf.lua", "sim.lua", "family.lua", "economy.lua",
    "career.lua", "wellness.lua", "social.lua", "events.lua", "places.lua",
    "world.lua", "assets_model.lua", "enterprise.lua", "presentation.lua",
    "avatar.lua", "save_codec.lua", "save_store.lua", "parenting.lua", "npc_life.lua", "market.lua", "civic.lua", "leisure.lua", "fame.lua", "romance.lua", "circles.lua", "ambitions.lua", "scene_state.lua", "scene_render.lua",
)
if (ROOT / "avatar_provider.lua").is_file():
    FILES += ("avatar_provider.lua",)
output = ROOT / "Vidas-Infinitas.love"
for name in FILES:
    if not (ROOT / name).is_file():
        raise FileNotFoundError(name)
with ZipFile(output, "w", compression=ZIP_DEFLATED) as archive:
    for name in FILES:
        archive.write(ROOT / name, arcname=name)
    assets = ROOT / "avatar_assets"
    if assets.is_dir():
        for item in sorted(assets.rglob("*")):
            if item.is_file() and not item.is_symlink():
                archive.write(item, arcname=item.relative_to(ROOT).as_posix())
with ZipFile(output) as archive:
    if archive.testzip() is not None:
        raise RuntimeError("Archive failed verification")
print(output)
