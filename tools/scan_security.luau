--[[
scan_security.luau: security scan of every script in the open place (made 2026-12-10)

Finds code that could send data out of the game, load code from outside, hide code, or send
players / money somewhere else. Read-only: it changes nothing in the place.

Run before every publish:
  - Claude: execute_luau (datamodel Edit) with this whole file as the code.
  - By hand: View > Command Bar, paste the whole file, Enter; the report prints in Output.

Result: "RESULT: CLEAN" or "RESULT: CHECK n item(s)". Every CHECK line names the script and what to read.
A CHECK is not always bad (e.g. a new script using HttpService:JSONEncode is fine); read the code, then
add it to the allow lists below if it is OK.

Not covered here (check by hand): Game Settings > Security > Allow Third Party Teleports (should be OFF),
who can edit the group/game, Studio plugins. (HTTP and Third Party Sales ARE checked.)
Game Pass owners are checked only when CHECK_PASS_OWNERS = true (slow, network calls).
]]

local CHECK_PASS_OWNERS = true
local OUR_GROUP_ID = 642396060

-- ===== allow lists (what the game is known to use, 2026-12-10) =====
local ALLOWED_ROOTS = { ServerScriptService = true, StarterPlayer = true, ReplicatedStorage = true, ServerStorage = true }
local ALLOWED_SERVERSTORAGE = { -- the only scripts expected in ServerStorage
	["ServerStorage.ToolVisualHelper"] = true,
	["ServerStorage.SeedPacketBuilder"] = true,
	["ServerStorage.OrchardTemplates.FakeGuard.Animate"] = true, -- Roblox's standard Animate
}
local ALLOWED_HTTP_METHODS = { JSONEncode = true, JSONDecode = true, GenerateGUID = true, UrlEncode = true }
local ALLOWED_URL_HOSTS = { ["www.roblox.com"] = true }
local ALLOWED_WORD_DISCORD = { ["ReplicatedStorage.DonationAnnounceConfig"] = true } -- block list of link words
local ALLOWED_TELEPORT_TARGETS = { ["game.PlaceId"] = true, ["Config.TransitPlaceId"] = true }

-- ===== patterns that are always a CHECK =====
local DANGER = {
	{ "require(number)", "require%s*%(%s*%d" },
	{ "loadstring", "loadstring" },
	{ "getfenv/setfenv", "[gs]etfenv" },
	{ "InsertService", "InsertService" },
	{ "LoadAsset", "LoadAsset" },
	{ "GetObjects", "GetObjects" },
	{ "PostAsync", "PostAsync" },
	{ "RequestAsync", "RequestAsync" },
	{ "webhook", "[Ww]ebhook" },
	{ "OpenBrowserWindow", "OpenBrowserWindow" },
	{ "hex escapes", "\\x%x%x" },
	{ "Lua bytecode", "\\27Lua" },
	{ "long encoded text (60+ chars)", "[A-Za-z0-9+/=]" .. string.rep("[A-Za-z0-9+/=]", 59) },
	{ "_G use", "_G%s*[%.%[]" },
	{ "Third-party purchase (PromptPurchase / Bundle)", "Prompt%a-Purchase%s*%(" },
}
local DANGER_OK_PROMPTS = { PromptProductPurchase = true, PromptGamePassPurchase = true, PromptProductPurchaseFinished = true, PromptGamePassPurchaseFinished = true, PromptPurchaseFinished = true }

-- ===================================================================
local checks, notes = {}, {}
local function check(s) table.insert(checks, s) end
local function note(s) table.insert(notes, s) end

-- settings
local okHttp, httpOn = pcall(function() return game:GetService("HttpService").HttpEnabled end)
if okHttp and httpOn then check("Game Settings: Allow HTTP Requests is ON (should be OFF)") else note("HttpEnabled = " .. tostring(okHttp and httpOn)) end
-- Game Settings > Security > Allow Third Party Sales is stored as Workspace.AllowThirdPartySales
local okSales, salesOn = pcall(function() return workspace.AllowThirdPartySales end)
if okSales and salesOn then check("Game Settings: Allow Third Party Sales is ON (should be OFF)") else note("AllowThirdPartySales = " .. tostring(okSales and salesOn)) end
-- Allow Third Party Teleports is a game (universe) setting, not readable here: check it by hand

-- collect scripts + packages
local scripts, packages, i = {}, {}, 0
for _, d in ipairs(game:GetDescendants()) do
	i += 1
	if d:IsA("LuaSourceContainer") then table.insert(scripts, d) end
	if d:IsA("PackageLink") then table.insert(packages, d) end
	if i % 20000 == 0 then task.wait() end
