#!/usr/bin/env python3
import os
import zipfile

ROOT = os.path.dirname(os.path.abspath(__file__))
EXCLUDE_DIRS = {".git", "dist", "__pycache__"}
EXCLUDE_FILES = {"README.md", "LICENSE", ".gitignore", "build.py"}


def read_version():
    with open(os.path.join(ROOT, "module.prop"), encoding="utf-8") as f:
        for line in f:
            if line.startswith("version="):
                return line.split("=", 1)[1].strip()
    return "dev"


def main():
    version = read_version()
    out_dir = os.path.join(ROOT, "dist")
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, "classfruit-privacy-hosts-%s.zip" % version)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for base, dirs, files in os.walk(ROOT):
            dirs[:] = sorted(d for d in dirs if d not in EXCLUDE_DIRS)
            for name in sorted(files):
                full = os.path.join(base, name)
                rel = os.path.relpath(full, ROOT).replace(os.sep, "/")
                if rel in EXCLUDE_FILES:
                    continue
                info = zipfile.ZipInfo.from_file(full, rel)
                info.compress_type = zipfile.ZIP_DEFLATED
                mode = 0o755 if (name == "update-binary" or name.endswith(".sh")) else 0o644
                info.external_attr = (0o100000 | mode) << 16
                with open(full, "rb") as fh:
                    z.writestr(info, fh.read())
    print(out)


if __name__ == "__main__":
    main()
