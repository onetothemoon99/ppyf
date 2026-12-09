"""Probe the OLD (locked) universe's data stores over Open Cloud (read-only).

Key: C:/Users/one/roblox_migrate_key.txt (never printed).
Usage:
  python tools/old_store_probe.py list <store> [limit]        -> first key names
  python tools/old_store_probe.py get <store> <key>           -> entry JSON (saved to migration_data/)
"""
import json, sys, os, urllib.request, urllib.parse, urllib.error

UNIVERSE = 10765716288
KEY_FILE = "C:/Users/one/roblox_migrate_key.txt"
BASE = f"https://apis.roblox.com/datastores/v1/universes/{UNIVERSE}/standard-datastores"
OUT = os.path.join(os.path.dirname(__file__), "..", "migration_data")


def api_key():
    with open(KEY_FILE, encoding="ascii") as f:
        return f.read().strip()


def call(path, params):
    url = BASE + path + "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"x-api-key": api_key()})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, r.read().decode("utf-8")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", "replace")


def main():
    cmd, store = sys.argv[1], sys.argv[2]
    if cmd == "list":
        limit = sys.argv[3] if len(sys.argv) > 3 else "5"
        st, body = call("/datastore/entries", {"datastoreName": store, "limit": limit})
        print(st)
        if st == 200:
            d = json.loads(body)
            print([k["key"] for k in d.get("keys", [])])
        else:
            print(body[:400])
    elif cmd == "get":
        key = sys.argv[3]
        st, body = call("/datastore/entries/entry", {"datastoreName": store, "entryKey": key})
        print(st)
        if st == 200:
            os.makedirs(OUT, exist_ok=True)
            path = os.path.join(OUT, f"{store}__{key}.json")
            with open(path, "w", encoding="utf-8") as f:
                f.write(body)
            print("saved", os.path.normpath(path), len(body), "bytes")
            print(body[:1500])
        else:
            print(body[:400])


if __name__ == "__main__":
    main()
