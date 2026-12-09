"""One-time scan of the OLD game's PurchaseReceipts_v1 (read-only) -> per-player Robux receipt counts.

Every Robux receipt PurchaseRouter handled is stored as key <PurchaseId> = { p = productId, u = payerUserId, t }.
Used by old_items.py to count plant-plot quota bought with Robux exactly (the player's own
PlantBoostPurchases_v1 keeps only the last 50 receipts).

Usage:
  python -I tools/receipt_index.py            -> migration_data/receipt_index.json  { "<userId>": { "<productId>": count } }
  python -I tools/receipt_index.py --count    -> only count keys (no entry reads)
Resumable: keys already read are cached in migration_data/receipt_cache.json.
"""
import json, os, sys, time, urllib.request, urllib.parse, urllib.error

UNIVERSE = 10765716288
KEY_FILE = "C:/Users/one/roblox_migrate_key.txt"
BASE = f"https://apis.roblox.com/datastores/v1/universes/{UNIVERSE}/standard-datastores"
STORE = "PurchaseReceipts_v1"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "migration_data"))
CACHE = os.path.join(OUT, "receipt_cache.json")
INDEX = os.path.join(OUT, "receipt_index.json")


def api_key():
    with open(KEY_FILE, encoding="ascii") as f:
        return f.read().strip()


def call(path, params):
    url = BASE + path + "?" + urllib.parse.urlencode(params)
    for attempt in range(6):
        req = urllib.request.Request(url, headers={"x-api-key": api_key()})
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.status, r.read().decode("utf-8")
        except urllib.error.HTTPError as e:
            if e.code == 429 or e.code >= 500:
                time.sleep(2 ** attempt)
                continue
            return e.code, e.read().decode("utf-8", "replace")
        except urllib.error.URLError:
            time.sleep(2 ** attempt)
    return 0, "gave up"


def list_keys():
    keys, cursor = [], None
    while True:
        params = {"datastoreName": STORE, "limit": 100}
        if cursor:
            params["cursor"] = cursor
        st, body = call("/datastore/entries", params)
        if st != 200:
            sys.exit(f"list failed: HTTP {st} {body[:200]}")
        d = json.loads(body)
        keys += [k["key"] for k in d.get("keys", [])]
        cursor = d.get("nextPageCursor")
        print(f"\rlisted {len(keys)}", end="", flush=True)
        if not cursor:
            print()
            return keys


def main():
    os.makedirs(OUT, exist_ok=True)
    keys = list_keys()
    if "--count" in sys.argv:
        print(len(keys), "keys")
        return
    cache = json.load(open(CACHE, encoding="utf-8")) if os.path.exists(CACHE) else {}
    todo = [k for k in keys if k not in cache]
    print(f"{len(keys)} keys, {len(todo)} to read")
    for i, k in enumerate(todo, 1):
        st, body = call("/datastore/entries/entry", {"datastoreName": STORE, "entryKey": k})
        cache[k] = json.loads(body) if st == 200 else None
        if i % 100 == 0 or i == len(todo):
            with open(CACHE, "w", encoding="utf-8") as f:
                json.dump(cache, f)
            print(f"\rread {i}/{len(todo)}", end="", flush=True)
    print()
    index = {}
    for v in cache.values():
        if isinstance(v, dict) and v.get("u") and v.get("p"):
            u = index.setdefault(str(v["u"]), {})
            u[str(v["p"])] = u.get(str(v["p"]), 0) + 1
    with open(INDEX, "w", encoding="utf-8") as f:
        json.dump(index, f)
    print(f"index: {len(index)} players -> {INDEX}")


if __name__ == "__main__":
    main()
