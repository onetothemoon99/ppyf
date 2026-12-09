"""List what one player owned in the OLD (locked) game, for per-player restore v2.

Read-only. Reads universe 10765716288 over Open Cloud with the key in
C:/Users/one/roblox_migrate_key.txt (never printed).

Usage:
  python -I tools/old_items.py <username or userId>

Output:
  - Thai summary on screen (rods, pets + levels, mounts, mount accessories,
    decor/seats, back items, gifts still waiting in an inbox)
  - migration_data/restore_<userId>.json  (the list RestoreItemsService will use)
  - migration_data/raw_<userId>/*.json     (the raw entries, for checking)

Categories (decided 2026-12-06): everything owned, any source, with pet levels.
Changed 2026-12-08 (user): pets, plant plots, mount accessories and decor/seats = Robux-paid only;
back items not restored; Sultan pack (old pass or gift) only through this restore, not automatic.
"""
import json, os, sys, time, urllib.request, urllib.parse, urllib.error

UNIVERSE = 10765716288
KEY_FILE = "C:/Users/one/roblox_migrate_key.txt"
BASE = f"https://apis.roblox.com/datastores/v1/universes/{UNIVERSE}/standard-datastores"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "migration_data"))
NAMES = json.load(open(os.path.join(HERE, "item_names.json"), encoding="utf-8"))
GIFT_STORES = ["FishingRodGift_v1", "MountGift_v1", "MountBundleGift_v1", "PremiumPetGift_v1", "NineTailFoxGift_v1", "ScarecrowGhostGift_v1"]


def api_key():
    with open(KEY_FILE, encoding="ascii") as f:
        return f.read().strip()


