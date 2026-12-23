"""Clone the idle training prefix once, leaving Wine app wrappers to regenerate."""
import fcntl
import os
from pathlib import Path
import subprocess
import sys

BUILD = Path(__file__).resolve().parents[2] / ".build"
PROFILE = Path(".identityv/loadingbay/prefix")
TRIALS = {
    (): ("depth-trial", "super-trial"),
    ("--ssao",): ("flow-trial", "ssao-distance-trial"),
    ("--graphics",): ("ssao-distance-trial", "graphics-trial"),
    ("--detail",): ("graphics-trial", "detail-trial"),
    ("--timing",): ("detail-trial", "timing-trial"),
}
if tuple(sys.argv[1:]) not in TRIALS:
    raise SystemExit("Use no arguments for SUPER, --ssao, --graphics, --detail or --timing")
source, destination = TRIALS[tuple(sys.argv[1:])]
SOURCE = BUILD / source / PROFILE
DEST = BUILD / destination / PROFILE
CLIENT = Path("drive_c/IDV-Check")


def check(condition, message):
    if not condition:
        raise SystemExit(message)


def inventory(prefix):
    files = {}
    for entry in prefix.rglob("*"):
        relative = entry.relative_to(prefix)
        if relative.parts[0] == ".finewine-apps":
            continue
        if entry.is_symlink():
            check(relative.parent == Path("dosdevices"), "Unexpected redirect in prefix")
            files[relative] = os.readlink(entry)
        elif entry.is_file():
            info = entry.stat()
            files[relative] = (info.st_size, info.st_mtime_ns, info.st_ino)
    return files


def main():
    os.umask(0o077)
    check(SOURCE.resolve() == SOURCE and DEST.resolve() == DEST, "Redirected trial")
    check((SOURCE / "dosdevices/c:").resolve() == SOURCE / "drive_c", "Unexpected drive C")
    check((SOURCE / CLIENT).resolve() == SOURCE / CLIENT, "Redirected game")
    check((SOURCE / CLIENT / "dwrg.exe").is_file(), "Missing training client")
    check(not os.path.lexists(DEST), "Refusing to replace an existing prefix")
    # Match Runner.lockClient. Also check for an independent Wine or helper process.
    fd = os.open(SOURCE / CLIENT, os.O_RDONLY | os.O_DIRECTORY)
    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    opened = subprocess.run(["/usr/sbin/lsof", "-nP", "-t", "+D", SOURCE],
                            capture_output=True)
    check(opened.returncode == 1 and not opened.stderr, "Close the training trial before cloning")
    before = inventory(SOURCE)
    DEST.mkdir(parents=True, mode=0o700)
    for entry in SOURCE.iterdir():
        if entry.name != ".finewine-apps":
            subprocess.run(["/bin/cp", "-cpR", entry, DEST], check=True)
    check(inventory(SOURCE) == before, "Training files changed during clone")
    after = inventory(DEST)
    check(before.keys() == after.keys(), "Incomplete clone")
    for path, item in before.items():
        copy = after[path]
        if isinstance(item, tuple):
            check(item[:2] == copy[:2] and item[2] != copy[2], "Invalid cloned file")
        else:
            check(item == copy, "Drive mapping changed")
    check((DEST / "dosdevices/c:").resolve() == DEST / "drive_c", "Invalid cloned C drive")
    for name in ["user.reg", "userdef.reg", "system.reg", CLIENT / "dwrg.exe"]:
        subprocess.run(["/usr/bin/cmp", SOURCE / name, DEST / name], check=True)
    os.close(fd)
    print(f"Verified {len(after)} independent files and drive mappings")


if __name__ == "__main__":
    main()
