#!/usr/bin/env python3
"""Generate fs-manifest.json listing OpenTaiko game data files for Emscripten lazy/preload MEMFS mounting."""
import json
import os
import sys

def main():
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    data_dir = os.path.join(repo_root, "OpenTaiko-src", "OpenTaiko")
    out_path = os.path.join(repo_root, "OpenTaiko.Wasm", "wwwroot", "fs-manifest.json")

    include_dirs = ["System", "Lang", "Global", "Databases", "Songs"]
    include_files = ["Saves.db3", "CharaScript.lua"]

    dirs = []
    files = []

    for rel_dir in include_dirs:
        full_dir = os.path.join(data_dir, rel_dir)
        if not os.path.isdir(full_dir):
            continue
        for root, subdirs, filenames in os.walk(full_dir):
            subdirs.sort()
            filenames.sort()
            rel_root = os.path.relpath(root, data_dir).replace("\\", "/")
            dirs.append(rel_root)
            for name in filenames:
                fpath = os.path.join(root, name)
                if not os.path.isfile(fpath):
                    continue
                rel_file = f"{rel_root}/{name}"
                # Store relative path and byte size
                files.append([rel_file, os.path.getsize(fpath)])

    for name in include_files:
        fpath = os.path.join(data_dir, name)
        if os.path.isfile(fpath):
            files.append([name, os.path.getsize(fpath)])

    manifest = {"dirs": dirs, "files": files}
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, separators=(",", ":"))

    total_bytes = sum(sz for _, sz in files)
    print(f"Wrote {out_path}: {len(dirs)} dirs, {len(files)} files ({total_bytes / (1024*1024):.1f} MB)")

if __name__ == "__main__":
    main()
