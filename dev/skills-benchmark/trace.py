import json, sys, pathlib
f = pathlib.Path(__file__).parent/"runs"/sys.argv[1]/"transcript.jsonl"; n = int(sys.argv[2]) if len(sys.argv) > 2 else 230
ids = {}; k = 0
for l in f.read_text(encoding="utf-8").splitlines():
    if not l.startswith("{"): continue
    m = json.loads(l)
    if m.get("type") == "system" and m.get("subtype") == "init": print("skills:", len(m.get("skills", [])), m.get("skills"), "| mcp", m.get("mcp_servers"), "| plugins", m.get("plugins"))
    if m.get("type") not in ("assistant", "user"): continue
    c = m["message"]["content"]
    if isinstance(c, str): continue
    for x in c:
        if x["type"] == "text" and m["type"] == "assistant": print("   SAY", x["text"][:n].replace("\n", " "))
        if x["type"] == "tool_use": k += 1; print(k, x["name"], json.dumps(x["input"])[:n])
        if x["type"] == "tool_result":
            t = x["content"] if isinstance(x["content"], str) else "".join(y.get("text", "") for y in x["content"]); print("     ->", len(t), "ch", "ERR" if x.get("is_error") else "", t[:90].replace("\n", " | "))
