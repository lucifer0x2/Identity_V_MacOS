"""Download and verify individual files from the pinned Loading Bay distribution."""
from concurrent.futures import ThreadPoolExecutor, wait
import hashlib
import ipaddress
import os
import shutil
import subprocess
from threading import Event

if __package__:
    from .loadingbay import require
else:
    from loadingbay import require

CURL = ["/usr/bin/curl", "-q", "--proto", "=https", "-fsS", "--connect-timeout", "15",
        "--speed-time", "30", "--speed-limit", "2048"]
GIB = 1024**3


def valid(file, entry):
    if file.stat().st_size != entry["size"]:
        return False
    with file.open("rb") as stream:
        check = hashlib.md5()
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            check.update(block)
        return check.hexdigest() == entry["md5"]


def paths(game, entry):
    name = hashlib.sha256(entry["path"].encode()).hexdigest() + ".part"
    return game / entry["path"], game.parent / name


def transfer(url, part, attempt, stop):
    options = []
    edge = os.environ.get("LOADINGBAY_CDN_IPV4")
    if edge and attempt % 3 != 2:
        options = ["--resolve", f"h55na-h.gdl.easebar.com:443:{ipaddress.IPv4Address(edge)}"]
    command = CURL + options + ["--max-time", "1200", "-C", "-", "-o", str(part), url]
    with subprocess.Popen(command) as child:
        while child.poll() is None:
            if stop.wait(0.25):
                child.terminate()
                try:
                    child.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    child.kill()
                return


def fetch(game, entry, stop):
    target, part = paths(game, entry)
    for path in (target, part):
        require(path.resolve() == path, "Unexpected symlink")
        if path.exists():
            require(path.is_file() and path.stat().st_nlink == 1, "Unexpected staging file")
    if target.exists():
        require(valid(target, entry), f"Invalid staged file: {entry['path']}")
        return
    for attempt in range(16):
        if stop.is_set():
            return
        if not part.exists() or part.stat().st_size < entry["size"]:
            transfer(entry["url"], part, attempt, stop)
        if stop.is_set():
            return
        if part.exists() and part.stat().st_size >= entry["size"]:
            if valid(part, entry):
                os.link(part, target)
                part.unlink()
                return
            # Keep a failed response outside the game tree and retry from byte zero.
            rejected = part.with_suffix(".rejected")
            require(not os.path.lexists(rejected), f"Repeated checksum error: {entry['path']}")
            part.rename(rejected)
        if stop.wait(min(2 ** attempt, 10)):
            return
    raise ValueError(f"Download failed for {entry['path']}. Run again to resume.")


def progress(game, package, checked):
    received = 0
    for entry in package["files"]:
        for file in paths(game, entry):
            try:
                received += min(file.lstat().st_size, entry["size"])
                break
            except FileNotFoundError:
                continue  # A worker may have just promoted the partial file.
    total = package["size"]
    print(f"{received / total:6.1%}  {received / GIB:.2f} / {total / GIB:.2f} GiB"
          f"  |  {checked}/{len(package['files'])} verified", flush=True)
    return total - received


def download(game, package):
    for entry in package["directories"]:
        folder = game / entry["path"]
        require(folder.resolve() == folder, "Directory escape")
        folder.mkdir(exist_ok=True, parents=True)
    remaining = progress(game, package, 0)
    require(shutil.disk_usage(game).free > remaining + 6 * GIB,
            f"Free at least {remaining / GIB + 6:.2f} GiB to continue.")
    stop = Event()
    with ThreadPoolExecutor(max_workers=16) as pool:
        try:
            pending = {pool.submit(fetch, game, entry, stop) for entry in package["files"]}
            while pending:
                completed, pending = wait(pending, timeout=5)
                for result in completed:
                    result.result()
                progress(game, package, len(package["files"]) - len(pending))
        finally:
            stop.set()
            pool.shutdown(wait=True, cancel_futures=True)
