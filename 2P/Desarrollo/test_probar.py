import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
import probar

PASSED = b"Scripts               1\nTests                 4\nPassing Tests         4\n"


class RunnerTests(unittest.TestCase):
    def activate(self, context):
        self.addCleanup(context.stop)
        return context.start()

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        (root / ".godot").mkdir()
        (root / ".godot" / "global_script_class_cache.cfg").touch()
        (root / "tests").mkdir()
        for name in ("test_a.gd", "test_b.gd"):
            (root / "tests" / name).touch()
        self.activate(patch.object(probar, "ROOT", root))
        self.stdout = self.activate(patch.object(sys, "stdout"))
        self.stdout.buffer = io.BytesIO()
        self.stderr = self.activate(patch.object(sys, "stderr", io.StringIO()))
        self.popen = self.activate(patch.object(probar.subprocess, "Popen"))

    def run_gut(self, output, code=0, names=(), engine=sys.executable):
        process = self.popen.return_value.__enter__.return_value
        process.stdout = io.BytesIO(output)
        process.wait.return_value = process.returncode = code
        with patch.object(sys, "argv", ["probar.py", engine, *names]):
            return probar.main()

    def test_full_suite_by_default(self):
        self.assertEqual(self.run_gut(PASSED), 0)
        command = self.popen.call_args.args[0]
        self.assertIn("-gdir=res://tests", command)
        self.assertEqual(self.stdout.buffer.getvalue(), PASSED)

    def test_selection_in_one_run(self):
        self.assertEqual(self.run_gut(PASSED, names=["test_a.gd", "test_b.gd", "test_a.gd"]), 0)
        self.popen.assert_called_once()
        self.assertIn("-gtest=res://tests/test_a.gd,res://tests/test_b.gd", self.popen.call_args.args[0])

    def test_failure_code_is_kept(self):
        self.assertEqual(self.run_gut(PASSED, code=1), 1)

    def test_ignored_script_fails(self):
        warning = (b"\x1b[33m[GUT WARNING]:  \x1b[0mIgnoring script res://tests/test_b.gd"
                   b" because it does not extend GutTest\n")
        self.assertEqual(self.run_gut(warning + PASSED, names=["test_a.gd", "test_b.gd"]), 1)
        self.assertIn("test_b.gd", self.stderr.getvalue())

    def test_empty_run_fails(self):
        self.assertEqual(self.run_gut(b"\x1b[31m[GUT ERROR]:  \x1b[0mNothing was run.\n"), 1)

    def test_invalid_arguments(self):
        for names, engine in [(["test_x.gd"], sys.executable), (["../test_a.gd"], sys.executable), ([], "no-existe-godot")]:
            with self.subTest(names=names, engine=engine):
                with self.assertRaises(SystemExit) as error:
                    self.run_gut(PASSED, names=names, engine=engine)
                self.assertEqual(error.exception.code, 2)
        self.popen.assert_not_called()


if __name__ == "__main__":
    unittest.main()
