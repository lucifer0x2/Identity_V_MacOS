"""Stage the public game 40 distribution for Loading Bay's own verification."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

if __package__:
    from .GameTransfer import CURL, download, valid
    from .loadingbay import destination, require
else:
    from GameTransfer import CURL, download, valid
    from loadingbay import destination, require

ENDPOINT = "https://api.loadingbay.com/app/v1/file_distribution/download_app?app_id=40&version=1"
PIN = "fe8647858338f62e222831402fe9d8d235b3412fc7de0c1f248071c4e6eb2db0"
PROFILE = Path.home() / "Library/Application Support/com.netease.idv.finewine/loadingbay"
STAGE = PROFILE / "stage-40-1278"
GAME = STAGE / "Identity V"


def manifest():
    response = subprocess.check_output(CURL + ["--max-time", "45", ENDPOINT])
    package = json.loads(response)["data"]["main_content"]
    canonical = json.dumps(package, sort_keys=True).encode()
    require(hashlib.sha256(canonical).hexdigest() == PIN, "Review the new official release before staging")
    files = package["files"]
    require(not package["is_encrypted"] and len(files) == 444, "Unexpected package")
    require(sum(f["size"] for f in files) == package["size"], "Unexpected size")
    seen = set()
    for entry in files + package["directories"]:
        path = entry["path"]
        relative = destination("{app}\\" + path.replace("/", "\\"), seen).relative_to("app")
        require(str(relative) == path and entry["op"] == 1, "Unsupported path or operation")
        if "url" in entry:
            require(entry["url"].startswith("https://h55na-h.gdl.easebar.com/"), "Unexpected CDN")
    return package


def check_target(target):
    require(target.resolve() == target and target.is_dir(), "Expected Loading Bay's install folder")
    for path in target.rglob("*"):
        require(not path.is_symlink() and path.is_dir(), "Refusing to replace game data")


def check_closed():
    processes = subprocess.check_output(["/bin/ps", "-axo", "comm="], text=True)
    names = {line.strip().replace("\\", "/").split("/")[-1].lower() for line in processes.splitlines()}
    busy = names.intersection({"loadingbayinstaller.exe", "loadingbaylauncher.exe",
                               "downloadipc.exe", "aria2c.exe", "dwrg.exe"})
    require(not busy, "Quit Loading Bay and the game fully, then run with --publish.")


def publish(package, game, target):
    require(game.resolve() == game and target.resolve() == target, "Unexpected link")
    require(game.is_dir() and target.is_dir(), "Expected the directories prepared by Loading Bay")
    paths = {entry["path"] for entry in package["files"] + package["directories"]}
    actual = set()
    for path in game.rglob("*"):
        require(not path.is_symlink(), "Staged link")
        actual.add(path.relative_to(game).as_posix())
    require(actual == paths, "Unexpected staged inventory")
    for entry in package["files"]:
        path = game / entry["path"]
        require(path.is_file() and path.stat().st_nlink == 1 and valid(path, entry),
                f"Invalid staged file: {entry['path']}")
    check_target(target)
    # Preserve the launcher's empty directory tree. Use same-volume renames.
    backup = game.parent / "empty-install-tree"
    require(not os.path.lexists(backup), "Previous publication exists")
    target.rename(backup)
    try:
        game.rename(target)
    except BaseException:
        if not os.path.lexists(target):
            backup.rename(target)
        raise
    print("Verified and moved the new game into Loading Bay's directory.")


def run(args):
    prefix = PROFILE / "prefix"
    target = prefix / "drive_c/Loading Bay Games/Identity V"
    require((prefix / "dosdevices/c:").resolve() == prefix / "drive_c", "Wrong C: mapping")
    require(STAGE.resolve() == STAGE and GAME.resolve() == GAME, "Expected a private local folder")
    require(not os.path.lexists(STAGE / "empty-install-tree"), "Files already moved. Open Loading Bay.")
    check_target(target)
    if args.publish:
        require(GAME.is_dir(), "No staged download found.")
    print("Checking the official Identity V file list...")
    package = manifest()
    if not args.publish:
        GAME.mkdir(parents=True, exist_ok=True)
        print("Downloading to a separate folder. Press Ctrl+C to pause. Run again to resume.")
        download(GAME, package)
        print("All 444 files verified.")
        if args.download_only or not sys.stdin.isatty():
            return
        print("Quit Loading Bay fully before moving files. You can also run later with --publish.")
        if input("Move verified files into Loading Bay now? [y/N] ").strip().lower() not in {"y", "yes"}:
            print("Files saved in staging.")
            return
    check_closed()
    print("Rechecking all files before moving them...")
    publish(package, GAME, target)
    print("Open Loading Bay to check whether it detects the game.")


def main():
    parser = argparse.ArgumentParser(description="Download Identity V and ask before moving verified files.")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--publish", action="store_true", help="only verify and move a completed download")
    mode.add_argument("--download-only", action="store_true", help="keep files in staging without prompting")
    args = parser.parse_args()
    os.umask(0o077)
    require(PROFILE.resolve() == PROFILE and PROFILE.is_dir(), "Missing local Loading Bay profile")
    lock = os.open(PROFILE, os.O_RDONLY | os.O_DIRECTORY)
    try:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise ValueError("Another download is already running.")
        run(args)
    finally:
        os.close(lock)


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, EOFError):
        sys.exit("Stopped. Run again to resume.")
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        sys.exit(f"Stopped: {error}")
