-- OxUI bug grabber: every Lua error from any addon (and blocked protected
-- actions) is caught, kept in the error log across reloads (/ox errors) and
-- shown in an "Errors" chat tab with a short stack. The same error again only
-- bumps its count, so a looping error can't flood. A part like the others:
-- off on the Modules page, and errors go back to Blizzard alone.
local _, A = ...

local win            -- the Errors chat window
local pending = {}   -- errors caught before the saved settings are loaded
local MAX_PENDING = 50

local function on()
	return not (A.db and A.db.modules and A.db.modules.luaerrors == false)
end

-- "Interface/AddOns/Name/file.lua:12: ..." -> "Name"
local function addonOf(msg, stack)
	local name = msg:match("AddOns[/\\]([^/\\]+)[/\\]") or (stack and stack:match("AddOns[/\\]([^/\\]+)[/\\]"))
	return name or "?"
end

-- One error: time, addon, the message itself; the stack the first time it shows.
local function print1(e, when, withStack)
	local times = (e.count or 1) > 1 and ("  |cff888888x" .. e.count .. "|r") or ""
	win:AddMessage(("|cffd04030%s|r |cffc9a25a%s|r |cffffd0a0%s|r%s"):format(when, e.where, e.msg, times))
	if not withStack then return end
	for line in (e.stack or ""):gmatch("[^\n]+") do
		if not line:find("ErrorChat.lua", 1, true) then win:AddMessage("|cff888888   " .. line .. "|r") end
	end
end

local function show(e, isNew)
	-- its tab was closed: the frame may be someone else's window now
	if win and A.char.chatKeys[win:GetName()] ~= "luaerrors" then win = nil end
	if not win then return end
	if isNew then print1(e, date("%H:%M:%S"), true) return end
	-- the same error again: its text and count (up to 5 times, then every 10th, so a loop can't flood)
	if e.count <= 5 or e.count % 10 == 0 then print1(e, date("%H:%M:%S"), false) end
end

local function record(msg, stack)
	msg = tostring(msg)
	local where = addonOf(msg, stack)
	if not A.db then
		if #pending < MAX_PENDING then pending[#pending + 1] = { where, msg, stack } end
		return
	end
	local e, isNew = A.LogError(where, msg, stack)
	if e then show(e, isNew) end
end

-- Chained onto the handler already there (Blizzard's, or another bug
-- grabber's), so it still sees every error too.
local prev = geterrorhandler()
seterrorhandler(function(msg, ...)
	if on() then
		local stack = debugstack and debugstack(3, 8, 0)
		pcall(record, msg, stack)
	end
	if prev then return prev(msg, ...) end
end)

-- Blocked actions (taint: an addon touched something protected in combat)
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_ACTION_BLOCKED")
ev:RegisterEvent("ADDON_ACTION_FORBIDDEN")
ev:SetScript("OnEvent", function(_, e, addon, fn)
	if not on() then return end
	local what = (e == "ADDON_ACTION_BLOCKED") and "blocked" or "forbidden"
	-- the event comes in the middle of the refused call, so the stack leads to it; the
	-- first line names the addon (addonOf reads it)
	local stack = debugstack and debugstack(2, 8, 0) or ""
	pcall(record, ("%s tried to call %s (%s)"):format(tostring(addon), tostring(fn), what),
		("Interface/AddOns/%s/%s\n%s"):format(tostring(addon), InCombatLockdown() and " in combat" or "", stack))
end)

-- the tab, once Chat has set up its own
function A.ClearErrors()
	A.db.errors = nil
	if win then win:Clear() end
end

A.Module("luaerrors", function()
	for _, p in ipairs(pending) do pcall(record, p[2], p[3]) end
	wipe(pending)
	local w = CreateFrame("Frame")
	w:RegisterEvent("PLAYER_ENTERING_WORLD")
	w:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		C_Timer.After(2, function()
			if not A.EnsureChatWindow then return end
			win = A.EnsureChatWindow("luaerrors", "Errors")
			if not win then return end
			if ChatFrame_RemoveAllMessageGroups then ChatFrame_RemoveAllMessageGroups(win) end
			if ChatFrame_RemoveAllChannels then ChatFrame_RemoveAllChannels(win) end
			local list = A.db.errors or {}
			win:AddMessage(("|cffffb84dOxUI|r bug grabber: %d error%s in the log%s (/ox errors clear to empty it)")
				:format(#list, #list == 1 and "" or "s", #list > 0 and ", oldest first:" or ""))
			-- the log so far, in full: what happened before this tab existed (earlier sessions, loading)
			for _, e in ipairs(list) do print1(e, e.time or "", true) end
		end)
	end)
end)
