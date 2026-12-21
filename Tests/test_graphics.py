"""No network access, system installs or downloaded code in import tests."""
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("graphics", ROOT / "Tools/Graphics/prepare.py")
graphics = importlib.util.module_from_spec(spec)
spec.loader.exec_module(graphics)


class GraphicsImport(unittest.TestCase):
    def test_no_automatic_download_or_repair(self):
        with tempfile.TemporaryDirectory() as work, mock.patch.object(graphics.subprocess, "check_output") as fetch:
            path = Path(work)
            with self.assertRaises(SystemExit):
                graphics.checked(path, "ao", False)
            model = path / "nnao_extras.zip"
            model.write_bytes(b"modified")
            for download in (False, True):
                with self.assertRaises(SystemExit):
                    graphics.checked(path, "ao", download)
            self.assertEqual(model.read_bytes(), b"modified")
            fetch.assert_not_called()

    def test_reject_bad_download_before_storage(self):
        with tempfile.TemporaryDirectory() as work, mock.patch.object(graphics.subprocess, "check_output",
                                                                      return_value=b"wrong"):
            path = Path(work)
            with self.assertRaises(SystemExit):
                graphics.checked(path, "aa", True)
            self.assertEqual(list(path.iterdir()), [])

    def test_filter_order_and_coordinates(self):
        header = bytes.fromhex("000002000000000000000000200020002008")
        image = header + b"".join(bytes((0, y, x, 255)) for y in range(32) for x in range(32))
        self.assertEqual(graphics.filter_sample(image, -1, 1), [0, 30/255, 0, 1])
        self.assertEqual(graphics.filter_sample(image, .5, -.5), [22.5/255, 7.5/255, 0, 1])
        with self.assertRaises(ValueError):
            graphics.filter_sample(image[:-1], 0, 0)

    def test_malformed_convolutions(self):
        with self.assertRaises(ValueError):
            graphics.anime(b"mat4(0.1) * go_1(2, 3)")


if __name__ == "__main__":
    unittest.main()
