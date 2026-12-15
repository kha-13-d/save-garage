import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from engine_bootstrap import configure, new_token

class BootstrapTests(unittest.TestCase):
    def test_configuration(self):
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ, {}, clear=True):
            root = Path(tmp)
            (root / "engine").mkdir()
            (root / "engine/main.py").touch()
            token = new_token()
            configure(root, root / "data", 7283, token)
            self.assertEqual(os.environ["SAVEGARAGE_HOST"], "127.0.0.1")
            self.assertEqual(os.environ["SAVEGARAGE_ALLOW"], "127.0.0.0/8")
            self.assertEqual(os.environ["SAVEGARAGE_TOKEN"], token)
            self.assertEqual(os.environ["SAVEGARAGE_INPROC"], "1")
            self.assertTrue((root / "data").is_dir())

    def test_reject_invalid_configuration(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "engine").mkdir()
            (root / "engine/main.py").touch()
            for port, token in [(80, new_token()), (70000, new_token()), (7283, "short"), (7283, "!" * 40)]:
                with self.assertRaises(ValueError):
                    configure(root, root / "data", port, token)

if __name__ == "__main__":
    unittest.main()
