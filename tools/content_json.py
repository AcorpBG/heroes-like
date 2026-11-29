#!/usr/bin/env python3
"""The row-per-line JSON layout of the large content files.

A content file such as content/units.json holds one object whose lists carry
hundreds of records. Written on one line, every edit is a whole-file diff: it
cannot be reviewed, and two sessions editing different records collide. Here
each record of a top-level list takes one line, so a change to one unit is a
one-line diff. The data is unchanged; only the whitespace differs.

    python tools/content_json.py content/units.json ...   # rewrite in this layout
    python tools/content_json.py --check                   # fail if a listed file is not in it

Tools that write these files call `write(path, data)` or `dumps(data)`.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# The content files kept in this layout. tools/core_suite.py's content check
# does not read this list; `--check` with no paths does.
ROW_FILES = (
    "content/units.json",
    "content/encounters.json",
    "content/unit_art_manifest.json",
    "content/unit_animation_manifest.json",
    "content/generated_neutral_companies.json",
)


def dumps(data) -> str:
    """One record of each top-level list per line; everything else compact."""
    if not isinstance(data, dict):
        return json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n"
    lines = ["{"]
    keys = list(data)
    for index, key in enumerate(keys):
        value = data[key]
        tail = "," if index < len(keys) - 1 else ""
        if isinstance(value, list):
            lines.append(" %s: [" % json.dumps(key))
            for row_index, row in enumerate(value):
                comma = "," if row_index < len(value) - 1 else ""
                lines.append("  " + json.dumps(row, ensure_ascii=False, separators=(",", ":")) + comma)
            lines.append(" ]" + tail)
        else:
            lines.append(" %s: %s%s" % (json.dumps(key), json.dumps(value, ensure_ascii=False), tail))
    lines.append("}")
    return "\n".join(lines) + "\n"


def write(path, data) -> None:
    Path(path).write_text(dumps(data), encoding="utf-8", newline="\n")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="*", help="files to rewrite; default: the files this layout is kept for")
    parser.add_argument("--check", action="store_true", help="change nothing; fail if a file is not in the layout")
    args = parser.parse_args()
    paths = [Path(p) for p in args.paths] or [ROOT / p for p in ROW_FILES]
    stale = []
    for path in paths:
        current = path.read_text(encoding="utf-8")
        text = dumps(json.loads(current))
        if text == current:
            continue
        stale.append(path)
        if not args.check:
            path.write_text(text, encoding="utf-8", newline="\n")
            print("rewrote %s" % path)
    if args.check and stale:
        print("not in the row-per-line layout (run tools/content_json.py): %s" % ", ".join(str(p) for p in stale))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
