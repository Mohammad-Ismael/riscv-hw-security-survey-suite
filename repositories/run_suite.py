"""Run independent builds and separate reproducibility from strict test outcomes."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1] / "benchmarks_1to1"
# Schedule longer builds first when running in parallel.
DESIGNS = """jarvis cheri-crypt cellift cheshire rvdfi dasics hdfi caliptra
ftr_se opentitan spearv cheriot_ibex protego donky servas d_ri5cy raft""".split()
# Only classify known failures after the design checker confirms the fresh trace.
FAILURES = {
    "servas": "upstream 0/6, adjusted 6/6",
    "d_ri5cy": "15 denied writes reached target",
    "cellift": "10 imprecise masks",
    "spearv": "6 timeouts",
    "hdfi": "mismatches committed",
    "rvdfi": "2 invalidation mismatches",
}
ARCHIVE = {"cheriot_ibex", "donky", "servas", "protego", "d_ri5cy", "opentitan", "cellift"}

def run(name, logs):
    folder = ROOT / name
    path = logs / (name + ".log")
    rc = "-"
    run_dir = ""
    print("Starting", name, flush=True)
    try:
        with path.open("w") as f:
            rc = subprocess.call(["bash", "reproduce.sh", "all"], cwd=folder,
                                 stdout=f, stderr=subprocess.STDOUT)
        with path.open(errors="replace") as f:
            run_dir = next((line.partition(": ")[2].strip() for line in f
                            if line.startswith("Run directory: ")), "")
        if not run_dir or not Path(run_dir).is_dir():
            raise ValueError("No fresh run directory")
        if rc != (1 if name == "rvdfi" else 0):
            raise ValueError("Unexpected launcher status")
        # CHERIoT checks the live logs inside its launcher.
        checks = [] if name == "cheriot_ibex" else [("verify.py", run_dir)]
        if name in ARCHIVE:
            checks.append(("verify.py", "archive"))
        if name == "cheshire":
            checks.append(("check_widths.py", run_dir))
        with (logs / (name + ".check")).open("w") as f:
            for script, arg in checks:
                subprocess.run([sys.executable, script, arg], cwd=folder, check=True,
                               stdout=f, stderr=subprocess.STDOUT)
        verdict = "FAIL" if name in FAILURES else "PASS"
        return name, str(rc), "MATCH", verdict, FAILURES.get(name, "tested scope only"), run_dir
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        return name, str(rc), "ERROR", "UNVERIFIED", str(exc), run_dir

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jobs", type=int, default=1, help="parallel designs (default 1)")
    parser.add_argument("designs", nargs="*", help="folder names, default all 17")
    args = parser.parse_args()
    names = args.designs or DESIGNS
    if args.jobs < 1 or len(set(names)) != len(names) or set(names) - set(DESIGNS):
        parser.error("Use positive jobs and unique names from " + " ".join(DESIGNS))
    logs = Path(tempfile.mkdtemp(prefix="survey-", dir=str(Path.home())))
    print("Suite logs:", logs, flush=True)
    rows = []
    with (logs / "summary.tsv").open("w") as f, ThreadPoolExecutor(args.jobs) as pool:
        def record(row):
            print(*row, sep="\t", file=f, flush=True)
            print(*row[:5], sep="\t", flush=True)
        record(("Design","Exit","Evidence","Test","Details","Directory"))
        for row in pool.map(lambda name: run(name, logs), names):
            record(row)
            rows.append(row)
    errors = sum(r[2] == "ERROR" for r in rows)
    failures = sum(r[3] == "FAIL" for r in rows)
    print(f"{len(rows)-errors}/{len(rows)} evidence matches, "
          f"{len(rows)-errors-failures} passed, {failures} strict failures, {errors} errors")
    return 2 if errors else int(bool(failures))

if __name__ == "__main__":
    sys.exit(main())
