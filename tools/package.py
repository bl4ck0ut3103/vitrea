"""Build the Vitrea mod and both required graphics packs as reproducible ZIPs."""
import argparse
import filecmp
import json
import re
import shutil
import stat
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
MODS = ("vitrea", "vitrea-graphics-1", "vitrea-graphics-2")
DEFAULT = ROOT.with_name(ROOT.name + "-Packages")
META = {"info.json", "changelog.txt", "thumbnail.png"}
CORE = {"settings.lua", "data.lua", "data-final-fixes.lua", "control.lua", "SOUND-CREDITS.md"}
SPRITES = {"brood": MODS[1], "fields": MODS[2], "strata": MODS[2], "crown-mill": MODS[2]}
TYPES = {
    "field-guide": {".lua"}, "graphics": {".lua", ".png"}, "icons": {".png"},
    "locale": {".cfg"}, "migrations": {".json", ".lua"}, "prototypes": {".lua"},
    "scripts": {".lua"}, "shared": {".lua"}, "sound": {".ogg"},
}


def files(path):
    attrs = getattr(path.lstat(), "st_file_attributes", 0)
    if path.is_symlink() or attrs & stat.FILE_ATTRIBUTE_REPARSE_POINT:
        raise ValueError(f"Linked path: {path}")
    if re.search(r"^\.|[\\:]|(?:^|[-_.])tests?(?:[-_.]|$)", path.name, re.I):
        raise ValueError(f"Unexpected path: {path}")
    if path.is_dir():
        for child in path.iterdir():
            yield from files(child)
    elif path.is_file() and path.stat().st_size:
        yield path
    else:
        raise ValueError(f"Empty or irregular file: {path}")


def validate_metadata(mod, paths, version):
    info = json.loads(paths["info.json"].read_text(encoding="utf-8-sig"))
    main = mod == MODS[0]
    required = ["base >= 2.1.0"]
    actual = info["dependencies"]
    if not isinstance(actual, list) or not all(isinstance(d, str) for d in actual):
        raise ValueError(f"Expected a list of dependencies in {mod}/info.json")
    if main:
        version = info["version"]
        if not isinstance(version, str) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
            raise ValueError("Invalid Vitrea version")
        required += ["space-age >= 2.1.0", *(f"{name} = {version}" for name in MODS[1:])]
        actual = [d for d in actual if not d.startswith("! ")]
    if (info["name"] != mod or info["version"] != version or info["factorio_version"] != "2.1"
            or info.get("space_travel_required", False) is not main or sorted(actual) != sorted(required)):
        raise ValueError(f"Inconsistent package metadata in {mod}/info.json")
    return version


def packages():
    result, seen, families = {}, set(), set()
    version = None
    for mod in MODS:
        folder = ROOT / mod
        paths = {p.relative_to(folder).as_posix(): p for p in files(folder)}
        required = META | CORE if mod == MODS[0] else META
        if not required <= paths.keys():
            raise ValueError(f"Missing files in {mod}: {sorted(required - paths.keys())}")
        version = validate_metadata(mod, paths, version)
        for name in paths.keys() - META:
            parts = Path(name).parts
            suffix = Path(name).suffix
            owner = MODS[0]
            if name not in CORE and (len(parts) < 2 or suffix not in TYPES.get(parts[0], ())):
                raise ValueError(f"Unexpected file: {mod}/{name}")
            if parts[0] == "graphics" and suffix == ".png" and parts[1] in SPRITES:
                owner = SPRITES[parts[1]]
                families.add(parts[1])
            if owner != mod or name.casefold() in seen:
                raise ValueError(f"Misplaced or duplicate file: {mod}/{name}")
            seen.add(name.casefold())
        result[f"{mod}_{version}"] = paths
    if families != SPRITES.keys():
        raise ValueError(f"Missing sprite folders: {sorted(SPRITES.keys() - families)}")
    return result


def build(out):
    out = out.expanduser().resolve()
    if any(out.is_relative_to(ROOT / mod) for mod in MODS):
        raise ValueError("Choose an output directory outside the mod folders")
    sources = packages()
    out.mkdir(parents=True, exist_ok=True)
    targets = [out / (name + ".zip") for name in sources]
    with TemporaryDirectory(dir=out) as work:
        pending = []
        for target in targets:
            staged = Path(work) / target.name
            with ZipFile(staged, "x") as archive:
                for relative, path in sorted(sources[target.stem].items()):
                    # ZipInfo uses a fixed date and stores bytes without a compressor.
                    entry = ZipInfo(f"{target.stem}/{relative}")
                    entry.create_system = 3
                    entry.external_attr = 0o100644 << 16
                    archive.writestr(entry, path.read_bytes())
            exists = target.exists()
            if target.is_symlink() or (exists and not filecmp.cmp(staged, target, shallow=False)):
                raise FileExistsError(f"Conflict at {target}. Choose another --out.")
            if not exists:
                pending.append((staged, target))
        # Publish only after checking all three destinations. Preserve identical ZIPs.
        created = []
        try:
            for staged, target in pending:
                with staged.open("rb") as source, target.open("xb") as dest:
                    created.append(target)
                    shutil.copyfileobj(source, dest)
        except BaseException:
            for target in created:
                target.unlink(missing_ok=True)
            raise
    return targets


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=DEFAULT, help="Output directory")
    for package in build(parser.parse_args().out):
        print(package)
