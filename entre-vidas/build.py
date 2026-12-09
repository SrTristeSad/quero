"""Build Entre Vidas .love and Android APK using only project-owned paths."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parent
VERSION = "0.16"
VERSION_CODE = 16
ENGINE_TAG = "11.5a"
ENGINE_URL = "https://github.com/love2d/love-android.git"
NDK = "25.2.9519653"
APP_ID = "br.com.srtristesad.entrevidas"
FILES = (
    "main.lua", "conf.lua", "sim.lua", "economy.lua", "city.lua",
    "npc_life.lua", "health.lua", "legacy.lua", "social.lua",
    "events.lua", "preferences.lua", "save.lua", "ui.lua", "art.lua",
)

def run(args, **kwargs):
    subprocess.run([str(x) for x in args], check=True, **kwargs)

def payload(root):
    result = {}
    for name in FILES:
        p = root / name
        if not p.is_file():
            raise RuntimeError("Missing runtime file: " + str(p))
        result[name] = p.read_bytes()
    return result

def package(root, target):
    data = payload(root)
    target.parent.mkdir(parents=True, exist_ok=True)
    tmp = target.with_suffix(target.suffix + ".tmp")
    try:
        with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_DEFLATED) as z:
            for name, raw in sorted(data.items()):
                info = zipfile.ZipInfo(name, (2020, 1, 1, 0, 0, 0))
                info.compress_type = zipfile.ZIP_DEFLATED
                z.writestr(info, raw)
        with zipfile.ZipFile(tmp) as z:
            if z.testzip() or set(z.namelist()) != set(data):
                raise RuntimeError("Invalid .love archive")
            for name, raw in data.items():
                if z.read(name) != raw:
                    raise RuntimeError("Payload mismatch: " + name)
        tmp.replace(target)
    finally:
        if tmp.exists():
            tmp.unlink()
    return target

def configure(properties):
    keys = {"app.name", "app.name_byte_array", "app.application_id",
            "app.orientation", "app.version_code", "app.version_name"}
    lines = [line for line in properties.splitlines()
             if line.split("=", 1)[0].strip() not in keys]
    lines.extend(["app.name=Entre Vidas", "app.application_id=" + APP_ID,
                  "app.orientation=portrait", "app.version_code=" + str(VERSION_CODE),
                  "app.version_name=" + VERSION])
    return "\n".join(lines) + "\n"

def sdk_environment():
    env = os.environ.copy()
    java_home = env.get("JAVA_HOME")
    java = str(Path(java_home) / "bin" / ("java.exe" if os.name == "nt" else "java")) if java_home else shutil.which("java")
    if not java:
        raise RuntimeError("JDK 17 is required; set JAVA_HOME.")
    result = subprocess.run([java, "-version"], capture_output=True, text=True, check=True)
    if not re.search(r'version "17(?:[."]|$)', result.stderr + result.stdout):
        raise RuntimeError("Use JDK 17; set JAVA_HOME.")
    sdk = env.get("ANDROID_SDK_ROOT") or env.get("ANDROID_HOME")
    if not sdk:
        raise RuntimeError("Set ANDROID_SDK_ROOT to the Android SDK directory.")
    sdk = Path(sdk).resolve()
    for p in (sdk / "platforms" / "android-34" / "android.jar",
              sdk / "ndk" / NDK / "source.properties"):
        if not p.is_file():
            raise RuntimeError("Missing SDK component: " + str(p))
    if not shutil.which("git"):
        raise RuntimeError("Git is required.")
    env["ANDROID_HOME"] = str(sdk)
    env["ANDROID_SDK_ROOT"] = str(sdk)
    return env

def verify_apk(apk, data):
    with zipfile.ZipFile(apk) as z:
        if z.testzip() or "AndroidManifest.xml" not in z.namelist():
            raise RuntimeError("APK archive invalid")
        for name, raw in data.items():
            if z.read("assets/" + name) != raw:
                raise RuntimeError("APK payload mismatch: " + name)

def build_android(root, dist):
    data = payload(root)
    env = sdk_environment()
    work = root / ".build-android"
    work.mkdir(exist_ok=True)
    # Each build uses a clean temporary clone; no external checkout is modified.
    with tempfile.TemporaryDirectory(prefix="build-", dir=work) as temp:
        engine = Path(temp) / "engine"
        run(["git", "clone", "--branch", ENGINE_TAG, "--depth", "1",
             "--recurse-submodules", ENGINE_URL, engine])
        props = engine / "gradle.properties"
        props.write_text(configure(props.read_text(encoding="utf-8")), encoding="utf-8")
        assets = engine / "app" / "src" / "embed" / "assets"
        assets.mkdir(parents=True, exist_ok=True)
        for name, raw in data.items():
            (assets / name).write_bytes(raw)
        wrapper = "gradlew.bat" if os.name == "nt" else "./gradlew"
        command = ["cmd", "/c", wrapper] if os.name == "nt" else ["sh", wrapper]
        run(command + ["assembleEmbedNoRecordDebug", "--no-daemon"], cwd=engine, env=env)
        out = engine / "app" / "build" / "outputs" / "apk" / "embedNoRecord" / "debug"
        apks = list(out.glob("*.apk"))
        if len(apks) != 1:
            raise RuntimeError("Expected one debug APK, found " + str(len(apks)))
        verify_apk(apks[0], data)
        dist.mkdir(parents=True, exist_ok=True)
        target = dist / ("entre-vidas-" + VERSION + "-debug.apk")
        shutil.copyfile(apks[0], target)
        return target

def report(path):
    print(path)
    print("SHA256:", hashlib.sha256(path.read_bytes()).hexdigest())

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=("love", "android"))
    args = parser.parse_args()
    dist = ROOT / "dist"
    try:
        if args.target == "love":
            report(package(ROOT, dist / ("entre-vidas-" + VERSION + ".love")))
        else:
            report(build_android(ROOT, dist))
    except (OSError, RuntimeError, KeyError, zipfile.BadZipFile, subprocess.CalledProcessError) as e:
        parser.exit(1, "Build failed: " + str(e) + "\n")

if __name__ == "__main__":
    main()
