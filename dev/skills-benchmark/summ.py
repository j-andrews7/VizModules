import json, pathlib, collections
B = pathlib.Path(__file__).parent
for f in sorted((B/"runs").glob("*/result.json")):
    r = json.loads(f.read_text()); u = r["usage"]
    tr = [json.loads(l) for l in (f.parent/"transcript.jsonl").read_text(encoding="utf-8").splitlines() if l.startswith("{")]
    tools = collections.Counter(); leak = 0; skills = []
    for m in tr:
        if m.get("type") == "assistant":
            for c in m["message"]["content"]:
                if c.get("type") == "tool_use":
                    tools[c["name"]] += 1; s = json.dumps(c["input"])
                    if c["name"] == "Skill": skills.append(c["input"].get("skill"))
                    if "GitHub" in s or ("win-library" in s and "VizModules" in s): leak += 1
    tot = u["input_tokens"] + u["cache_creation_input_tokens"] + u["cache_read_input_tokens"] + u["output_tokens"]
    print(f"{f.parent.name:20s} ${r['total_cost_usd']:.2f} api={r['duration_api_ms']/1000:.0f}s wall={r['wall_s']:.0f}s turns={r['num_turns']} tok={tot/1000:.0f}k new={(u['cache_creation_input_tokens']+u['input_tokens'])/1000:.0f}k out={u['output_tokens']/1000:.1f}k leak={leak} skills={skills} {dict(tools)}")
