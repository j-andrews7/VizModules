"""python summarize.py   runs/ -> results/runs.csv (one row per run), and the table of means and ranges, printed and saved to results/summary.md."""
import csv, json, pathlib, re, statistics as st
B = pathlib.Path(__file__).resolve().parent; rows = []
for f in sorted((B / "runs").glob("*/result.json")):
    d = f.parent; r = json.loads(f.read_text(encoding="utf-8")); u = r["usage"]; task, arm, rep = d.name.split("_")
    lines = [json.loads(l) for l in (d / "transcript.jsonl").read_text(encoding="utf-8").splitlines() if l.startswith("{")]
    init = next(x for x in lines if x.get("subtype") == "init"); g = (d / "grade.txt").read_text(encoding="utf-8", errors="replace")
    code = [l for p in (d / "work").glob("*.R") for l in p.read_text(encoding="utf-8").splitlines() if l.strip() and not l.strip().startswith("#")]
    c = list(csv.DictReader(open(d / "controls.csv"))) if (d / "controls.csv").exists() else []
    c = [x for x in c if "null" not in x["id"]] # the null controls only measure the test
    rows.append(dict(task=task, arm=arm, rep=rep, model=init["model"], claude_code=init["claude_code_version"], cost_usd=round(r["total_cost_usd"], 4),
        tokens=sum(u[k] for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens")), output_tokens=u["output_tokens"],
        model_seconds=round(r["duration_api_ms"] / 1000, 1), wall_seconds=round(r["duration_ms"] / 1000), turns=r["num_turns"], lines_of_code=len(code),
        checks_passed=len(re.findall(r"\| PASS", g)), checks=len(re.findall(r"\| (?:PASS|FAIL)", g)), controls_working=sum(x["works"] == "TRUE" for x in c) if c else "", controls_tested=len(c) if c else ""))
(B / "results").mkdir(exist_ok=True)
with open(B / "results/runs.csv", "w", newline="") as f: w = csv.DictWriter(f, rows[0]); w.writeheader(); w.writerows(rows)
M = [("Cost (USD)", "cost_usd", 1, 2), ("Tokens (millions)", "tokens", 1e6, 2), ("Output tokens (thousands)", "output_tokens", 1e3, 1), ("Model time (s)", "model_seconds", 1, 0), ("Wall time (s)", "wall_seconds", 1, 0),
     ("Lines of code", "lines_of_code", 1, 0), ("Checks passed", "checks_passed", 1, 0), ("Controls working", "controls_working", 1, 0)]
out = ["| Task | Measure | Without VizModules | VizModules | VizModules and skills |", "|---|---|---|---|---|"]
for t in ("app", "wrapper"):
    for lab, k, div, dp in M:
        cells = []
        for a in ("scratch", "control", "skill"):
            v = [x[k] / div for x in rows if x["task"] == t and x["arm"] == a and x[k] != ""]
            cells.append(f"{st.mean(v):.{dp}f} ({min(v):.{dp}f}-{max(v):.{dp}f})" if v else "")
        if any(cells): out.append(f"| {t} | {lab} | " + " | ".join(cells) + " |")
(B / "results/summary.md").write_text("\n".join(out) + "\n"); print("\n".join(out))
