import sys
from pathlib import Path
import tempfile,unittest
from unittest.mock import patch
import importar


class ImportTests(unittest.TestCase):
    def activate(self, context):
        self.addCleanup(context.stop)
        return context.start()

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.cache = self.root / ".godot"
        self.imported = self.cache / "imported" / "icon.ctex"
        self.imported.parent.mkdir(parents=True)
        self.imported.write_bytes(b"icon")
        (self.cache / "global_script_class_cache.cfg").touch()
        self.stamp = self.cache / "stamp"
        self.source = self.root / "icon.svg"
        self.source.write_bytes(b"svg")
        for key, value in [("ROOT", self.root), ("CACHE", self.cache), ("STAMP", self.stamp)]:
            self.activate(patch.object(importar, key, value))
        self.activate(patch.object(sys, "argv", ["importar.py", sys.executable]))
        self.activate(patch.object(sys, "stdout"))
        self.run_engine = self.activate(patch.object(importar.subprocess, "run"))
        self.run_engine.return_value.stdout = b""
        self.run_engine.return_value.returncode = 0
        self.assertEqual(importar.main(), 0)
        self.run_engine.reset_mock()

    def test_hit_and_force(self):
        self.assertEqual(importar.main(), 0)
        self.run_engine.assert_not_called()
        sys.argv.append("--forzar")
        self.assertEqual(importar.main(), 0)
        self.run_engine.assert_called_once()

    def test_change_and_failure(self):
        self.source.write_bytes(b"new svg")
        self.run_engine.return_value.returncode = 3
        self.assertEqual(importar.main(), 3)
        self.assertFalse(self.stamp.exists())

    def test_missing_resource(self):
        self.imported.unlink()
        self.run_engine.return_value.stdout = b"ERROR: missing"
        self.assertEqual(importar.main(), 1)
        self.assertFalse(self.stamp.exists())

    def test_concurrent_edit(self):
        sys.argv.append("--forzar")
        def edit(*args, **kwargs):
            self.source.write_bytes(b"changed")
            return self.run_engine.return_value
        self.run_engine.side_effect = edit
        self.assertEqual(importar.main(), 0)
        self.assertFalse(self.stamp.exists())


if __name__ == "__main__":
    unittest.main()
