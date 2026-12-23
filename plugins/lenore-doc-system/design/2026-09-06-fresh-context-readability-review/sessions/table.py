#!/usr/bin/env python3
# usage: table.py traces/*.jsonl
# what it does: read-only per-session summary table (tool calls, distinct targets, words ingested, tokens, turns, cost, wall)
import json, sys, os

rows = []
for p in sys.argv[1:]:
    tag = os.path.basename(p).replace(".jsonl", "")
    calls, targets, words, first_file = 0, set(), 0, None
    res = None
    for l in open(p):
        if not l.strip():
            continue
        e = json.loads(l)
        if e.get("type") == "assistant":
            for b in e["message"].get("content", []):
                if b.get("type") == "tool_use":
                    calls += 1
                    inp = b.get("input", {})
                    t = inp.get("file_path") or inp.get("command") or inp.get("pattern") or "?"
                    targets.add(t)
                    if first_file is None and b["name"] == "Read":
                        first_file = os.path.relpath(inp.get("file_path", "?"), "/Users/shrek/work/cambrian/EVACLOUD-projects/research-grid-detection")
        elif e.get("type") == "user":
            for b in e["message"].get("content", []):
                if isinstance(b, dict) and b.get("type") == "tool_result":
                    c = b.get("content")
                    if isinstance(c, list):
                        c = " ".join(x.get("text", "") for x in c if isinstance(x, dict))
                    words += len((c or "").split())
        elif e.get("type") == "result":
            res = e
    u = (res or {}).get("usage", {})
    rows.append((tag, calls, len(targets), words, res.get("num_turns"), u.get("input_tokens"), u.get("output_tokens"),
                 u.get("cache_creation_input_tokens"), u.get("cache_read_input_tokens"), res.get("total_cost_usd"),
                 round(res.get("duration_ms", 0) / 1000), first_file))
print("| session | tool calls | distinct targets | words ingested | turns | in | out | cache_create | cache_read | cost $ | wall s | first Read |")
print("|---|---|---|---|---|---|---|---|---|---|---|---|")
for r in rows:
    print("| " + " | ".join(str(x) for x in r[:9]) + f" | {r[9]:.2f} | {r[10]} | {r[11]} |")
