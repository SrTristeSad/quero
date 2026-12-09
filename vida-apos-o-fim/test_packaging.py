"""Packaging tests use synthetic runtime files; they do not execute Windows binaries."""
import io
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import zipfile
import build
import build_windows

class PackagingTest(unittest.TestCase):
    def test_archive_and_runtime_checks(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source"
            runtime = root / "runtime"
            source.mkdir()
            runtime.mkdir()
            for name in build.FILES:
                (source / name).write_text("fixture " + name, encoding="utf-8")
            (runtime / "love.exe").write_bytes(b"MZfake-runtime")
            (runtime / "love.dll").write_bytes(b"fake-dll")
            (runtime / "license.txt").write_text("fixture license", encoding="utf-8")
            output = root / "portable.zip"
            with patch.object(build, "ROOT", source), patch.object(build_windows, "ROOT", source):
                result = build_windows.package(runtime, output)
                self.assertEqual(result, output)
                with zipfile.ZipFile(output) as archive:
                    self.assertEqual(set(archive.namelist()), {"Vida-Apos-o-Fim.exe", "love.dll", "license.txt", "LEIA-ME.txt"})
                    self.assertIsNone(archive.testzip())
                    fused = archive.read("Vida-Apos-o-Fim.exe")
                    self.assertTrue(fused.startswith(b"MZfake-runtime"))
                    with zipfile.ZipFile(io.BytesIO(fused)) as game:
                        self.assertEqual(set(game.namelist()), set(build.FILES))
                        self.assertIsNone(game.testzip())
                (runtime / "love.dll").unlink()
                with self.assertRaises(ValueError):
                    build_windows.package(runtime, output)
                (runtime / "love.dll").write_bytes(b"fake-dll")
                (runtime / "license.txt").unlink()
                with self.assertRaises(ValueError):
                    build_windows.package(runtime, output)
if __name__ == "__main__":
    unittest.main()
