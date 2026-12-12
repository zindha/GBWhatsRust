"""Create a synthetic profile whose first conversation exercises link rendering.

The base profile must already contain a `conversations.db` from a synthetic
fixture. No account, session keys or real message content are copied.
"""

import argparse
import pathlib
import shutil
import sqlite3

CHAT = "15550009999@s.whatsapp.net"
SENDER = "15550008888@s.whatsapp.net"
NAME = "Link demo"
TIMESTAMP = 1_800_000_950
MESSAGES = [
    ("link-order", "Order details: amazon.in/orders/4567 — track it here "
     "https://example.com/track/ABC123.", "received", 1_800_000_941),
    ("link-catalogue", "Catalogue: www.example.org (opens in your browser).",
     "received", 1_800_000_942),
    ("link-mailto", "Questions? mailto:support@example.com", "received",
     1_800_000_943),
    ("link-unicode", "தமிழ்: example.com அடுத்து https://example.com/ta.",
     "received", 1_800_000_944),
    ("link-reply", "Thanks, I will check both links.", "read", 1_800_000_945),
]


def seed(base, output):
    if output.exists():
        raise SystemExit(f"Refusing to replace an existing profile: {output}")
    output.mkdir(parents=True)
    shutil.copyfile(base / "conversations.db", output / "conversations.db")

    database = sqlite3.connect(output / "conversations.db")
    database.execute("DELETE FROM messages WHERE chat=?", (CHAT,))
    database.execute("DELETE FROM conversations WHERE chat=?", (CHAT,))
    database.execute("DELETE FROM chat_previews WHERE chat=?", (CHAT,))
    database.execute("DELETE FROM history_message_keys WHERE chat=?", (CHAT,))
    database.execute(
        "INSERT INTO conversations(chat,name,timestamp,unread_count) VALUES(?,?,?,?)",
        (CHAT, NAME, TIMESTAMP, 0),
    )
    for identity, body, state, timestamp in MESSAGES:
        outgoing = identity == "link-reply"
        sender = "15550000000@s.whatsapp.net" if outgoing else SENDER
        database.execute(
            "INSERT INTO messages"
            "(id,chat,sender,from_me,body,state,timestamp,error,attachment,quote,edited,reactions) "
            "VALUES(?,?,?,?,?,?,?,NULL,NULL,NULL,0,'[]')",
            (identity, CHAT, sender, int(outgoing), body, state, timestamp),
        )
        database.execute(
            "INSERT OR REPLACE INTO history_message_keys(chat,sender,id,from_me) "
            "VALUES(?,?,?,?)",
            (CHAT, sender, identity, int(outgoing)),
        )
    latest = MESSAGES[-1][3]
    preview = f"You: {MESSAGES[-1][1]}"
    database.execute(
        "INSERT INTO chat_previews(chat,preview,timestamp,from_me) VALUES(?,?,?,1)",
        (CHAT, preview, latest),
    )
    database.commit()
    database.execute("PRAGMA wal_checkpoint(TRUNCATE)")
    database.close()
    (output / "SYNTHETIC-FIXTURE.txt").write_text(
        "Synthetic link-rendering fixture. No real account, session keys or "
        "WhatsApp message content.\n",
        encoding="utf-8",
    )
    print(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=pathlib.Path, help="directory containing conversations.db")
    parser.add_argument("output", type=pathlib.Path)
    args = parser.parse_args()
    seed(args.base, args.output)
