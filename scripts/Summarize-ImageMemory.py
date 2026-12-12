import json
import pathlib
import statistics
import sys

root = pathlib.Path(sys.argv[1])
runs = json.loads((root / "runs.json").read_text(encoding="utf-8"))
limit = 93_007_872


def grouped(candidate, scenario):
    rows = [
        run
        for run in runs
        if run["Candidate"] == candidate and run["Scenario"] == scenario
    ]
    return {
        "runs": len(rows),
        "all_succeeded": all(run["Succeeded"] for run in rows),
        "complete": [run["CompleteSamples"] for run in rows],
        "incomplete": [run["IncompleteSamples"] for run in rows],
        "process_max": max(run["ProcessMax"] for run in rows),
        "private_median_median": statistics.median(
            run["PrivateMedian"] for run in rows
        ),
        "working_median_median": statistics.median(
            run["WorkingMedian"] for run in rows
        ),
        "private_p95_max": max(run["PrivateP95"] for run in rows),
        "working_p95_max": max(run["WorkingP95"] for run in rows),
    }


result = {"limit_bytes": limit, "scenarios": {}}
for scenario in ("empty", "seven-chats"):
    baseline = grouped("font-fallback", scenario)
    candidate = grouped("image-inline", scenario)
    result["scenarios"][scenario] = {
        "baseline_font_fallback": baseline,
        "candidate_image_inline": candidate,
        "paired_delta": {
            "private_median_bytes": candidate["private_median_median"]
            - baseline["private_median_median"],
            "working_median_bytes": candidate["working_median_median"]
            - baseline["working_median_median"],
        },
        "gate": {
            "private_median_limit_bytes": limit,
            "private_median_candidate_bytes": candidate["private_median_median"],
            "private_under_limit": candidate["private_median_median"] < limit,
        },
    }
result["all_candidate_under_limit"] = all(
    entry["gate"]["private_under_limit"] for entry in result["scenarios"].values()
)
print(json.dumps(result, indent=2))
