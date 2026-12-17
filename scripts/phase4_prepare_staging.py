#!/usr/bin/env python3
# Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"""Flatten unchanged Phase II nested JSON into UTF-8 CSV for Oracle SQL*Loader.

Usage from repository root: python scripts/phase4_prepare_staging.py
Keeps the five raw files byte-identical. Generates (not fabricates) observations.
Requires Python 3.9+ standard library only.
"""
from __future__ import annotations
from pathlib import Path
import csv
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw" / "provinces"
OUT = ROOT / "data" / "staging"
UPSTREAM = ("Derrick-MUGISHA/Rwanda-Province-District-Sector-Cell-Village---in-Rwanda")
EXPECTED = {
    "amajyaruguru.json": "ad6a46bdfb9097f5a44a64488a2a8963cf23fce0",
    "amajyepfo.json": "1dc18529c369014d6d9e061cd06fe75290bb3aea",
    "iburasirazuba.json": "a773ed2e9946637dff99d3859aebe8ab09959c3e",
    "iburengerazuba.json": "a8e0b46c19ebf4ce48eaa707a8381948eff61c8f",
    "umujyi-wa-kigali.json": "6180baef2a84c95d40a31bb9812c4f5c21c4b021"
}
COUNT = dict(province=5, district=30, sector=416, cell=2142, village=14816)

def sha_git_blob(raw: bytes) -> str:
    return hashlib.sha1(b"blob " + str(len(raw)).encode() + b"\0" + raw).hexdigest()

def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    sources = []
    counts = {key: 0 for key in COUNT}
    ids = set()

    def emit(filename, level, entry, parent=None):
        if not isinstance(entry, dict) or not entry.get("id") or not entry.get("name"):
            raise ValueError(f"Malformed {level} record in {filename}: {entry}")
        rid = entry["id"]
        if rid in ids:
            raise ValueError(f"Duplicate original record ID {rid}")
        ids.add(rid)
        counts[level] += 1
        rows.append((filename,level,rid,entry["name"],parent or "",entry.get("nep","")))

    for filename, expected_sha in EXPECTED.items():
        raw = (RAW / filename).read_bytes()
        digest = sha_git_blob(raw)
        if digest != expected_sha:
            raise ValueError(f"Original source changed: {filename}, expected {expected_sha}, got {digest}")
        data = json.loads(raw)
        label = filename.removesuffix(".json")
        source_url = (f"https://github.com/{UPSTREAM}/blob/main/data/provinces/{filename}")
        sources.append((
            label, data["country"], data["source"], data["sourceDate"],
            data["version"], data["dataVersion"], data["license"],
            data["codeStandard"], filename, source_url, digest
        ))
        for p in data["provinces"]:
            emit(filename, "province", p)
            for d in p["districts"]:
                emit(filename, "district", d, p["id"])
                for s in d["sectors"]:
                    emit(filename, "sector", s, d["id"])
                    for c in s["cells"]:
                        emit(filename, "cell", c, s["id"])
                        for v in c["villages"]:
                            emit(filename, "village", v, c["id"])

    if counts != COUNT:
        raise ValueError(f"Unexpected raw object counts: {counts}")
    if len(rows) != 17409 or len(sources) != 5:
        raise ValueError("Staging file size mismatch")

    for path, columns, data in (
        (OUT/"phase4_units.csv",
         ("raw_file","raw_level","raw_id","raw_name","raw_parent_id","raw_nep"), rows),
        (OUT/"phase4_sources.csv",
         ("snapshot_id","country","source_title","source_date_text","source_version",
          "dataset_version","license","code_standard","original_filename","source_url","original_git_sha"),sources)
    ):
        with path.open("w",encoding="utf-8",newline="") as stream:
            writer = csv.writer(stream,lineterminator="\n")
            writer.writerow(columns)
            writer.writerows(data)
        print(f"{path.relative_to(ROOT)}: {len(data):,} rows")
    print("Source counts:", counts)
    print("SUCCESS: raw files untouched, all IDs preserved; DO NOT edit originals.")

if __name__ == "__main__":
    main()
