"""Seed an isolated profile with retained synthetic chunks for the real importer.

The GUI will still connect as an unpaired account. This does not simulate an
online connection and never copies or uses real session keys.
"""

import argparse
import json
import pathlib
import sqlite3


def seed(profile, fixture_directory):
    if profile.exists():
        raise SystemExit(f"Refusing to replace an existing profile: {profile}")
    profile.mkdir(parents=True)
    database = sqlite3.connect(profile / "conversations.db")
    database.execute("""CREATE TABLE history_sync_chunks (
        key TEXT PRIMARY KEY, sender TEXT NOT NULL, sync_type BIGINT NOT NULL,
        chunk_order BIGINT, progress BIGINT, notification BLOB NOT NULL,
        compressed BLOB, state TEXT NOT NULL DEFAULT 'pending',
        conversations BIGINT NOT NULL DEFAULT 0, messages BIGINT NOT NULL DEFAULT 0,
        error TEXT)""")
    database.execute("CREATE TABLE local_preferences (key TEXT PRIMARY KEY, value TEXT NOT NULL)")
    database.execute("INSERT INTO local_preferences(key,value) VALUES('compact_density','true')")
    files = sorted(fixture_directory.glob("*.zlib"))
    if not files:
        raise SystemExit("No .zlib fixtures found")
    for ordinal, source in enumerate(files):
        identity = f"SYNTHETIC-{source.stem}"
        own = "15550000000@s.whatsapp.net"
        key = json.dumps([own, own, identity], separators=(",", ":"))
        kind = 0 if ordinal == 0 else 3
        progress = 100 if ordinal == len(files) - 1 else (30, 65)[ordinal]
        database.execute("INSERT INTO history_sync_chunks"
                         "(key,sender,sync_type,chunk_order,progress,notification,compressed) "
                         "VALUES(?,?,?,?,?,?,?)",
                         (key, own, kind, ordinal, progress, b"synthetic fixture notification",
                          source.read_bytes()))
    database.commit()
    database.close()
    (profile / "SYNTHETIC-FIXTURE.txt").write_text(
        "Synthetic history fixture. No real account/session keys.\n", encoding="utf-8")
    print(profile)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", type=pathlib.Path)
    parser.add_argument("fixtures", type=pathlib.Path)
    args = parser.parse_args()
    seed(args.profile, args.fixtures)
