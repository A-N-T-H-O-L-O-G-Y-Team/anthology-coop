"""Build the standalone Anthology co-op distribution from the LAN-only DX11 AVX build."""
import argparse
from io import BytesIO
from hashlib import sha256
from zipfile import Path as ZipPath
from pathlib import Path, PureWindowsPath
import struct
from zipfile import ZipFile, ZIP_DEFLATED
import zlib

ROOT = Path(__file__).resolve().parents[1]
ADAPTER = ROOT / "anthology"

# Anthology supplies these actor motion banks in meshes_actors_omf.xdb0.
BASE_ACTOR_MOTIONS = {
    "bandits_animation", "barman_animation", "soldier_animation", "stalker_animation",
    "stalker_animation_new", "stalker_scenario_animation", "stalker_scripts_animation",
    "stalker_smart_cover_animation", "stalker_tolstyak_animation", "tolstyak_animation",
    "ucheniy_animation", "zombied_animation",
    *("critical_hit_grup_" + str(index) for index in range(1, 8)),
}
BASE_MOTION_PATHS = {str(PureWindowsPath("meshes", "actors", name + ".omf")) for name in BASE_ACTOR_MOTIONS}


def make_archive(*, native_id32=False, native_scripts=None):
    assets = ROOT / "xrRazom/gamedata"
    files = {}
    for file in assets.rglob("*"):
        if not file.is_file():
            continue
        rel = file.relative_to(assets)
        if rel.parts[0] == "scripts" and file.suffix == ".script":
            rel = Path("scripts") / file.name
        key = str(PureWindowsPath(rel)).lower()
        if key in files:
            raise ValueError(f"Duplicate archive entry {key}: {files[key]} and {file}")
        files[key] = file
    if native_id32:
        if native_scripts is None:
            native_scripts = ROOT.parent / "engine-src" / "xrRazom" / "gamedata" / "scripts"
        native_files = {}
        for file in sorted(Path(native_scripts).rglob("*.script")):
            key = str(PureWindowsPath("scripts", file.name)).lower()
            if key in native_files:
                raise ValueError(f"Duplicate native script {key}")
            native_files[key] = file
        files.update(native_files)
    adapters = ["modxml_000_anthology_xrr_options.script"]
    if not native_id32:
        # The standalone xrRazom engine needs the legacy 16-bit packet reader.
        adapters.append("utils_stpk.script")
    for name in adapters:
        files["scripts\\" + name] = ADAPTER / name
    animation_zip = ROOT / "3rd party mods/xAGNA/xagna-1.05-source.zip"
    if sha256(animation_zip.read_bytes()).hexdigest() != "b6011fb31240456105b27f8ed33303291984ed8cfb0d9495371d121f5bbc2013":
        raise ValueError("Unexpected xAGNA 1.05 source archive")
    prefix = "xAGNA-ee919be35c1ef4bc4cfc2ad58fc1b1c1d0baf027/gamedata/"
    with ZipFile(animation_zip) as animations:
        entries = [p for p in animations.namelist() if p.startswith(prefix) and not p.endswith("/")]
        if not entries:
            raise ValueError("Missing xAGNA gamedata")
        for entry in entries:
            rel = str(PureWindowsPath(entry[len(prefix):])).lower()
            files.setdefault(rel, ZipPath(animations, entry))
        for name in BASE_MOTION_PATHS:
            files.pop(name, None)
        return write_archive(files)


def write_archive(files):
    header = b"[header]\r\nauto_load = true\r\ncreator = xrRazom-Anthology\r\nentry_point = $fs_root$\\gamedata\\\r\nlevel_name = single\r\nlevel_ver = 1.0\r\n"
    archive = BytesIO()
    archive.write(struct.pack("<II", 666, len(header)) + header)
    payload = BytesIO()
    directory = BytesIO()
    for name, file in sorted(files.items()):
        key = name.encode("ascii")
        data = file.read_bytes()
        offset = archive.tell() + 8 + payload.tell()
        size = len(data)
        directory.write(struct.pack("<HIII", len(key) + 16, size, size, zlib.crc32(data)))
        directory.write(key + struct.pack("<I", offset))
        payload.write(data)
    for tag, chunk in ((0, payload), (1, directory)):
        archive.write(struct.pack("<II", tag, chunk.tell()) + chunk.getvalue())
    raw = archive.getvalue()
    directory.seek(0)
    for name, file in sorted(files.items()):
        length, size, packed, crc = struct.unpack("<HIII", directory.read(14))
        assert directory.read(length - 16).decode("ascii") == name
        offset, = struct.unpack("<I", directory.read(4))
        data = raw[offset:offset + packed]
        assert size == len(data) and zlib.crc32(data) == crc and file.read_bytes() == data
    return raw

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("gns", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    files = {
        "Lan_Coop_anthology.bat": ADAPTER / "Lan_Coop_anthology.bat",
        "xrRazom/Launch.ps1": ADAPTER / "Launch.ps1",
        "xrRazom/bin/Start-xrRazom.exe": ROOT / "_build/Start-xrRazom.exe",
        "xrRazom/bin/AnthologyXRazom.exe": ROOT / "_build/_game/bin_dbg/AnomalyDX11AVX.exe",
        "xrRazom/bin/GameNetworkingSockets.dll": args.gns,
        "xrRazom/licenses/License.txt": ROOT / "License.txt",
        "xrRazom/licenses/NOTICE.txt": ROOT / "NOTICE.txt",
        "xrRazom/README_RU.txt": ADAPTER / "README_RU.txt",
    }
    for f in (ROOT / "3rd party/licenses").glob("*.txt"):
        files["xrRazom/licenses/" + f.name] = f
    temp = args.output.with_suffix(".pending")
    try:
        with ZipFile(temp, "w", ZIP_DEFLATED) as out:
            for name, path in files.items():
                out.write(path, name)
            out.writestr("xrRazom/archives/anthology_xrrazom.xdb0", make_archive())
        with ZipFile(temp) as check:
            assert check.testzip() is None
        temp.replace(args.output)
    finally:
        temp.unlink(missing_ok=True)

if __name__ == "__main__":
    main()
