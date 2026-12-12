"""Create a marked synthetic profile that exercises Tamil and emoji rendering.

The input must be an existing conversations.db from a synthetic history fixture.
Only chat names, previews and text rows are changed; no session keys are copied.
"""

import argparse
import pathlib
import shutil
import sqlite3

GROUP = "120363000000001@g.us"
ALICE = "15550000001@s.whatsapp.net"
BUSINESS = "15550000003@s.whatsapp.net"
OWN = "15550000000@s.whatsapp.net"

MESSAGES = [
    ("malayalam-greeting", GROUP, "90000004@lid", 0,
     "നമസ്കാരം! സുഖമാണോ? 🙏", "received", 1_800_000_099),
    ("devanagari-greeting", GROUP, "90000005@lid", 0,
     "नमस्ते! कैसे हैं? 🙏", "received", 1_800_000_100),
    ("tamil-greeting", GROUP, "90000004@lid", 0,
     "வணக்கம்! நலமா? 😀", "received", 1_800_000_101),
    ("tamil-meeting", GROUP, "90000005@lid", 0,
     "நாளை காலை ஒன்பது மணிக்கு சந்திப்போம்.", "received", 1_800_000_102),
    ("tamil-thanks", GROUP, OWN, 1,
     "நன்றி! நாளை பார்க்கலாம் 👍", "delivered", 1_800_000_103),
]


def seed(base, output):
    if output.exists():
        raise SystemExit(f"Refusing to replace an existing profile: {output}")
    output.mkdir(parents=True)
    shutil.copyfile(base / "conversations.db", output / "conversations.db")
    database = sqlite3.connect(output / "conversations.db")
    database.execute("UPDATE conversations SET name=? WHERE chat=?", ("தமிழ் குழு 😎", GROUP))
    database.execute("UPDATE conversations SET name=? WHERE chat=?", ("Zindha😎", ALICE))
    database.execute("UPDATE conversations SET name=? WHERE chat=?", ("தமிழ் வாடிக்கையாளர்", BUSINESS))
    database.execute("UPDATE conversations SET name=? WHERE chat=?", ("സുരേഷ്", "90000002@lid"))
    database.execute("UPDATE conversations SET name=? WHERE chat=?", ("सुरेश", "15550000006@s.whatsapp.net"))
    database.execute(
        "UPDATE conversations SET timestamp=? WHERE chat=?", (1_800_000_103, GROUP)
    )
    database.execute(
        "UPDATE chat_previews SET preview=?, timestamp=?, from_me=? WHERE chat=?",
        ("You: நன்றி! நாளை பார்க்கலாம் 👍", 1_800_000_103, 1, GROUP),
    )
    for identity, chat, sender, from_me, body, state, timestamp in MESSAGES:
        database.execute(
            "INSERT OR REPLACE INTO messages"
            "(id,chat,sender,from_me,body,state,timestamp,error,attachment,quote,edited,reactions) "
            "VALUES(?,?,?,?,?,?,?,NULL,NULL,NULL,0,'[]')",
            (identity, chat, sender, from_me, body, state, timestamp),
        )
        database.execute(
            "INSERT OR REPLACE INTO history_message_keys(chat,sender,id,from_me) VALUES(?,?,?,?)",
            (chat, sender, identity, from_me),
        )
    database.commit()
    database.execute("PRAGMA wal_checkpoint(TRUNCATE)")
    database.close()
    (output / "SYNTHETIC-FIXTURE.txt").write_text(
        "Synthetic chat-name and Tamil/emoji rendering fixture. "
        "No real account or session keys.\n",
        encoding="utf-8",
    )
    print(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=pathlib.Path, help="directory containing conversations.db")
    parser.add_argument("output", type=pathlib.Path)
    args = parser.parse_args()
    seed(args.base, args.output)
