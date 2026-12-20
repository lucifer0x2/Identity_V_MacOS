"""Read only the pinned LoadingBay 1.5.26.11 Inno Setup 6.4.3 package.

Layout and filters follow jrsoftware/issrc tag is-6_4_3, Projects/Src/
Shared.Struct.pas, Compression.Base.pas and Setup.FileExtractor.pas.
Offsets are specific to this SHA-256. Never accept another package here.
"""
import hashlib
import lzma
import os
from pathlib import Path
import platform
import re
import struct
import tempfile
import unicodedata
import zlib

ROOT = Path(__file__).resolve().parents[1]
PROFILE = ROOT / ".identityv/loadingbay"
PIN = "508c96dd4320a40da830d3f75fca5c95eacf60e05e74794738c0f57c23bd368a"
LOCATION = struct.Struct("<IIIQQQ32s16xB")
BRANCH = re.compile(rb"[\xe8\xe9].{4}", re.S)


def require(ok, message):
    if not ok:
        raise ValueError(message)


def decompress(data):
    # Inno stores LZMA1 properties but omits the eight-byte stream length.
    return lzma.decompress(data[:5] + b"\xff" * 8 + data[5:], format=lzma.FORMAT_ALONE)


def block(source, pos):
    crc, size, method = struct.unpack_from("<IIB", source, pos)
    require(method == 1 and crc == zlib.crc32(source[pos+4:pos+9]), "Block header")
    end = pos + 9 + size
    data = bytearray()
    for offset in range(pos + 9, end, 4100):
        packet = source[offset+4:min(offset+4100, end)]
        require(zlib.crc32(packet) == struct.unpack_from("<I", source, offset)[0], "Packet CRC")
        data.extend(packet)
    return decompress(data), end


def destination(name, seen):
    prefix, *parts = name.split("\\")
    require(prefix in ("{app}", "{tmp}") and parts, "Unexpected directory")
    for part in parts:
        require(part and not part.endswith((".", " ")) and
                not re.search(r'[/:<>|?*"\x00-\x1f]', part), "Invalid component")
    path = Path(prefix[1:-1], *parts)
    key = unicodedata.normalize("NFC", str(path)).casefold()
    require(key not in seen, "Duplicate destination")
    seen.add(key)
    return path


def catalog(source):
    pos = 146488757
    require(source.startswith(b"Inno Setup Setup Data (6.4.3)\0", pos), "Setup ID")
    header, pos = block(source, pos + 64)
    records, _ = block(source, pos)
    require(struct.unpack_from("<II", header, 118948 + 7*4) == (1037, 1035), "Entry counts")
    require(len(records) == 1035 * LOCATION.size, "Location count")
    names = [[] for _ in range(1035)]
    seen = set()
    pos = 503320  # First TSetupFileEntry, including the generated uninstaller.
    for entry in range(1037):
        fields = []
        for _ in range(10):
            size, = struct.unpack_from("<I", header, pos)
            pos += 4
            fields.append(header[pos:pos+size].decode("utf-16-le"))
            pos += size
        index, = struct.unpack_from("<i", header, pos+20)
        kind = header[pos+42]
        pos += 43
        if entry == 0:
            require(index == -1 and kind == 1 and not fields[1], "Uninstaller")
            continue
        require(kind == 0 and 0 <= index < len(names), "Missing location")
        names[index].append(destination(fields[1], seen))
    require(all(names) and len(seen) == 1036, "Incomplete file table")
    return zip(names, LOCATION.iter_unpack(records), strict=True)


def restore(data):
    # Inno's branch filter resets its scan at every 64 KiB boundary.
    buf = bytearray(data)
    for start in range(0, len(buf), 65536):
        for op in BRANCH.finditer(buf, start, start + 65536):
            end = op.end()
            if buf[end-1] in (0, 255):
                relative = (int.from_bytes(buf[end-4:end-1], "little") - end) & 0xffffff
                buf[end-4:end-1] = relative.to_bytes(3, "little")
                if relative & 0x800000:
                    buf[end-1] ^= 255
    return buf


def verify(data, expected, name):
    require(hashlib.sha256(data).digest() == expected, f"SHA-256 mismatch for {name}")


def extract(source, stage):
    require(hashlib.sha256(source).hexdigest() == PIN, "Installer digest")
    current = None
    chunk = b""
    cursor = 0
    for paths, record in catalog(source):
        first, last, offset, start, size, packed, expected, flags = record
        require(first == last == 0 and flags in (16, 20, 21), "Unsupported file flags")
        if current != offset:
            require(cursor == len(chunk), "Incomplete chunk")
            pos = 934400 + offset
            require(source.startswith(b"zlb\x1a", pos), "Missing chunk marker")
            chunk = decompress(source[pos+4:pos+4+packed])
            current, cursor = offset, 0
        require(start == cursor and start + size <= len(chunk), "Invalid file range")
        cursor += size
        data = chunk[start:cursor]
        if flags & 4:
            data = restore(data)
        verify(data, expected, paths[0])
        for relative in paths:
            file = stage / relative
            file.parent.mkdir(parents=True, exist_ok=True)
            require(file.resolve() == file, "Unexpected symlink")
            with file.open("xb") as stream:
                stream.write(data)
            verify(file.read_bytes(), expected, relative)
            print(expected.hex(), relative)
    require(cursor == len(chunk), "Trailing data")
    for part in ["Launcher", "Service", "Web", "Update"]:
        folder = stage / "app"
        if part != "Launcher":
            folder /= "1.5.26.11"
        exe = folder / f"LoadingBay{part}.exe"
        data = exe.read_bytes()
        pos, = struct.unpack_from("<I", data, 60)
        require(data.startswith(b"MZ") and data.startswith(b"PE\0\0\x64\x86", pos), "Expected AMD64")
        print(exe.name, "AMD64")


def main():
    os.umask(0o077)
    require(platform.machine() == "arm64", "Use native ARM64 Python")
    drive = PROFILE / "prefix/drive_c"
    target = drive / "LoadingBay"
    config = PROFILE / "game.txt"
    require(drive.is_dir() and drive.resolve() == drive, "Initialize the isolated prefix first")
    require(not os.path.lexists(target) and not os.path.lexists(config), "Existing deployment")
    with tempfile.TemporaryDirectory(dir=PROFILE) as tmp:
        stage = Path(tmp)
        extract((ROOT / "Identity_V_setup.exe").read_bytes(), stage)
        os.rename(stage / "app", target)
        with config.open("x") as saved:
            saved.write("LoadingBay/LoadingBayLauncher.exe")
    print("Verified 1,035 locations and 1,036 destinations. Deployed only the application.")


if __name__ == "__main__":
    main()
