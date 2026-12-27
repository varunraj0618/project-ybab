#!/usr/bin/env python3
"""Write a file of invented logs, for screenshots and trying the app out. Usage: sample_logs.py <output.json>"""
import json
import sys
import time

now, hour, docs = int(time.time() * 1000), 3_600_000, {}


def add(kind, hours_ago, **fields):
    t = int(now - hours_ago * hour)
    month = time.strftime("%Y-%m", time.localtime(t / 1000))
    docs[f"months/{month}/events/s{len(docs)}"] = {"kind": kind, "t": t, "notes": "", **fields}


for i in range(60):
    ago = 0.7 + i * 3
    kind = "formula_bottle" if i % 3 else "breast_milk_bottle"
    add("feed", ago, end=int(now - ago * hour), type=kind, dur=None, l=None, r=None, last=None, ml=70 + i * 7 % 40)
    add("diaper", ago + 0.4, type=["wet", "mixed", "wet", "dirty"][i % 4], size=None)
    if i % 2:
        add("pump", ago + 1, end=int(now - (ago + 1) * hour), dur=None, lml=None, rml=None, ml=50 + i % 5 * 10)
for i in range(6):
    add("weight", 20 + i * 24, g=4300 - i * 30)
born = time.strftime("%Y-%m-%d", time.localtime(time.time() - 45 * 86400))
docs["settings/main"] = {"name": "Sample", "dob": born, "due": "", "corrected": False, "presets": [60, 90, 120],
                         "milk": "formula_bottle", "flat": 0, "unit": "ml"}
with open(sys.argv[1], "w", encoding="utf-8") as out:
    json.dump({"format": "little-bean", "version": 1, "docs": docs}, out)
