"""One-time scan of the OLD game's promo-code claim stores (read-only) -> who got which rod / pet / mount from a code.

Each store key = promo code, value = { claimedBy = userId, claimedAt [, granted] } (SultanService.redeem*PromoCode).
Pet codes write granted = true only after the pet was really given, so pet claims without it are skipped.
Used by old_items.py (user 2026-12-08): pets and mounts from a code ARE restored; rods from a code are not.

Usage:
  python -I tools/promo_index.py   -> migration_data/promo_index.json  { "<userId>": { "<item>": [claimedAt, ...] } }
  item = rod id / pet id / mount id; "LittleWitch@max" = MMG code (Little Witch straight to max level)
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import receipt_index as ri  # same Open Cloud helpers (read-only key, retries)

# item -> (store, needs granted == true)
STORES = {
    "NightMoth": ("ButterflyRodPromoCodeClaims_v1", False),
    "SunBee": ("SunBeeRodPromoCodeClaims_v1", False),
    "Phoenix": ("PhoenixRodPromoCodeClaims_v1", False),
    "Froggy": ("FroggyRodPromoCodeClaims_v1", False),
    "SakuraJelly": ("SakuraJellyRodPromoCodeClaims_v1", False),
    "XmasTree": ("XmasTreeRodPromoCodeClaims_v1", False),
    "LittleWitch": ("WitchPromoCodeClaims_v1", True),
    "LittleWitch@max": ("WitchMaxPromoCodeClaims_v1", True),
    "NineTailFox": ("NineTailFoxPromoCodeClaims_v1", True),
    "ScarecrowGhost": ("ScarecrowGhostPromoCodeClaims_v1", True),
    "MagicLlama": ("LlamaMountPromoCodeClaims_v1", False),
}
OUT = os.path.join(ri.OUT, "promo_index.json")


def list_keys(store):
    keys, cursor = [], None
    while True:
        params = {"datastoreName": store, "limit": 100}
        if cursor:
            params["cursor"] = cursor
        st, body = ri.call("/datastore/entries", params)
        if st != 200:
            print(f"  {store}: list HTTP {st}")
            return keys
        d = json.loads(body)
        keys += [k["key"] for k in d.get("keys", [])]
        cursor = d.get("nextPageCursor")
        if not cursor:
            return keys


def main():
    index = {}
    for item, (store, need_granted) in STORES.items():
        keys = [k for k in list_keys(store) if not k.lower().startswith("studio")]
        n = 0
        for k in keys:
            st, body = ri.call("/datastore/entries/entry", {"datastoreName": store, "entryKey": k})
            if st != 200:
                continue
            v = json.loads(body)
            if not (isinstance(v, dict) and v.get("claimedBy")):
                continue
            if need_granted and v.get("granted") is not True:
                continue
            index.setdefault(str(v["claimedBy"]), {}).setdefault(item, []).append(v.get("claimedAt") or 0)
            n += 1
        print(f"{item}: {len(keys)} codes, {n} used")
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(index, f)
    print(f"index: {len(index)} players -> {OUT}")


if __name__ == "__main__":
    main()
