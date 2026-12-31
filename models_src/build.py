#!/usr/bin/env python3
"""Builds the game's models from their Sculta sources.
    python3 models_src/build.py plush_parts            -> game/models/parts/plush_parts.glb
    python3 models_src/build.py plush_parts out.png iso -> a picture as well
Each <name>.sculta file here is one .glb. Every part in it is joined from a list, so `x = [a, b]` is fine."""
import json, os, pathlib, re, subprocess, sys
root = pathlib.Path(__file__).resolve().parent.parent
name = sys.argv[1]
code = (root / "models_src" / (name + ".sculta")).read_text()
code = re.sub(r"^([a-z]\w*) = (\[.*\])$", r"\1 = union(\2)", code, flags=re.M)
bins = sorted(pathlib.Path.home().glob(".npm/_npx/*/node_modules/.bin/sculta-mcp"))
cmd = [str(bins[-1])] if bins else ["npx", "sculta-mcp"]
p = subprocess.Popen(cmd + ["--root", str(root)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
n = 0
def call(method, params):
    global n
    n += 1
    p.stdin.write(json.dumps({"jsonrpc": "2.0", "id": n, "method": method, "params": params}) + "\n"); p.stdin.flush()
    while True:
        line = p.stdout.readline()
        if not line: sys.exit("sculta stopped")
        m = json.loads(line)
        if m.get("id") == n: return m
call("initialize", {"protocolVersion": "2024-11-05", "capabilities": {}, "clientInfo": {"name": "build", "version": "1"}})
p.stdin.write(json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized"}) + "\n"); p.stdin.flush()
out = [os.environ.get("SCULTA_OUT", str(root / "game/models/parts" / (name + ".glb")))] + sys.argv[2:3]  # SCULTA_OUT: dragon_finish.py wants the raw parts somewhere of its own
args = {"code": code, "scene": True, "inline": False, "strict": "SCULTA_OUT" not in os.environ, "out": out, "size": 1000}
if len(sys.argv) > 3: args["view"] = sys.argv[3]
r = call("tools/call", {"name": "eval", "arguments": args})
for c in r.get("result", {}).get("content", [r]):
    print(c.get("text", c)[:2500] if isinstance(c.get("text", ""), str) else c)
p.terminate()
sys.exit(1 if r.get("result", {}).get("isError") else 0)
