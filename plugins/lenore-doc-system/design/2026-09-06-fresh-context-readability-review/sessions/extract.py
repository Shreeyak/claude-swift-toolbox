#!/usr/bin/env python3
# usage: extract.py <trace.jsonl> [--full]
# what it does: read-only summary of a stream-json session trace: init/hook info, ordered tool calls,
#   thinking + text blocks per assistant turn, tool_result sizes, and final usage/cost.
import json, sys, re

path = sys.argv[1]
full = "--full" in sys.argv
events = [json.loads(l) for l in open(path) if l.strip()]

def short(s, n=400):
    s = s.replace("\n", " ⏎ ")
    return s if len(s) <= n else s[:n] + f"…[{len(s)} chars]"

files = []
turn = 0
first_usage = None
for ev in events:
    t = ev.get("type")
    if t == "system":
        sub = ev.get("subtype")
        if sub == "init":
            print(f"[init] model={ev.get('model')} tools={len(ev.get('tools',[]))} slash={len(ev.get('slash_commands',[]))} agents={len(ev.get('agents',[]))}")
        elif sub == "hook_response":
            o = ev.get("output") or ev.get("stdout") or ""
            if o and "docs:" in o[:10]:
                print(f"[lenore-hook] {short(o, 200)}")
        elif sub == "thinking_tokens":
            print(f"[think-tokens est={ev.get('estimated_tokens')}]")
        elif "hook" in str(sub):
            pass
        else:
            print(f"[system:{sub}] {short(json.dumps(ev), 300)}")
    elif t == "assistant":
        msg = ev["message"]
        u = msg.get("usage", {})
        if first_usage is None:
            first_usage = u
        turn += 1
        print(f"\n--- assistant turn {turn}  in={u.get('input_tokens')} cache_create={u.get('cache_creation_input_tokens')} cache_read={u.get('cache_read_input_tokens')} out={u.get('output_tokens')}")
        for b in msg.get("content", []):
            bt = b.get("type")
            if bt == "thinking":
                print(f"  [THINK] {b.get('thinking') if full else short(b.get('thinking',''), 1500)}")
            elif bt == "text":
                print(f"  [TEXT] {b.get('text') if full else short(b.get('text',''), 1500)}")
            elif bt == "tool_use":
                inp = b.get("input", {})
                name = b.get("name")
                arg = inp.get("file_path") or inp.get("command") or inp.get("pattern") or json.dumps(inp)
                extra = ""
                if name == "Read" and ("offset" in inp or "limit" in inp):
                    extra = f" offset={inp.get('offset')} limit={inp.get('limit')}"
                if name == "Grep":
                    extra = f" path={inp.get('path')} glob={inp.get('glob')}"
                print(f"  [TOOL] {name}: {arg}{extra}")
                files.append((name, arg))
    elif t == "user":
        for b in ev["message"].get("content", []):
            if isinstance(b, dict) and b.get("type") == "tool_result":
                c = b.get("content")
                if isinstance(c, list):
                    c = " ".join(x.get("text", "") for x in c if isinstance(x, dict))
                c = c or ""
                print(f"  [RESULT] {len(c)} chars, ~{len(c.split())} words, err={b.get('is_error', False)}: {short(c, 160)}")
    elif t == "result":
        u = ev.get("usage", {})
        print(f"\n=== RESULT turns={ev.get('num_turns')} dur={ev.get('duration_ms')}ms api={ev.get('duration_api_ms')}ms cost=${ev.get('total_cost_usd'):.4f} "
              f"in={u.get('input_tokens')} out={u.get('output_tokens')} cache_create={u.get('cache_creation_input_tokens')} cache_read={u.get('cache_read_input_tokens')}")
        print(f"first-turn context (cache_create+cache_read+in) = {(first_usage or {}).get('cache_creation_input_tokens',0)+(first_usage or {}).get('cache_read_input_tokens',0)+(first_usage or {}).get('input_tokens',0)}")
        print(f"tool calls: {len(files)}  distinct file/args: {len(set(a for _,a in files))}")
