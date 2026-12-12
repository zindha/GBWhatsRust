"""Create a marked synthetic profile with one locally saved inline image.

The base profile must already contain a `conversations.db` from a synthetic
fixture. The new photo is generated locally with Pillow; no real account,
session key or WhatsApp media is copied or downloaded.
"""

import argparse
import json
import pathlib
import shutil
import sqlite3

from PIL import Image, ImageDraw

GROUP = "120363000000001@g.us"
OWN = "15550000000@s.whatsapp.net"
CAPTION = "நாளை காலை சந்திப்போம். இந்தப் படத்தைப் பாருங்கள்! 😀"
MESSAGE_ID = "tamil-photo"
TIMESTAMP = 1_800_000_104


def make_photo(path):
    width, height = 1024, 768
    image = Image.new("RGB", (width, height))
    draw = ImageDraw.Draw(image)
    for y in range(height):
        t = y / (height - 1)
        draw.line(
            [(0, y), (width, y)],
            fill=(int(24 + 70 * t), int(70 + 80 * t), int(140 + 40 * t)),
        )
    draw.ellipse([690, 90, 850, 250], fill=(255, 206, 84))
    draw.polygon(
        [(0, 560), (220, 330), (420, 560), (610, 300), (820, 560), (1024, 400), (1024, 768), (0, 768)],
        fill=(31, 62, 74),
    )
    draw.polygon(
        [(0, 610), (260, 470), (470, 610), (700, 430), (1024, 640), (1024, 768), (0, 768)],
        fill=(15, 39, 49),
    )
    draw.rectangle([0, 640, width, height], fill=(18, 122, 138))
    for x in range(-100, width + 100, 90):
        draw.line([(x, 640), (x - 120, 768)], fill=(30, 158, 170), width=7)
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, format="JPEG", quality=86, optimize=True)


def seed(base, output, photo_source=None):
    if output.exists():
        raise SystemExit(f"Refusing to replace an existing profile: {output}")
    output.mkdir(parents=True)
    shutil.copyfile(base / "conversations.db", output / "conversations.db")

    photo = output / "downloads" / "synthetic-tamil-photo.jpg"
    if photo_source:
        shutil.copyfile(photo_source, photo)
    else:
        make_photo(photo)

    attachment = {
        "name": "photo.jpg",
        "kind": "image",
        "size": photo.stat().st_size,
        "direct_path": "/synthetic/photo",
        "media_key": [0] * 32,
        "sha256": [0] * 32,
        "encrypted_sha256": [0] * 32,
        "local_path": str(photo.resolve()),
    }
    database = sqlite3.connect(output / "conversations.db")
    database.execute("DELETE FROM messages WHERE id=?", (MESSAGE_ID,))
    database.execute(
        "INSERT INTO messages"
        "(id,chat,sender,from_me,body,state,timestamp,error,attachment,quote,edited,reactions) "
        "VALUES(?,?,?,?,?,?,?,NULL,?,NULL,0,'[]')",
        (
            MESSAGE_ID,
            GROUP,
            OWN,
            0,
            CAPTION,
            "delivered",
            TIMESTAMP,
            json.dumps(attachment, separators=(",", ":")),
        ),
    )
    database.execute(
        "INSERT OR REPLACE INTO history_message_keys(chat,sender,id,from_me) VALUES(?,?,?,?)",
        (GROUP, OWN, MESSAGE_ID, 0),
    )
    database.execute(
        "UPDATE conversations SET timestamp=? WHERE chat=?", (TIMESTAMP, GROUP)
    )
    database.execute(
        "UPDATE chat_previews SET preview=?, timestamp=?, from_me=? WHERE chat=?",
        (f"You: {CAPTION}", TIMESTAMP, 1, GROUP),
    )
    database.commit()
    database.execute("PRAGMA wal_checkpoint(TRUNCATE)")
    database.close()
    (output / "SYNTHETIC-FIXTURE.txt").write_text(
        "Synthetic Tamil/emoji plus inline-image rendering fixture. "
        "No real account, session keys or WhatsApp media.\n",
        encoding="utf-8",
    )
    print(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=pathlib.Path, help="directory containing conversations.db")
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument(
        "--photo",
        type=pathlib.Path,
        help="optional existing JPEG; otherwise a synthetic scene is generated",
    )
    args = parser.parse_args()
    seed(args.base, args.output, args.photo)
