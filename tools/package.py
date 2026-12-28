"""Build a reproducible Factorio archive from the playable mod directory."""
import argparse
import filecmp
import json
import re
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "vitrea"
DEFAULT = ROOT.with_name(ROOT.name + "-Packages")


def build(out):
    info = json.loads((MOD / "info.json").read_text(encoding="utf-8-sig"))
    if info["name"] != "vitrea" or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", info["version"]):
        raise ValueError("Invalid mod name or version in vitrea/info.json")
    name = f"vitrea_{info['version']}"
    if out == MOD or MOD in out.parents:
        raise ValueError("Choose an output directory outside vitrea/")
    out.mkdir(parents=True, exist_ok=True)
    target = out / (name + ".zip")
    with TemporaryDirectory(dir=out) as work:
        staged = Path(work) / target.name
        with ZipFile(staged, "x") as archive:
            for path in sorted(MOD.rglob("*"), key=Path.as_posix):
                if path.is_symlink() or getattr(path, "is_junction", lambda: False)():
                    raise ValueError(f"Linked path in mod folder: {path}")
                if path.is_dir():
                    continue
                relative = path.relative_to(MOD)
                if path.suffix not in {".lua", ".json", ".cfg", ".png", ".ogg", ".md", ".txt"}:
                    raise ValueError(f"Unexpected file in mod folder: {relative}")
                # ZipInfo uses a fixed date and stores bytes without a compressor.
                entry = ZipInfo(f"{name}/{relative.as_posix()}")
                entry.create_system = 3
                entry.external_attr = 0o100644 << 16
                archive.writestr(entry, path.read_bytes())
        if target.exists():
            if not filecmp.cmp(staged, target, shallow=False):
                raise FileExistsError(f"Different archive exists at {target}. Choose another --out.")
        else:
            with staged.open("rb") as source, target.open("xb") as dest:
                shutil.copyfileobj(source, dest)
    return target


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=DEFAULT, help="Output directory")
    print(build(parser.parse_args().out.expanduser().resolve()))
