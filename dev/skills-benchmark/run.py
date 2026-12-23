"""python run.py <concurrency> <task>:<arm>:<rep> ...   One headless Claude Code run per job; finished runs are skipped.
Arms: control (VizModules, no skills), skill (VizModules and its skills), scratch (no VizModules).
Needs lib_control/, lib_skill/ and lib_scratch/ (see README.md) beside this file, and Rscript on RBIN."""
import json, os, shutil, subprocess, sys, time, pathlib
from concurrent.futures import ThreadPoolExecutor
B = pathlib.Path(__file__).resolve().parent
RBIN = os.environ.get("RBIN", r"C:\Program Files\R\R-4.6.1\bin\x64")
MODEL = "claude-sonnet-5-6"
def run(task, arm, rep):
    d = B / "runs" / f"{task}_{arm}_{rep}"
    if (d / "result.json").exists(): return
    if d.exists(): shutil.rmtree(d)
    w = d / "work"; w.mkdir(parents=True); prompt = task
    env = {k: v for k, v in os.environ.items() if not k.startswith("CLAUDE")}
    env["PATH"] = RBIN + os.pathsep + env["PATH"]
    if arm == "skill": shutil.copytree(B / "lib_skill/VizModules/skills", w / ".claude/skills")
    if arm == "scratch":
        for f in ("controls.csv", "example_rnaseq.rds"): shutil.copy(B / f, w)
        env["R_LIBS_USER"] = str(B / "lib_scratch"); env.pop("R_LIBS", None); prompt = f"{task}_scratch"
    else: env["R_LIBS"] = str(B / f"lib_{arm}")
    cmd = ["claude", "-p", "--model", MODEL, "--output-format", "stream-json", "--verbose", "--setting-sources", "project",
           "--strict-mcp-config", "--no-session-persistence", "--max-budget-usd", "25" if arm == "scratch" else "6",
           "--allowedTools", "Read,Write,Edit,Glob,Grep,Bash,Skill", "--disallowedTools", "PowerShell,WebFetch,WebSearch,Agent"]
    t = time.time()
    p = subprocess.run(cmd, input=(B / f"prompts/{prompt}.txt").read_text(), cwd=w, env=env, capture_output=True, text=True, encoding="utf-8", timeout=10800)
    (d / "transcript.jsonl").write_text(p.stdout, encoding="utf-8"); (d / "stderr.txt").write_text(p.stderr, encoding="utf-8")
    r = [x for x in map(json.loads, (l for l in p.stdout.splitlines() if l.startswith("{"))) if x.get("type") == "result"]
    if r: r[-1]["wall_s"] = time.time() - t; (d / "result.json").write_text(json.dumps(r[-1], indent=1))
    print(task, arm, rep, "ok" if r else "NO RESULT " + p.stderr[-300:], round(time.time() - t), "s", flush=True)
jobs = [tuple(a.split(":")) for a in sys.argv[2:]]
with ThreadPoolExecutor(int(sys.argv[1])) as ex: list(ex.map(lambda j: run(*j), jobs))
