#!/Library/Frameworks/Python.framework/Versions/3.13/bin/python3
import sys, json, struct, subprocess
raw = sys.stdin.buffer.read(4)
if not raw: sys.exit(0)
msg = json.loads(sys.stdin.buffer.read(struct.unpack("@I", raw)[0]).decode())
try:
    r = subprocess.run(["/bin/bash", "/Users/k/.agents/skills/reel2llm/scripts/reel2llm.sh", msg.get("url","")], capture_output=True, text=True, check=True)
    subprocess.run(["pbcopy"], input=r.stdout, text=True, check=True)
    out = json.dumps({"ok": True, "markdown": r.stdout}).encode()
except Exception as e:
    out = json.dumps({"ok": False, "error": str(e)}).encode()
sys.stdout.buffer.write(struct.pack("@I", len(out)) + out)
sys.stdout.buffer.flush()