end
table.sort(scripts, function(a, b) return a:GetFullName() < b:GetFullName() end)
note("scripts = " .. #scripts .. ", packages = " .. #packages)

for _, p in ipairs(packages) do
	local okId, id = pcall(function() return p.PackageId end)
	note("package: " .. p.Parent:GetFullName() .. " " .. tostring(okId and id or "?"))
	for _, d in ipairs(p.Parent:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then check("script inside a package: " .. d:GetFullName()) end
	end
end

local passIds = {}
for n, sc in ipairs(scripts) do
	local name = sc:GetFullName()
	local root = name:match("^[^%.]+")
	if not ALLOWED_ROOTS[root] then check("script in unusual place: " .. name) end
	if root == "ServerStorage" and not ALLOWED_SERVERSTORAGE[name] then check("new script in ServerStorage: " .. name) end
	if sc.Name:match("^%s") or sc.Name:match("%s$") or sc.Name == "Script" or sc.Name == "LocalScript" or sc.Name == "ModuleScript" then
		note("odd script name: [" .. sc.Name .. "] " .. name)
	end

	local src = sc.Source
	for _, p in ipairs(DANGER) do
		for hit in src:gmatch(p[2]) do
			local bad = true
			if p[1]:find("Third%-party purchase") then
				local fn = hit:match("(Prompt%a-Purchase)")
				bad = not DANGER_OK_PROMPTS[fn]
			end
			if bad then check(p[1] .. ": " .. name .. "  (" .. hit:sub(1, 40) .. ")") break end
		end
	end

	-- HttpService methods (any local name bound to it, plus direct GetService calls)
	if src:find("HttpService") then
		local vars = {}
		for v in src:gmatch("local%s+([%w_]+)%s*=%s*game:GetService%(%s*[\"']HttpService[\"']%s*%)") do vars[v] = true end
		local function look(m) if not ALLOWED_HTTP_METHODS[m] then check("HttpService:" .. m .. " in " .. name) end end
		for v in pairs(vars) do for m in src:gmatch(v .. "%s*:%s*([%w_]+)") do look(m) end end
		for m in src:gmatch("GetService%(%s*[\"']HttpService[\"']%s*%)%s*:%s*([%w_]+)") do look(m) end
	end

	for host in src:gmatch("https?://([^/%s\"'%)]+)") do
		if not ALLOWED_URL_HOSTS[host] then check("outside URL " .. host .. " in " .. name) end
	end
	if src:find("[Dd]iscord") and not ALLOWED_WORD_DISCORD[name] then check("word 'discord' in " .. name) end

	for target in src:gmatch("Teleport%a*Async%s*%(%s*([^,%)]+)") do
		target = target:gsub("%s+$", "")
		if not ALLOWED_TELEPORT_TARGETS[target] then check("teleport to " .. target .. " in " .. name) end
	end

	for line in src:gmatch("[^\n]+") do
		if line:lower():find("pass") and not line:match("^%s*%-%-") then
			for num in line:gmatch("%f[%d](%d%d%d%d%d%d%d+)%f[%D]") do passIds[tonumber(num)] = passIds[tonumber(num)] or name end
		end
	end

	if n % 25 == 0 then task.wait() end
end

-- Game Pass owners (numbers on lines that mention "pass"; non-pass numbers just fail the lookup)
if CHECK_PASS_OWNERS then
	local MS = game:GetService("MarketplaceService")
	local results, pending = {}, 0
	for id in pairs(passIds) do
		pending += 1
		task.spawn(function()
			local ok, info = pcall(function() return MS:GetProductInfo(id, Enum.InfoType.GamePass) end)
			results[id] = ok and info or false
			pending -= 1
		end)
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 20 do task.wait(0.2) end
	local ours = 0
	for id, info in pairs(results) do
		if info and info.Creator then
			local c = info.Creator
			if c.CreatorType == "Group" and c.CreatorTargetId == OUR_GROUP_ID then ours += 1
			else check(("Game Pass %d (%s) belongs to %s %s, not our group (in %s)"):format(id, tostring(info.Name), tostring(c.CreatorType), tostring(c.Name), passIds[id])) end
		end
	end
	note("game passes owned by our group = " .. ours .. (pending > 0 and (" (" .. pending .. " lookups timed out)") or ""))
end

local report = { "==== scan_security " .. os.date("!%Y-%m-%d %H:%M UTC") .. " place " .. game.PlaceId .. " ====" }
for _, s in ipairs(notes) do table.insert(report, "  info: " .. s) end
for _, s in ipairs(checks) do table.insert(report, "  CHECK: " .. s) end
table.insert(report, #checks == 0 and "RESULT: CLEAN" or ("RESULT: CHECK " .. #checks .. " item(s)"))
local text = table.concat(report, "\n")
print(text)
return text
