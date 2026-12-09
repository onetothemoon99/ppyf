"""Turn migration_data/restore_<userId>.json into a Luau snippet that writes the
player's restore list into DataStore "RestoreItems_v1" (key "u<userId>") of the NEW game.

Run the snippet with Studio MCP execute_luau on the SERVER during Play (Edit mode gets
"502 Access forbidden" from DataStores in this place, tested 2026-12-08).
RestoreItemsService (ServerScriptService) gives the items the next time the player joins.

Usage:
  python -I tools/restore_push.py <userId> [--key u123]   -> prints Luau, saves migration_data/push_<userId>.lua

Keeps "done"/"doneAt" already in the store (a re-push never re-opens a finished restore;
delete doneAt by hand if you really want to give everything again).
Owner reviews the list (old_items.py output) before pushing. Only players who asked.
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "migration_data"))
FIELDS_LIST = ["rods", "petRods", "mounts", "mountAccessories", "furniture", "backs"]


def lua_str(s):
    return json.dumps(str(s), ensure_ascii=False)  # JSON string escaping is valid Luau


def lua_list(xs):
    return "{" + ", ".join(lua_str(x) for x in xs) + "}"


def main():
    args = sys.argv[1:]
    if not args or not args[0].isdigit():
        sys.exit(__doc__)
    uid = args[0]
    key = "u" + uid
    if "--key" in args:
        key = args[args.index("--key") + 1]
    with open(os.path.join(OUT, f"restore_{uid}.json"), encoding="utf-8") as f:
        r = json.load(f)
    pets = "{" + ", ".join(f"[{lua_str(k)}] = {int(v)}" for k, v in sorted(r.get("pets", {}).items())) + "}"
    lists = "\n".join(f"\t{k} = {lua_list(r.get(k, []))}," for k in FIELDS_LIST)
    lua = f'''-- restore_push.py: write restore list for {r.get("name")} ({uid}) -> RestoreItems_v1/{key}
local DSS = game:GetService("DataStoreService")
local store = DSS:GetDataStore("RestoreItems_v1")
local rec = {{
\tuserId = {int(r["userId"])},
\tname = {lua_str(r.get("name", ""))},
\tsource = {lua_str(r.get("source", ""))},
\tpushedAt = os.time(),
\tpets = {pets},
\tplots = {int(r.get("plots") or 0)},
\tsultan = {"true" if r.get("sultan") is True else "false"},
{lists}
}}
local result
store:UpdateAsync({lua_str(key)}, function(old)
\tif type(old) == "table" then rec.done = old.done; rec.doneAt = old.doneAt end
\tresult = rec
\treturn rec
end)
local n = 0
for _ in pairs(rec.pets) do n += 1 end
return string.format("saved {key}: pets %d rods %d petRods %d mounts %d acc %d furn %d backs %d plots %d%s", n, #rec.rods, #rec.petRods,
\t#rec.mounts, #rec.mountAccessories, #rec.furniture, #rec.backs, rec.plots,result.doneAt and " (ALREADY DONE " .. os.date("!%Y-%m-%d", result.doneAt) .. ")" or "")
'''
    path = os.path.join(OUT, f"push_{uid}.lua")
    with open(path, "w", encoding="utf-8") as f:
        f.write(lua)
    print(lua)
    print(f"-- saved {path}", file=sys.stderr)


if __name__ == "__main__":
    main()
