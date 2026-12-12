import json
import pathlib
import statistics
import sys

root = pathlib.Path(sys.argv[1])


def runs(label):
    out = []
    for path in sorted((root / label).glob("run*/summary.json")):
        data = json.loads(path.read_text(encoding="utf-8-sig"))
        idle = data.get("Idle") or {}
        private = idle.get("PrivateBytes") or {}
        working = idle.get("WorkingSetBytes") or {}
        out.append(
            {
                "run": path.parent.name,
                "succeeded": data.get("Succeeded"),
                "failure": data.get("Failure"),
                "complete": data.get("CompleteSamples"),
                "incomplete": data.get("IncompleteSamples"),
                "process_max": (idle.get("ProcessCount") or {}).get("Max"),
                "private_median": private.get("Median"),
                "private_p95": private.get("P95"),
                "working_median": working.get("Median"),
                "working_p95": working.get("P95"),
                "startup_private_max": ((data.get("Startup") or {}).get("PrivateBytes") or {}).get("Max"),
                "startup_working_max": ((data.get("Startup") or {}).get("WorkingSetBytes") or {}).get("Max"),
            }
        )
    return out


result = {}
for label in ("before", "after"):
    rows = runs(label)
    result[label] = rows
    if rows:
        result[label + "_summary"] = {
            "runs": len(rows),
            "all_succeeded": all(r["succeeded"] for r in rows),
            "private_median_median": statistics.median(
                r["private_median"] for r in rows
            ),
            "working_median_median": statistics.median(
                r["working_median"] for r in rows
            ),
        }

if "before_summary" in result and "after_summary" in result:
    result["paired_delta"] = {
        "private_median_bytes": result["after_summary"]["private_median_median"]
        - result["before_summary"]["private_median_median"],
        "working_median_bytes": result["after_summary"]["working_median_median"]
        - result["before_summary"]["working_median_median"],
    }
    result["gate"] = {
        "private_median_limit_bytes": 93_007_872,
        "private_median_after_bytes": result["after_summary"]["private_median_median"],
        "private_under_limit": result["after_summary"]["private_median_median"]
        < 93_007_872,
    }

print(json.dumps(result, indent=2))
