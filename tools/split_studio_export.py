"""Split an execute_luau export (<<<FILE path bytes hash>>> ... <<<END>>>) into backups/*.lua.

Usage: python tools/split_studio_export.py <export.txt> <change-tag> <YYYYMMDD>
Checks byte length + the same polynomial hash the Luau side computed; refuses to write on mismatch.
"""
import os, re, sys

src, tag, day = sys.argv[1], sys.argv[2], sys.argv[3]
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
data = open(src, "rb").read()
pat = re.compile(rb"<<<FILE (\S+) (\d+) (\d+)>>>\n(.*?)\n<<<END>>>", re.S)


def h(b):
    x = 0
    for c in b:
        x = (x * 31 + c) % 2147483647
    return x


ok = bad = 0
for m in pat.finditer(data):
    path, n, hv, body = m.group(1).decode(), int(m.group(2)), int(m.group(3)), m.group(4)
    if len(body) != n or h(body) != hv:
        body2 = body.replace(b"\r\n", b"\n")
        if len(body2) == n and h(body2) == hv:
            body = body2
        else:
            print("MISMATCH", path, len(body), n)
            bad += 1
            continue
    name = path.split(".")[-1]
    out = os.path.join(root, "backups", f"{name}_before_{tag}_{day}.lua")
    header = (f"-- BACKUP {day}: game.{path} before '{tag}' (place 102328261836626 / universe 10781483581).\n"
              f"-- Restore: paste everything below the \"==== SOURCE ====\" line into that script's Source.\n"
              f"-- ==== SOURCE ====\n").encode()
    with open(out, "wb") as f:
        f.write(header + body)
    print("ok", path, n)
    ok += 1
print(f"written {ok}, mismatched {bad}")
