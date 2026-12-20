import tempfile
import hashlib
import sys
import threading
import time
import unittest
from pathlib import Path
from unittest.mock import patch

from Tools import GameTransfer, StageGame
from Tools.loadingbay import destination, extract, restore, verify
from Tools.StageGame import publish


class LoadingBayTests(unittest.TestCase):
    def test_interrupted_download_and_resume(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory).resolve()
            game = root / "test game"
            game.mkdir()
            source = root / "source"
            source.write_bytes(b"test")
            entry = dict(path="test.bin", size=4, md5=hashlib.md5(b"test").hexdigest(),
                         url=source.as_uri())
            package = dict(size=4, files=[entry], directories=[])
            target, part = GameTransfer.paths(game, entry)
            stop = threading.Event()
            command = [sys.executable, "-c", """
import sys, time, pathlib
pathlib.Path(sys.argv[sys.argv.index('-o') + 1]).write_bytes(b'te')
time.sleep(30)
"""]
            with patch.object(GameTransfer, "CURL", command):
                worker = threading.Thread(target=GameTransfer.fetch, args=(game, entry, stop))
                worker.start()
                try:
                    deadline = time.monotonic() + 5
                    while not part.exists() and time.monotonic() < deadline:
                        time.sleep(0.02)
                finally:
                    stop.set()
                    worker.join(4)
                self.assertFalse(worker.is_alive())
                self.assertEqual(part.read_bytes(), b"te")
                self.assertFalse(target.exists())
            # A correct result requires curl to keep the first two bytes of the partial file.
            source.write_bytes(b"XXst")
            with patch.object(GameTransfer, "CURL", ["/usr/bin/curl", "-q", "--proto", "=file", "-fsS"]):
                GameTransfer.download(game, package)
            self.assertEqual(target.read_bytes(), b"test")
            self.assertFalse(part.exists())
            with patch.object(GameTransfer, "transfer") as transfer:
                GameTransfer.download(game, package)
                transfer.assert_not_called()

    def test_launcher_guard(self):
        with patch.object(StageGame.subprocess, "check_output",
                          return_value=r"C:\LoadingBay\1.5.26.11\LoadingBayInstaller.exe"):
            with self.assertRaisesRegex(ValueError, "Quit Loading Bay"):
                StageGame.check_closed()

    def test_staged_publication(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder).resolve()
            game = root / "staged"
            target = root / "install"
            game.mkdir()
            target.mkdir()
            entry = dict(path="test.bin", size=4, md5=hashlib.md5(b"test").hexdigest())
            manifest = dict(files=[entry], directories=[])
            (game / "test.bin").write_bytes(b"fake")
            with self.assertRaises(ValueError):
                publish(manifest, game, target)
            (game / "test.bin").write_bytes(b"test")
            old = target / "original"
            old.write_bytes(b"preserve")
            with self.assertRaises(ValueError):
                publish(manifest, game, target)
            self.assertEqual(old.read_bytes(), b"preserve")
            old.unlink()
            publish(manifest, game, target)
            self.assertEqual((target / "test.bin").read_bytes(), b"test")
            self.assertTrue((root / "empty-install-tree").is_dir())

    def test_bad_paths(self):
        for name in [r"{app}\..\other", r"{app}\\root", r"{app}\C:\game",
                     r"{tmp}\a/b", r"{app}\.", r"{app}\game. ", r"{other}\file"]:
            with self.subTest(name=name), self.assertRaises(ValueError):
                destination(name, set())

    def test_collision(self):
        seen = set()
        self.assertEqual(destination(r"{app}\Folder\App.exe", seen), Path("app/Folder/App.exe"))
        with self.assertRaises(ValueError):
            destination(r"{app}\folder\app.EXE", seen)

    def test_corrupt(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(ValueError):
                extract(b"untrusted", Path(folder))
            self.assertFalse(list(Path(folder).iterdir()))
        with self.assertRaises(ValueError):
            verify(b"bad", bytes(32), "bad.exe")

    def test_branch_filter(self):
        self.assertEqual(restore(b"\xe8\0\0\0\0"), b"\xe8\xfb\xff\xff\xff")
        data = bytes(65534) + b"\xe9\0\0\0\0"
        self.assertEqual(restore(data), data)
