# Scripts/build-companion-index.py
"""Index the existing English Quran translation without modifying its source."""
import json
from pathlib import Path
import sqlite3

resources = Path(__file__).resolve().parents[1] / "Packages/DeenBuddyKit/Sources/DeenBuddyKit/Resources"
names = {item["id"]: item["title"] for item in json.loads((resources / "Quran/surahs.json").read_text())}
output = resources / "Companion/quran-fts.sqlite3"
temporary = output.with_suffix(".tmp")
temporary.unlink(missing_ok=True)
with sqlite3.connect(temporary) as db:
    db.execute("CREATE VIRTUAL TABLE passages USING fts5(surah UNINDEXED, verse UNINDEXED, body, title, tokenize='unicode61')")
    rows = []
    for line in (resources / "Quran/en.pickthall.txt").read_text().splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        surah, verse, text = line.split("|", 2)
        rows.append((int(surah), int(verse), text, names[int(surah)]))
    assert len(rows) == len({row[:2] for row in rows}) == 6236
    db.executemany("INSERT INTO passages VALUES (?,?,?,?)", rows)
    db.execute("INSERT INTO passages(passages) VALUES ('optimize')")
    assert db.execute("PRAGMA integrity_check").fetchone() == ("ok",)
temporary.replace(output)
