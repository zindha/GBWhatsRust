"""Create synthetic WhatsApp protobuf/zlib history fixtures (no account data)."""

import argparse
import pathlib
import random
import zlib


def varint(value):
    result = bytearray()
    while value > 127:
        result.append((value & 127) | 128)
        value >>= 7
    result.append(value)
    return bytes(result)


def number(field, value):
    return varint(field << 3) + varint(value)


def data(field, value):
    if isinstance(value, str):
        value = value.encode("utf-8")
    return varint((field << 3) | 2) + varint(len(value)) + value


def message(chat, identity, text, timestamp, sender=None, from_me=False, template=False):
    key = data(1, chat) + number(2, from_me) + data(3, identity)
    if sender:
        key += data(4, sender)
    # Message.templateMessage(25).hydratedTemplate(4).hydratedContentText(6).
    payload = data(25, data(4, data(6, text))) if template else data(1, text)
    web = data(1, key) + data(2, payload) + number(3, timestamp)
    return data(2, data(1, web))


def conversation(chat, name, messages=(), unread=0, archived=False, timestamp=1_800_000_100):
    return (data(1, chat) + b"".join(messages) + number(5, timestamp)
            + number(6, unread) + data(13, name) + number(16, archived))


def chunk(conversations, kind=0, progress=100, extra=b""):
    return zlib.compress(number(1, kind) + b"".join(data(2, c) for c in conversations)
                         + number(5, 0) + number(6, progress) + extra)


def small_fixture(kind=0):
    alice = "15550000001@s.whatsapp.net"
    lid = "90000002@lid"
    business = "90000003@lid"
    group = "120363000000001@g.us"
    archived = "15550000006@s.whatsapp.net"
    own = "15550000000@s.whatsapp.net"
    return chunk([
        conversation(alice, "Alice - customer", [
            message(alice, "alice-new", "Please confirm the delivery", 1_800_000_100),
            message(alice, "alice-old", "Hello from Alice", 1_800_000_000)], unread=3),
        conversation(lid, "LID-only customer", [
            message(lid, "lid-message", "Delivery on Tuesday", 1_800_000_090)], unread=1),
        conversation(business, "Northwind Supplies", [
            message(business, "template-message", "Your business order is ready", 1_800_000_080,
                    template=True)], unread=2),
        conversation(group, "Dispatch group", [
            message(group, "same-id", "Loading bay is ready", 1_800_000_070, "90000004@lid"),
            message(group, "same-id", "Truck arrives at ten", 1_800_000_071, "90000005@lid")], unread=4),
        conversation(archived, "Archived customer", [
            message(archived, "archived-message", "Invoice received", 1_800_000_060)],
            unread=7, archived=True),
        conversation("15550000007@s.whatsapp.net", "Metadata only customer", timestamp=1_800_000_050),
        conversation(own, "You", [message(own, "self-existing", "Hello", 1_800_000_040, from_me=True)]),
    ], kind=kind, extra=data(15, data(1, "15550000003@s.whatsapp.net") + data(2, business)))


def large_fixtures(output):
    rng = random.Random(719294)
    offset = 0
    for ordinal, count in enumerate((43, 34, 60)):
        conversations = []
        for index in range(offset, offset + count):
            chat = f"15551{index:06d}@s.whatsapp.net"
            messages = []
            for item in range(800):
                unique = "".join(rng.choice("abcdefghijklmnopqrstuvwxyz0123456789") for _ in range(96))
                body = f"Synthetic import {index}/{item} {unique} " + "business fixture " * 28
                messages.append(message(chat, f"fixture-{index}-{item}", body,
                                        1_800_000_000 + item))
            conversations.append(conversation(chat, f"Synthetic customer {index:03d}", messages,
                                              unread=index % 8, timestamp=1_800_000_799))
        payload = chunk(conversations, kind=0 if ordinal == 0 else 3,
                        progress=(30, 65, 100)[ordinal])
        target = output / f"large-{ordinal}.zlib"
        target.write_bytes(payload)
        print(f"{target}: {count} conversations, {count * 800} messages, {len(payload)} compressed bytes")
        offset += count


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument("--large", action="store_true")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    if args.large:
        large_fixtures(args.output)
    else:
        path = args.output / "business-initial.zlib"
        path.write_bytes(small_fixture())
        print(path)
        recent = args.output / "business-recent.zlib"
        recent.write_bytes(small_fixture(kind=3))
        print(recent)