def http(url, data=None, headers=None):
    req = urllib.request.Request(url, data=data, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, r.read().decode("utf-8")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", "replace")


def get_entry(store, key):
    """Returns parsed value, None if the key/store doesn't exist. Raises on other errors."""
    url = BASE + "/datastore/entries/entry?" + urllib.parse.urlencode({"datastoreName": store, "entryKey": key})
    st, body = http(url, headers={"x-api-key": api_key()})
    if st == 200:
        return json.loads(body)
    if st == 404:
        return None
    raise RuntimeError(f"{store}/{key}: HTTP {st} {body[:200]}")


def resolve_user(arg):
    """Username or userId -> (userId, username). Uses Roblox's public users API."""
    if arg.isdigit():
        st, body = http(f"https://users.roblox.com/v1/users/{arg}")
        name = json.loads(body).get("name", "?") if st == 200 else "?"
        return int(arg), name
    data = json.dumps({"usernames": [arg], "excludeBannedUsers": False}).encode()
    st, body = http("https://users.roblox.com/v1/usernames/users", data, {"Content-Type": "application/json"})
    rows = json.loads(body).get("data", []) if st == 200 else []
    if not rows:
        sys.exit(f"ไม่พบผู้ใช้ชื่อ {arg}")
    return int(rows[0]["id"]), rows[0]["name"]


PLOT_PRODUCT_OLD = "3712426475"  # old "เพิ่มโควต้าปลูก +5" (self buy); gift product receipts are stored as gift_<id> on the receiver
INDEX_FILE = os.path.join(OUT, "receipt_index.json")  # from tools/receipt_index.py


def plot_counts(uid, rec):
    """Split PlantBoostPurchases_v1 {count, coinCount, receipts} by source. Units = buys (+5 each)."""
    if isinstance(rec, (int, float)):
        rec = {"count": int(rec), "coinCount": 0, "receipts": []}
    rec = rec if isinstance(rec, dict) else {}
    count = int(rec.get("count") or 0)
    coin = int(rec.get("coinCount") or 0)
    receipts = [r for r in (rec.get("receipts") or []) if isinstance(r, str)]
    hexes = sum(1 for r in receipts if len(r) == 32 and all(c in "0123456789abcdef" for c in r))
    gift = sum(1 for r in receipts if r.startswith("gift_"))
    other = 0
    for r in receipts:
        if r.startswith("promo_"):
            other += 12  # SultanService PLANT_QUOTA_PROMO_TIMES
        elif not r.startswith("gift_") and not (len(r) == 32 and all(c in "0123456789abcdef" for c in r)):
            other += 1   # bday_ / helpshop_ / studio_ ...
    self_buy, source = hexes, "ใบเสร็จในข้อมูลผู้เล่น"
    if os.path.exists(INDEX_FILE):
        idx = json.load(open(INDEX_FILE, encoding="utf-8")).get(str(uid), {})
        if idx.get(PLOT_PRODUCT_OLD, 0) > self_buy:
            self_buy, source = idx[PLOT_PRODUCT_OLD], "ดัชนีใบเสร็จทั้งเกม"
        elif idx.get(PLOT_PRODUCT_OLD, 0) == self_buy:
            source = "ตรงกับดัชนีใบเสร็จ"
    robux = max(0, min(self_buy + gift, count - coin))
    unknown = max(0, count - coin - robux - other)
    return {"count": count, "coin": coin, "robuxSelf": self_buy, "robuxGift": gift, "robux": robux,
            "other": other, "unknown": unknown, "selfSource": source, "receiptsCapped": len(receipts) >= 50}


# Pets sold only for Robux in the old game: pet -> (own-buy product, gift inbox store). +1 level per payment.
ROBUX_PETS = {
    "LittleWitch": ("3718537123", "PremiumPetGift_v1"),
    "NineTailFox": ("3728205309", "NineTailFoxGift_v1"),
    "ScarecrowGhost": ("3728208330", "ScarecrowGhostGift_v1"),
}
PREMIUM_MAX_LEVEL = 15
SULTAN_PASS_OLD = 2002700579

# Mount accessories / decor sold for Robux in the old game (MountConfig.Bundles). Furniture: none sold for Robux.
# Rods sold for Robux in the old game (FishingConfig.Rods[].ProductId / GiftProductId). user 2026-12-08: rods Robux-paid only.
# Own buys are in the receipt index. A rod GIFT is paid by the sender and written straight into the receiver's
# FishingShop_v1.rods, so the receiver's side has no receipt: such rods show as "check by hand" and are not restored.
ROBUX_RODS = {
    "NightMoth": "3716702721", "SunBee": "3717142136", "Phoenix": "3733495263",
    "SakuraJelly": "3736225114", "XmasTree": "3737020432", "Froggy": "3733532606",
}


ROD_GIFT_PRODUCTS = {
    "NightMoth": "3717189301", "SunBee": "3717189349", "Phoenix": "3733495613",
    "SakuraJelly": "3736225306", "XmasTree": "3737020619", "Froggy": "3733532792",
}
CACHE_FILE = os.path.join(OUT, "receipt_cache.json")        # from tools/receipt_index.py
PROMO_FILE = os.path.join(OUT, "promo_index.json")          # from tools/promo_index.py


def promo_for(uid):
    """{item: [claimedAt, ...]} codes this player used in the old game (rods, pets, llama)."""
    return json.load(open(PROMO_FILE, encoding="utf-8")).get(str(uid), {}) if os.path.exists(PROMO_FILE) else {}
_gift_receipts = None


def rod_gift_receipts():
    """{rodId: [(time, payerUserId), ...]} for every rod GIFT bought in the old game (whole game)."""
    global _gift_receipts
    if _gift_receipts is None:
        _gift_receipts = {}
        by_product = {v: k for k, v in ROD_GIFT_PRODUCTS.items()}
        cache = json.load(open(CACHE_FILE, encoding="utf-8")) if os.path.exists(CACHE_FILE) else {}
        for v in cache.values():
            if isinstance(v, dict) and str(v.get("p")) in by_product and v.get("u"):
                _gift_receipts.setdefault(by_product[str(v["p"])], []).append((v.get("t") or 0, int(v["u"])))
        for xs in _gift_receipts.values():
            xs.sort()
    return _gift_receipts


def user_names(ids):
    ids = sorted(set(ids))
    if not ids:
        return {}
    st, body = http("https://users.roblox.com/v1/users", json.dumps({"userIds": ids}).encode(), {"Content-Type": "application/json"})
    rows = json.loads(body).get("data", []) if st == 200 else []
    return {int(r["id"]): r["name"] for r in rows}


def day(t):
    return time.strftime("%Y-%m-%d", time.gmtime(t)) if t else "?"


def robux_rods(uid, owned):
    """paid = own receipt (restore) · unsure = someone in the game bought this rod as a gift and it did not
    come from a code (owner asks the player who sent it) · not_paid = from a code or no gift ever bought.
    Returns paid, why{rod: text}, unsure, not_paid."""
    idx = json.load(open(INDEX_FILE, encoding="utf-8")).get(str(uid), {}) if os.path.exists(INDEX_FILE) else {}
    promo = promo_for(uid)
    gifts = rod_gift_receipts()
    paid, why, unsure, not_paid = [], {}, [], []
    for rod in sorted(owned):
        product = ROBUX_RODS.get(rod)
        if not product:
            continue
        n = int(idx.get(product, 0))
        if n > 0:
            paid.append(rod)
            why[rod] = f"ซื้อ {n}"
        elif rod in promo:  # user 2026-12-08: rods from codes are restored too
            paid.append(rod)
            why[rod] = f"โค้ด {day(promo[rod][0])}"
        elif gifts.get(rod):
            unsure.append(rod)
        else:
            not_paid.append(rod)
            why[rod] = "ไม่มีใบเสร็จ ไม่ใช่โค้ด และทั้งเกมไม่มีใครซื้อเบ็ดนี้เป็นของขวัญ"
    if unsure:
        names = user_names(u for r in unsure for _, u in gifts[r])
        for rod in unsure:
            why[rod] = "อาจเป็นของขวัญ ทั้งเกมมีคนซื้อเบ็ดนี้ให้เพื่อน: " + ", ".join(
                f"{names.get(u, u)} ({u}) {day(t)}" for t, u in gifts[rod])
    return paid, why, unsure, not_paid


# Mounts / mount accessories / decor sold for Robux in the old game (MountConfig.Mounts[].Shop + MountConfig.Bundles).
# product = Developer Product (receipt index), pass = old Game Pass (public inventory API), gift_store = gift inbox.
# Furniture: none sold for Robux. Mounts: only these two (user 2026-12-08: mounts Robux-paid only).
ROBUX_BUNDLES = {
    "MagicLlama": {"pass": 2039540565, "gift_store": "MountGift_v1", "promo": "MagicLlama", "mounts": ["MagicLlama"], "accessories": [], "furniture": []},
    "WitchBroomBundle": {"product": "3728218685", "gift_store": "MountBundleGift_v1", "mounts": ["WitchCatBroom"], "accessories": ["PumpkinWitchHat"], "furniture": []},
}


def robux_decor(uid, raw):
    """Mounts/accessories/furniture sold for Robux that the player got: own buy, old pass, friend gift, or code.
    Returns (mounts, accs, furn, why{mountId: reason})."""
    idx = json.load(open(INDEX_FILE, encoding="utf-8")).get(str(uid), {}) if os.path.exists(INDEX_FILE) else {}
    promo = promo_for(uid)  # user 2026-12-08: mounts from codes and from friends are restored too
    mounts, accs, furn, why = set(), set(), set(), {}
    for b in ROBUX_BUNDLES.values():
        box = raw.get(b["gift_store"] + ":inbox")
        gifted = int(box.get("count", 0)) if isinstance(box, dict) else 0
        bought = int(idx.get(b["product"], 0)) if b.get("product") else 0
        has_pass = owns_old_pass(uid, b["pass"]) if b.get("pass") else False
        codes = len(promo.get(b["promo"], [])) if b.get("promo") else 0
        if bought + gifted + codes > 0 or has_pass is True:
            mounts.update(b["mounts"]); accs.update(b["accessories"]); furn.update(b["furniture"])
            reason = ", ".join(r for r, hit in [("พาสเก่า", has_pass is True), (f"ซื้อ {bought}", bought > 0),
                                               (f"เพื่อนส่งให้ {gifted}", gifted > 0),
                                               (f"โค้ด {codes}", codes > 0)] if hit)
            for m in b["mounts"]:
                why[m] = reason
        elif has_pass is None:
            for m in b["mounts"]:
                why[m] = "⚠️ เช็กพาสเก่าไม่ได้ (คลังส่วนตัว?)"
    return mounts, accs, furn, why


def robux_pets(uid, raw):
    idx = json.load(open(INDEX_FILE, encoding="utf-8")).get(str(uid), {}) if os.path.exists(INDEX_FILE) else {}
    promo = promo_for(uid)  # user 2026-12-08: pets from codes and from friends are restored too
    pets, why = {}, {}
    for pet, (product, gift_store) in ROBUX_PETS.items():
        bought = int(idx.get(product, 0))
        box = raw.get(f"{gift_store}:inbox") if gift_store else None
        gifted = int(box.get("count", 0)) if isinstance(box, dict) else 0
        codes = len(promo.get(pet, []))          # 1 code = +1 level (same as one buy)
        max_code = len(promo.get(pet + "@max", []))  # MMG code = max level at once
        total = bought + gifted + codes
        if total > 0 or max_code:
            pets[pet] = PREMIUM_MAX_LEVEL if max_code else min(total, PREMIUM_MAX_LEVEL)
            why[pet] = ", ".join(t for t, n in [(f"ซื้อ {bought}", bought), (f"เพื่อนส่งให้ {gifted}", gifted),
                                                (f"โค้ด {codes}", codes), (f"โค้ดเลเวลเต็ม {max_code}", max_code)] if n)
    return pets, why


def owns_old_pass(uid, pass_id):
    """True/False from the public inventory API, None if it can't tell (private inventory / error)."""
    st, body = http(f"https://inventory.roblox.com/v1/users/{uid}/items/GamePass/{pass_id}")
    if st != 200:
        return None
    try:
        return len(json.loads(body).get("data", [])) > 0
    except ValueError:
        return None


def th(cat, id_):
    return NAMES.get(cat, {}).get(id_, id_)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    uid, uname = resolve_user(sys.argv[1])
    key = str(uid)
    raw_dir = os.path.join(OUT, f"raw_{uid}")
    os.makedirs(raw_dir, exist_ok=True)

    raw = {}
    for store in ["FishingShop_v1", "CraftBench_v1", "PlayerInventory_v1", "PetOwnership_v1", "MountOwnership_v1", "Orchard_v1", "PlantBoostPurchases_v1", "Sultan_v1"]:
        raw[store] = get_entry(store, key)
    for store in GIFT_STORES:
        raw[store + ":inbox"] = get_entry(store, "inbox_" + key)
    raw["SultanGift_v1:to"] = get_entry("SultanGift_v1", "to_" + key)  # Sultan pack received as a Robux gift
    for name, val in raw.items():
        if val is not None:
            with open(os.path.join(raw_dir, name.replace(":", "_") + ".json"), "w", encoding="utf-8") as f:
                json.dump(val, f, ensure_ascii=False, indent=1)

    # ---- rods: special rods (FishingShop) + coin rods held in the bag + craft pet rods
    rods = set()
    fs = raw["FishingShop_v1"] or {}
    rods.update(k for k, v in (fs.get("rods") or {}).items() if v)
    inv = raw["PlayerInventory_v1"] or []
    if isinstance(inv, list):
        rods.update(i.get("rodId") for i in inv if isinstance(i, dict) and i.get("kind") == "Rod" and i.get("rodId"))
    cb = raw["CraftBench_v1"] or {}
    pet_rods = sorted(k for k, v in (cb.get("petRods") or {}).items() if v)  # crafted = not restored (info only)
    rods_paid, rod_why, rods_unsure, rods_not_paid = robux_rods(uid, rods)

    # ---- pets: restore ONLY pets paid with Robux (user 2026-12-08: everyone starts over)
    po = raw["PetOwnership_v1"] or {}
    levels = po.get("levels") or {}
    pets_all = {k: int(levels.get(k, 1)) for k, v in (po.get("owned") or {}).items() if v}  # info only
    pets, pet_why = robux_pets(uid, raw)

    # ---- Sultan pack: old pass holders get it automatically in the new game (LegacyPasses);
    #      a pack received as a gift (Developer Product) is restored via Sultan_v1.promoSultan
    sultan_gift = isinstance(raw["SultanGift_v1:to"], dict)
    sultan_pass = owns_old_pass(uid, SULTAN_PASS_OLD)
    # ---- anyone who WAS Sultan in the old game (user 2026-12-08): Sultan_v1 bundleGiven (pack given once, any source)
    #      or promoSultan (promo code), or owns the Sultan dragon pet (only came with the pack)
    sv = raw["Sultan_v1"] if isinstance(raw["Sultan_v1"], dict) else {}
    sultan_why = [w for w, hit in [("เคยได้ของแพ็ก (bundleGiven)", sv.get("bundleGiven") is True),
                                    ("โค้ดสุลต่าน (promoSultan)", sv.get("promoSultan") is True),
                                    ("มีมังกรแดงสุลต่าน", "SultanDragon" in pets_all)] if hit]
    sultan_had = bool(sultan_why)

    # ---- mounts, accessories, decor/seats
    mo = raw["MountOwnership_v1"] or {}
    mounts_all = sorted(k for k, v in (mo.get("owned") or {}).items() if v)  # info only
    accs_all = sorted(k for k, v in (mo.get("accessories") or {}).items() if v)  # info only
    furn_all = sorted(k for k, v in (mo.get("furniture") or {}).items() if v)    # info only
    paid_mounts, paid_acc, paid_furn, mount_why = robux_decor(uid, raw)
    mounts = [m for m in mounts_all if m in paid_mounts]  # restore ONLY Robux-paid (user 2026-12-08)
    accs = [a for a in accs_all if a in paid_acc]   # restore ONLY Robux-paid (user 2026-12-08)
    furn = [f for f in furn_all if f in paid_furn]

    # ---- back items (Kindness Shop)
    orc = raw["Orchard_v1"] or {}
    backs_raw = (orc.get("shop") or {}).get("backs") or {}
    backs_all = sorted(backs_raw) if isinstance(backs_raw, list) else sorted(k for k, v in backs_raw.items() if v)  # info only
    backs = []  # not restored (user 2026-12-08)

    # ---- plant-plot quota (+5 per buy): restore ONLY the Robux part (decided 2026-12-08)
    plot = plot_counts(uid, raw["PlantBoostPurchases_v1"])

    # ---- gifts bought for this player but not yet opened
    gifts = {}
    for store in GIFT_STORES:
        box = raw[store + ":inbox"]
        if isinstance(box, dict):
            waiting = int(box.get("count", 0)) - int(box.get("delivered", 0))
            if waiting > 0:
                gifts[store] = {"waiting": waiting, "from": box.get("fromName"), "raw": box}

    restore = {
        "userId": uid, "name": uname, "source": f"universe {UNIVERSE}",
        "rods": rods_paid, "petRods": [], "rodsAll": sorted(rods), "petRodsAll": pet_rods, "rodsUnsure": {r: rod_why[r] for r in rods_unsure}, "rodsNotPaid": {r: rod_why[r] for r in rods_not_paid}, "pets": pets, "petsAll": pets_all,
        "sultan": sultan_gift or sultan_pass is True or sultan_had,
        "sultanGift": sultan_gift, "sultanPassOld": sultan_pass, "sultanHad": sultan_why,
        "mounts": mounts, "mountAccessories": accs, "furniture": furn, "backs": backs,
        "mountsAll": mounts_all, "mountAccessoriesAll": accs_all, "furnitureAll": furn_all, "backsAll": backs_all,
        "giftsWaiting": gifts,
        "plots": plot["robux"],            # times of +5 to give back (owner may edit before restore_push)
        "plotUnknown": plot["unknown"],    # not given unless the owner adds it to "plots" by hand
        "plotDetail": plot,
    }
    path = os.path.join(OUT, f"restore_{uid}.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(restore, f, ensure_ascii=False, indent=1)

    def line(title, items):
        print(f"\n{title} ({len(items)})")
        for s in items:
            print("  -", s)

    print(f"== {uname} (UserId {uid}) ของในเกมเก่า ==")
    line("🎣 เบ็ด คืน (Robux / โค้ด)", [f"{th('rod', r)}  ({rod_why[r]})" for r in rods_paid])
    for r in rods_unsure:
        print(f"  ⚠️ {th('rod', r)}: {rod_why[r]}")
    if rods_unsure:
        print("     ไม่ใส่ในรายการคืน · ถามผู้เล่นว่าใครส่งให้ ถ้าตรงกับคนในรายชื่อ เพิ่มใน \"rods\" ในไฟล์เอง")
    for r in rods_not_paid:
        print(f"  ❌ {th('rod', r)}: {rod_why[r]} → ไม่คืน")
    rest_rods = [th("rod", r) for r in sorted(rods) if r not in rods_paid and r not in rods_unsure and r not in rods_not_paid] + \
        [th("petRod", r) + " (เบ็ดนาก)" for r in pet_rods]
    print(f"  ไม่คืน (ไม่ได้จ่าย Robux) {len(rest_rods)}: " + (", ".join(rest_rods) or "-"))
    line("🐾 สัตว์เลี้ยง คืน (Robux / เพื่อนส่งให้ / โค้ด)", [f"{th('pet', p)}  Lv.{lv}  ({pet_why[p]})" for p, lv in sorted(pets.items(), key=lambda x: -x[1])])
    rest = [f"{th('pet', p)} Lv.{lv}" for p, lv in sorted(pets_all.items(), key=lambda x: -x[1]) if p not in pets]
    print(f"  ไม่คืน (เริ่มใหม่) {len(rest)} ตัว: " + (", ".join(rest) if rest else "-"))
    print("\n👑 แพ็กสุลต่าน: " + ("พาสเก่า ✅" if sultan_pass is True else
          "เช็กพาสเก่าไม่ได้ (คลังส่วนตัว?)" if sultan_pass is None else "ไม่มีพาสเก่า") +
          (" · ได้เป็นของขวัญ 🎁" if sultan_gift else "") +
          ("".join(" · " + w for w in sultan_why)) +
          (" → คืน (promoSultan เข้าเกมครั้งถัดไป)" if restore["sultan"] else " → ไม่คืน"))
    line("🐴 สัตว์ขี่ คืน (Robux / เพื่อนส่งให้ / โค้ด)", [f"{th('mount', m)}  ({mount_why.get(m, '')})" for m in mounts])
    print(f"  ไม่คืน (ตู้สุ่ม/เหรียญ/ร้านแลกน้ำใจ) {len([m for m in mounts_all if m not in mounts])}: " +
          (", ".join(th("mount", m) + (f" {mount_why[m]}" if m in mount_why else "") for m in mounts_all if m not in mounts) or "-"))
    def not_back(items, cat):
        print(f"  ไม่คืน (ไม่ได้จ่าย Robux) {len(items)}: " + (", ".join(th(cat, x) for x in items) if items else "-"))
    line("🎀 ของแต่งสัตว์ขี่ คืน (จ่าย Robux)", [th("acc", a) for a in accs])
    not_back([a for a in accs_all if a not in accs], "acc")
    line("🪑 ของตกแต่ง / ที่นั่ง คืน (จ่าย Robux)", [th("furn", x) for x in furn])
    not_back([x for x in furn_all if x not in furn], "furn")
    print(f"\n🎒 ประดับหลัง: ไม่คืน {len(backs_all)}: " + (", ".join(th("back", b) for b in backs_all) if backs_all else "-"))
    p = plot
    print(f"\n🌱 แปลงปลูก (ครั้งละ +5 ต้น) รวม {p['count']} ครั้ง")
    print(f"  - Robux ซื้อเอง {p['robuxSelf']} ({p['selfSource']}) + เพื่อนซื้อให้ {p['robuxGift']} = คืน {p['robux']} ครั้ง (+{p['robux'] * 5} ต้น)")
    print(f"  - ไม่คืน: เหรียญ {p['coin']} · อื่นๆ {p['other']}")
    if p["unknown"]:
        print(f"  - ⚠️ ไม่รู้ที่มา {p['unknown']} ครั้ง (ไม่ได้ใส่ในรายการคืน แก้ \"plots\" ในไฟล์เองถ้าจะให้)")
    if gifts:
        line("🎁 ของขวัญที่ยังไม่ได้เปิด", [f"{s}: {g['waiting']} ชิ้น จาก {g['from']}" for s, g in gifts.items()])
    unknown = [x for x in rods if x not in NAMES["rod"]] + [x for x in pets_all if x not in NAMES["pet"]] + \
        [x for x in mounts_all if x not in NAMES["mount"]] + [x for x in accs_all if x not in NAMES["acc"]] + \
        [x for x in furn_all if x not in NAMES["furn"]] + [x for x in backs_all if x not in NAMES["back"]]
    if unknown:
        print("\n⚠️ ไม่รู้จักชื่อ (อาจเป็นของที่ถูกลบจากเกม):", ", ".join(unknown))

    # ---- what the player WILL get in the new game (= what restore_push.py writes; unknown IDs are skipped in game)
    ok = lambda cat, xs: [x for x in xs if x in NAMES.get(cat, {})]
    give_rods, give_prods = ok("rod", rods_paid), []
    give_pets = {k: v for k, v in pets.items() if k in NAMES.get("pet", {})}
    give_mounts, give_accs, give_furn = ok("mount", mounts), ok("acc", accs), ok("furn", furn)
    rows = []
    if give_rods:
        rows.append(f"🎣 เบ็ด {len(give_rods)} คัน: " + ", ".join(th("rod", r) for r in give_rods))
    if give_prods:
        rows.append(f"🦦 เบ็ดนาก {len(give_prods)} คัน: " + ", ".join(th("petRod", r) for r in give_prods) + " (เข้ากระเป๋าตอนเข้าเกมครั้งถัดไป)")
    if give_pets:
        rows.append("🐾 สัตว์เลี้ยง: " + ", ".join(f"{th('pet', k)} Lv.{v}" for k, v in sorted(give_pets.items())))
    if give_mounts:
        rows.append(f"🐴 สัตว์ขี่ {len(give_mounts)} ตัว: " + ", ".join(th("mount", m) for m in give_mounts))
    if give_accs:
        rows.append(f"🎀 ของแต่งสัตว์ขี่ {len(give_accs)}: " + ", ".join(th("acc", a) for a in give_accs))
    if give_furn:
        rows.append(f"🪑 ของตกแต่ง/ที่นั่ง {len(give_furn)}: " + ", ".join(th("furn", x) for x in give_furn))
    if restore["plots"]:
        rows.append(f"🌱 โควต้าปลูก +5 × {restore['plots']} ครั้ง (+{restore['plots'] * 5} ต้น)")
    if restore["sultan"]:
        rows.append("👑 แพ็กสุลต่าน (ได้ตอนเข้าเกมครั้งถัดไป)")
    total = len(give_rods) + len(give_prods) + len(give_pets) + len(give_mounts) + len(give_accs) + len(give_furn)
    print("\n" + "=" * 50)
    print(f"✅ {uname} จะได้ในเกมใหม่ (หลังรัน restore_push.py แล้วเข้าเกม)")
    print("=" * 50)
    for r in rows:
        print("  " + r)
    if not rows:
        print("  (ไม่มีของที่จะคืน)")
    print(f"  รวม {total} ชิ้น" + (f" + โควต้าปลูก {restore['plots']} ครั้ง" if restore["plots"] else "") +
          (" + แพ็กสุลต่าน" if restore["sultan"] else ""))
    print("  ❌ ไม่คืน: สัตว์เลี้ยง/สัตว์ขี่ที่ได้จากตู้สุ่ม, เบ็ดเหรียญ/เบ็ดนาก/ของแต่ง/ของตกแต่งที่ไม่ได้จ่าย Robux, ประดับหลัง, ตั๋วพรีเมียม, ของขวัญที่ยังไม่เปิด")
    print(f"\nบันทึกรายการคืนที่ {path}")


if __name__ == "__main__":
    main()
