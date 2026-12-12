"""Summarize real GUI/import evidence; fail if requested budgets are exceeded."""

import argparse
import json
import pathlib
import re
import sqlite3


def load(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def summarize(measurement, profile):
    summary = load(measurement / "summary.json")
    diagnostics = load(profile / "diagnostics.json")
    logarithm = (profile / "whatsrust.log").read_text(encoding="utf-8")
    elapsed = re.findall(r"Retained history recovery complete; chunks=(\d+) elapsed_ms=(\d+)", logarithm)
    if not elapsed:
        raise SystemExit("No completed import timing was recorded")
    chunks, milliseconds = map(int, elapsed[-1])
    overall = summary["CompleteSamplesOverall"]
    native = summary["NativeHighWatermarks"]
    one_process = overall["ProcessCount"]["Max"] == 1
    if not one_process:
        raise SystemExit("Native peaks cannot be labeled whole-tree peaks for this run")
    mib = 1_048_576
    working_peak = max(native["WorkingSetSumBytes"], overall["WorkingSetBytes"]["Max"]) / mib
    private_peak = max(native["CommitSumBytes"], overall["PrivateBytes"]["Max"]) / mib
    idle_working = summary["Idle"]["WorkingSetBytes"]["Median"] / mib
    idle_private = summary["Idle"]["PrivateBytes"]["Median"] / mib
    database = sqlite3.connect((profile / "conversations.db").as_uri() + "?mode=ro", uri=True)
    chats = database.execute("SELECT COUNT(*) FROM conversations").fetchone()[0]
    seen = database.execute("SELECT COUNT(*) FROM history_message_keys").fetchone()[0]
    retained = database.execute("SELECT COUNT(*) FROM messages").fetchone()[0]
    integrity = database.execute("PRAGMA integrity_check").fetchone()[0]
    imported = database.execute("SELECT sync_type,conversations,messages,state FROM history_sync_chunks ORDER BY rowid").fetchall()
    database.close()
    maximum_update = diagnostics["ui_performance"]["max_update_ms"]
    report = {
        "Succeeded": summary["Succeeded"] and summary["IncompleteSamples"] == 0 and integrity == "ok"
        and chats == 137 and seen == 109600 and retained == 10000 and chunks == 3
        and diagnostics["history_sync"]["phase"] == "complete"
        and working_peak <= 140 and private_peak <= 108
        and idle_working < 95.207 and idle_private < 87.699 and maximum_update <= 200,
        "SyntheticOnly": True,
        "ObservedProcesses": 1,
        "ImportWorkingSetPeakMiB": working_peak,
        "ImportPrivateCommitPeakMiB": private_peak,
        "SampledPrivateBytesPeakMiB": overall["PrivateBytes"]["Max"] / mib,
        "PeakScope": "Single-process whole tree, Windows lifetime high-water marks; covers import and startup through idle. Private commit peak uses PeakPagefileUsage, alongside sampled PrivateMemorySize64.",
        "ImportElapsedSeconds": milliseconds / 1000,
        "IdleWorkingSetMedianMiB": idle_working,
        "IdlePrivateBytesMedianMiB": idle_private,
        "IdleWorkingSetP95MiB": summary["Idle"]["WorkingSetBytes"]["P95"] / mib,
        "IdlePrivateBytesP95MiB": summary["Idle"]["PrivateBytes"]["P95"] / mib,
        "MaxAppUpdateMilliseconds": maximum_update,
        "FrameTimingScope": diagnostics["ui_performance"]["scope"],
        "Frames": diagnostics["ui_performance"]["frames"],
        "ImportedChunks": imported,
        "DistinctChats": chats,
        "MessageIdentities": seen,
        "RetainedMessages": retained,
        "DatabaseIntegrity": integrity,
        "Cleanup": summary["Cleanup"],
        "ProtocolThreadJoined": "Protocol thread joined" in logarithm,
        "MeasurementSummary": str(measurement / "summary.json"),
        "Profile": str(profile),
    }
    destination = measurement / "history-proof.json"
    destination.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))
    if not report["Succeeded"] or not report["ProtocolThreadJoined"]:
        raise SystemExit("History import proof did not meet every gate")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("measurement", type=pathlib.Path)
    parser.add_argument("profile", type=pathlib.Path)
    args = parser.parse_args()
    summarize(args.measurement, args.profile)
