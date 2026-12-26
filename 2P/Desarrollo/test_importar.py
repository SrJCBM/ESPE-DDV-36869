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

    def test_damaged_resource_stays_failed(self):
        # Godot deja valid=false y no repite el error en la segunda pasada.
        settings = self.root / "icon.svg.import"
        settings.write_text("[remap]\n\nvalid=false\n", encoding="utf-8")
        for _ in range(2):
            with self.assertRaises(SystemExit) as error:
                importar.main()
            self.assertIn("icon.svg", error.exception.code)
            self.assertFalse(self.stamp.exists())
        settings.write_text("[remap]\n\nuid=\"uid://a\"\n", encoding="utf-8")
        self.assertEqual(importar.main(), 0)
        self.assertTrue(self.stamp.exists())

    def test_exports_are_not_watched(self):
        # La suite escribe ahí sus informes. En un clon limpio no hay .gdignore.
        exports = self.root / "exportaciones" / "qa"
        exports.mkdir(parents=True)
        (exports / "balance.json").write_bytes(b"{}")
        self.assertEqual(importar.main(), 0)
        self.run_engine.assert_not_called()
        (self.root / "nuevo.svg").write_bytes(b"svg")
        self.assertEqual(importar.main(), 0)
        self.run_engine.assert_called_once()

    def test_edit_after_last_check(self):
        # El cambio llega justo después de comparar las entradas por última vez.
        original = importar.signature
        checks = []

        def signature(engine, products=True):
            value = original(engine, products)
            if not products:
                checks.append(value)
                if len(checks) == 2:
                    self.source.write_bytes(b"late change")
            return value

        sys.argv.append("--forzar")
        with patch.object(importar, "signature", signature):
            self.assertEqual(importar.main(), 0)
        sys.argv.pop()
        self.run_engine.reset_mock()
        self.assertEqual(importar.main(), 0)
        self.run_engine.assert_called_once()


if __name__ == "__main__":
    unittest.main()
