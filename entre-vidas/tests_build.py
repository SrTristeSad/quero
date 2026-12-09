"""Offline tests of packaging and validation, not an Android compilation."""
import tempfile
import unittest
import zipfile
from pathlib import Path
import build

class BuildTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        for name in build.FILES:
            (self.root / name).write_text('-- ' + name + '\n', encoding='utf-8')

    def test_package(self):
        (self.root / 'tests.lua').write_text('not runtime')
        a = build.package(self.root, self.root / 'a.love')
        b = build.package(self.root, self.root / 'b.love')
        self.assertEqual(a.read_bytes(), b.read_bytes())
        with zipfile.ZipFile(a) as z:
            self.assertEqual(set(z.namelist()), set(build.FILES))
            for name in build.FILES:
                self.assertEqual(z.read(name), (self.root / name).read_bytes())

    def test_missing_file_preserves_output(self):
        a = build.package(self.root, self.root / 'a.love')
        before = a.read_bytes()
        (self.root / 'sim.lua').unlink()
        with self.assertRaises(RuntimeError):
            build.package(self.root, a)
        self.assertEqual(a.read_bytes(), before)

    def test_properties(self):
        raw = 'app.name_byte_array=12\napp.application_id=old\napp.orientation=landscape\nandroid.useAndroidX=true\n'
        configured = build.configure(raw)
        self.assertNotIn('app.name_byte_array=', configured)
        self.assertIn('app.name=Entre Vidas\n', configured)
        self.assertIn('app.application_id=' + build.APP_ID, configured)
        self.assertIn('app.orientation=portrait', configured)
        self.assertIn('android.useAndroidX=true', configured)
        self.assertEqual(configured, build.configure(configured))

    def test_apk_payload(self):
        data = build.payload(self.root)
        apk = self.root / 'fixture.apk'
        with zipfile.ZipFile(apk, 'w') as z:
            z.writestr('AndroidManifest.xml', b'fixture only')
            for name, raw in data.items():
                z.writestr('assets/' + name, raw)
        build.verify_apk(apk, data)
        changed = dict(data, **{'main.lua': b'wrong'})
        with self.assertRaises(RuntimeError):
            build.verify_apk(apk, changed)

if __name__ == '__main__':
    unittest.main()
