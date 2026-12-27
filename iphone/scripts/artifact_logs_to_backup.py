#!/usr/bin/env python3
"""Join database exports from the "Little Bean" Claude artifact into one backup file the app can import.

Usage: artifact_logs_to_backup.py <output.json> <collection>=<export file> ...
  e.g. artifact_logs_to_backup.py backup.json months/2026-12/events=dec.txt settings=settings.txt

An export file has one JSON object per line with "id" and "data". The output is private
family data: never commit it, because this repository is public.
"""
import json
import sys

# Bookkeeping for syncs that only run inside Claude.
SKIP = {"settings/widget", "settings/hatch"}


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    docs = {}
    for arg in sys.argv[2:]:
        collection, path = arg.split("=", 1)
        with open(path, encoding="utf-8") as lines:
            for line in filter(str.strip, lines):
                row = json.loads(line)
                key = f"{collection}/{row['id']}"
                if key not in SKIP:
                    docs[key] = row["data"]
    with open(sys.argv[1], "w", encoding="utf-8") as out:
        json.dump({"format": "little-bean", "version": 1, "docs": docs}, out, sort_keys=True)
    print(f"{len(docs)} records")


if __name__ == "__main__":
    main()
