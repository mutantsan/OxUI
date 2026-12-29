-- OxUI Loot, three pieces, each with its own switch:
--   window  the loot window in the OxUI look. Blizzard's own LootFrame keeps
--           running underneath, unseen, so bind confirmations, Esc and addons
--           that ask whether it is open work as before.
--   feed    what you just looted, right of center, fading after a while
--   rolls   a card per group roll: Need / Greed / Pass, and a line that sums up
--           how it stands. Who chose what and rolled which number is a table
--           beside the card, under the mouse only (or always, in the card)
--
-- Roll data comes from two places: the client's loot history (choice and number
-- of everyone) and, for drops that aren't in it, the roll lines in chat.
--
-- Nothing here needs a group to try: the Preview buttons in the settings push made-up
-- events through the same functions the real ones go through (T, at the end).
-- Real roll events are kept in OxUICharDB.lootLog, for bug hunting.

local _, A = ...

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local COINS = "Interface\\Icons\\INV_Misc_Coin_01"

local function cfg() return A.db.loot end

-- a value addon code may look at, or nil
local function plain(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end

local function log(...)
	local parts = {}
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		parts[i] = (issecretvalue and issecretvalue(v)) and "SECRET" or tostring(v)
	end
	A.char.lootLog = A.char.lootLog or {}
	local l = A.char.lootLog
	l[#l + 1] = date("%m-%d %H:%M:%S ") .. table.concat(parts, " ")
	while #l > 200 do table.remove(l, 1) end
end

local function text(parent, size, font, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	A.SetNameFont(fs, font or A.FONT_BODY, A.FS(size), "")
	fs:SetJustifyH(justify or "LEFT")
	fs:SetWordWrap(false)
	fs:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)
	return fs
end

local function qualityColor(q)
	local get = (C_Item and C_Item.GetItemQualityColor) or GetItemQualityColor
	if q and get then
		local r, g, b = get(q)
		if r then return r, g, b end
	end
	return A.C.text[1], A.C.text[2], A.C.text[3]
end

local function itemID(link)
	return type(link) == "string" and tonumber(link:match("|Hitem:(%d+)")) or nil
end

-- name, quality, icon; what isn't cached yet is guessed from the link
local function itemInfo(link)
	local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	local name, _, quality, _, _, _, _, _, _, icon = get(link)
	if name then return name, quality, icon, true end
	local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if instant then icon = select(5, instant(link)) end
	return link:match("|h%[(.-)%]|h") or link, nil, icon, false
end

local function whenLoaded(id, fn)
	if not (id and Item and Item.CreateFromItemID) then return end
	local it = Item:CreateFromItemID(id)
	if not it:IsItemEmpty() then it:ContinueOnItemLoad(fn) end
end

-- an icon in a thin frame colored by quality, with a stack count
local function iconBox(parent, size)
	local box = CreateFrame("Frame", nil, parent)
	box:SetSize(size, size)
	box.tex = box:CreateTexture(nil, "ARTWORK")
	box.tex:SetAllPoints()
	box.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	box.edge = A.Wrap(box, box, 9, true)
	box.count = box.edge:CreateFontString(nil, "OVERLAY")
	box.count:SetFont(A.FONT_BODY, A.FS(11), "OUTLINE")
	box.count:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 1)
	function box:Set(icon, count, r, g, b)
		self.tex:SetTexture(icon or QUESTION)
		self.count:SetText(count and count > 1 and count or "")
		self.edge:SetBackdropBorderColor(r, g, b, 1)
	end
	return box
end

local function wash(parent, c, a1, a2)
	local t = parent:CreateTexture(nil, "BACKGROUND")
	t:SetAllPoints()
	t:SetColorTexture(1, 1, 1, 1)
	t:SetGradient("HORIZONTAL", CreateColor(c[1], c[2], c[3], a1), CreateColor(c[1], c[2], c[3], a2))
	return t
end

local function textButton(parent, label, w, h)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)
	b.edge = A.Wrap(b, b, 8, true)
	b.label = text(b, 11, nil, "CENTER")
	b.label:SetPoint("CENTER")
	b.label:SetText(label)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.18)
	return b
end

local function closeButton(parent, fn, ink)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(18, 18)
	b.label = text(b, 12, nil, "CENTER")
	b.label:SetPoint("CENTER")
	b.label:SetText("X")
	if ink then A.Ink(b.label) end
	b:SetScript("OnClick", fn)
	return b
end

-- Put a movable frame where it was dragged to, or at its default spot.
local function placer(key, f, ...)
	local default = { ... }
	return function()
		local p = A.db.pos[key]
		f:ClearAllPoints()
		if p then f:SetPoint(p[1], UIParent, p[3], p[4], p[5])
		else f:SetPoint(default[1], UIParent, default[2], default[3], default[4]) end
	end
end

-- Keep a Blizzard window running but out of sight and out of the mouse's way.
-- wanted(): false gives it back. veil: also hang it under a transparent frame;
-- its own alpha alone isn't enough when an opening animation sets it back to 1.
local ghosted = {}
local veilFrame
local function ghost(f, wanted, veil)
	if not f or ghosted[f] then return end
	local muted = setmetatable({}, { __mode = "k" })
	ghosted[f] = true
	if veil and not veilFrame then
		veilFrame = CreateFrame("Frame", nil, UIParent)
		veilFrame:SetAllPoints()
		veilFrame:SetAlpha(0)
	end
	local loud = setmetatable({}, { __mode = "k" })   -- parts that ignore their parent's alpha
	local function hang(parent)
		if not veil or f:GetParent() == parent then return end
		local strata, level = f:GetFrameStrata(), f:GetFrameLevel()
		f:SetParent(parent)
		f:SetFrameStrata(strata)
		f:SetFrameLevel(level)
	end
	local function mute(x)
		if x:IsForbidden() or (InCombatLockdown() and x:IsProtected()) then return end
		local click, motion = x:IsMouseClickEnabled(), x:IsMouseMotionEnabled()
		if click or motion then
			muted[x] = { click, motion }
			x:EnableMouse(false)
		end
		if x:IsIgnoringParentAlpha() then
			loud[x] = true
			x:SetIgnoreParentAlpha(false)
		end
		for _, c in ipairs({ x:GetChildren() }) do mute(c) end
	end
	local function apply()
		if wanted() and not f.isInEditMode then
			hang(veilFrame)
			f:SetAlpha(0)
			mute(f)
		else
			if f:GetParent() == veilFrame then hang(UIParent) end
			f:SetAlpha(1)
			for x in pairs(loud) do
				x:SetIgnoreParentAlpha(true)
				loud[x] = nil
			end
			for x, was in pairs(muted) do
				x:SetMouseClickEnabled(was[1])
				x:SetMouseMotionEnabled(was[2])
				muted[x] = nil
			end
		end
	end
	f:HookScript("OnShow", function()
		apply()
		C_Timer.After(0, apply)   -- its rows are made a frame later
	end)
	if veil then apply() end
	return apply
end

---------------------------------------------------------------------------
-- Reading chat lines. Patterns are made from the client's own format strings,
-- so any language works. What an argument is, is told by its looks: an item
-- link, a number, or else a name.
---------------------------------------------------------------------------
local HISTORY = "|HlootHistory:.-|h.-|h:?%s*"

-- Without the "[Loot]" link in front; positions ("%2$s") shift down with it.
local function stripHistory(fmt)
	local s, e = fmt:find(HISTORY)
	if not s then return fmt end
	local gone = tonumber(fmt:sub(s, e):match("%%(%d)%$"))
	local rest = fmt:sub(1, s - 1) .. fmt:sub(e + 1)
	if gone then
		rest = rest:gsub("%%(%d)%$", function(p)
			p = tonumber(p)
			return "%" .. (p > gone and p - 1 or p) .. "$"
		end)
	end
	return rest
end

local function toPattern(fmt)
	local p = stripHistory(fmt):gsub("%%%d%$", "%%")
	p = p:gsub("%%s", "\1"):gsub("%%d", "\2")
	p = p:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	return "^" .. p:gsub("\1", "(.-)"):gsub("\2", "(%%d+)") .. "$"
end

local function reader(list)
	local out = {}
	for _, e in ipairs(list) do
		local fmt = _G[e[1]]
		if type(fmt) == "string" then out[#out + 1] = { toPattern(fmt), e } end
	end
	return out
end

-- the matching entry, item link, number, name
local function read(patterns, msg)
	msg = msg:gsub(HISTORY, "")
	for _, p in ipairs(patterns) do
		local got = { msg:match(p[1]) }
		if got[1] then
			local link, n, name
			for _, v in ipairs(got) do
				if v:find("|Hitem:", 1, true) then link = v
				elseif v:find("^%d+$") then n = tonumber(v)
				elseif v ~= "" then
					name = v:gsub("|Hplayer:.-|h%[?(.-)%]?|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
				end
			end
			return p[2], link, n, name
		end
	end
end

local MINE, ROLLS   -- made at load, when the format strings are there

---------------------------------------------------------------------------
-- The feed
---------------------------------------------------------------------------
local FEED_W, FEED_H, FADE = 270, 30, 0.6
local feed, placeFeed
local rows, entries = {}, {}   -- entries: oldest first

local function feedRow(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, feed)
	r:SetSize(FEED_W, FEED_H - 4)
	wash(r, A.C.umber, 0.92, 0.82)   -- dark to the end: the price sits there
	r.icon = iconBox(r, FEED_H - 8)
	r.icon:SetPoint("LEFT", 3, 0)
	r.name = text(r, 12)
	r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
	r.price = text(r, 13, nil, "RIGHT")
	r.price:SetPoint("RIGHT", -6, 0)
	r.name:SetPoint("RIGHT", r.price, "LEFT", -6, 0)
	-- hovering shows the item; clicks go through to the world
	r:EnableMouse(true)
	r:SetMouseClickEnabled(false)
	r:SetScript("OnEnter", function(self)
		if not (self.entry and self.entry.link) then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetHyperlink(self.entry.link:match("|H(.-)|h"))
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", GameTooltip_Hide)
	rows[i] = r
	return r
end

local function rowAlpha(e) return math.max(0, math.min(1, (e.expires - GetTime()) / FADE)) end

-- Fire on a row, by what was looted. h: how high, time: how long in seconds (nil: as long
-- as the row shows), embers: sparks rising off it, icon: fire on the icon and a sweep of
-- light instead of the whole row burning.
local FIRE = {
	rare      = { h = 24, time = 1.8, embers = 0 },
	epic      = { h = 40, time = 4, embers = 8 },
	legendary = { h = 48, embers = 14 },
	quest     = { time = 4, embers = 0, icon = true, color = { 1, 0.78, 0.2 } },
}
local FIRE_FRAMES, FIRE_FPS = 32, 24   -- both sheets in Media: flames (4x8), flame-icon (8x4)

local function fireKind(e)
	local q = e.quality or 1
	if e.money then return
	elseif q >= 5 then return "legendary"
	elseif q == 4 then return "epic"
	elseif q == 3 then return "rare" end
	local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	local class = instant and select(6, instant(e.link))
	if e.quest or class == 12 then return "quest" end   -- 12: the quest item class
end

local function light(e)
	local kind = cfg().feedFire and fireKind(e)
	e.fire, e.lit = kind and FIRE[kind] or nil, GetTime()
end

local function flameLayer(parent, sheet, w, scale, layer)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(A.MEDIA .. sheet)
	t:SetBlendMode("ADD")
	t:SetWidth(w)
	t.scale = scale   -- the core is a lower, paler copy of the same flame
	return t
end

local function fireOf(r)
	local f = r.fire
	if f then return f end
	f = CreateFrame("Frame", nil, r)
	f:SetAllPoints()
	f:SetFrameLevel(r.icon.edge:GetFrameLevel() + 1)   -- in front of the icon
	f.row, f.icon, f.embers = {}, {}, {}
	for _, scale in ipairs({ 1, 0.55 }) do
		for side = 0, 1 do   -- the sheet tiles sideways: two make a row
			local t = flameLayer(r, "flames", FEED_W / 2, scale, "BORDER")   -- behind the text
			t:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", side * FEED_W / 2, 0)
			f.row[#f.row + 1] = t
		end
		local t = flameLayer(f, "flame-icon", 38, scale, "ARTWORK")
		t:SetPoint("BOTTOM", r.icon, "BOTTOM", 0, -1)
		f.icon[#f.icon + 1] = t
	end
	f.sweep = r:CreateTexture(nil, "BORDER")
	f.sweep:SetColorTexture(1, 1, 1, 1)
	f.sweep:SetBlendMode("ADD")
	r.fire = f
	return f
end

local function burn(r, e)
	local spec = e and e.fire
	local t = spec and GetTime() - e.lit
	if not spec or (spec.time and t >= spec.time) then
		if r.fire and r.fire.on then
			r.fire.on = false
			r.fire:Hide()
			for _, x in ipairs(r.fire.row) do x:Hide() end
			for _, x in ipairs(r.fire.embers) do x:Hide() end
			r.fire.sweep:Hide()
		end
		return
	end
	local f = fireOf(r)
	f.on = true
	f:Show()
	local cr, cg, cb = qualityColor(e.quality)
	if spec.color then cr, cg, cb = unpack(spec.color) end
	-- flares up, then settles; dies down at the end
	local size = math.min(1, t / 0.25) * (1 + 0.35 * math.max(0, 1 - t / 0.8))
	local fade = spec.time and math.min(1, (spec.time - t) / 0.8) or 1
	size = size * (0.4 + 0.6 * fade)
	local frame = math.floor(t * FIRE_FPS) % FIRE_FRAMES
	local function paint(list, shown, h, cols, lines, alpha)
		local c, l = frame % cols, math.floor(frame / cols)
		for _, x in ipairs(list) do
			x:SetShown(shown)
			if shown then
				x:SetTexCoord(c / cols, (c + 1) / cols, l / lines, (l + 1) / lines)
				x:SetHeight(math.max(1, h * size * x.scale))
				local pale = x.scale < 1 and 0.55 or 0
				x:SetVertexColor(cr + (1 - cr) * pale, cg + (1 - cg) * pale, cb + (1 - cb) * pale, alpha * fade)
			end
		end
	end
	paint(f.row, not spec.icon, spec.h or 1, 4, 8, 0.6)
	paint(f.icon, spec.icon or false, 40, 8, 4, 0.75)
	for i = 1, math.max(spec.embers, #f.embers) do
		local x = f.embers[i]
		if i > spec.embers then x:Hide() else
			if not x then
				x = f:CreateTexture(nil, "OVERLAY")
				x:SetColorTexture(1, 1, 1, 1)
				x:SetBlendMode("ADD")
				x:SetSize(2, 2)
				f.embers[i] = x
			end
			-- each its own place, pace and start, the same every time
			local p = t * (0.45 + (i * 0.37) % 0.4) + (i * 0.61) % 1
			local up = p % 1
			local at = (i * 0.618 + math.floor(p) * 0.27) % 1
			x:SetPoint("BOTTOM", r, "BOTTOMLEFT", 6 + at * (FEED_W - 12) + math.sin(up * 6 + i) * 4, up * (spec.h + 16))
			x:SetVertexColor(cr + (1 - cr) * 0.4, cg + (1 - cg) * 0.4, cb + (1 - cb) * 0.4, (1 - up) * fade)
			x:Show()
		end
	end
	local s = t / 0.7
	f.sweep:SetShown(spec.icon and s < 1 or false)
	if spec.icon and s < 1 then
		f.sweep:SetPoint("TOPLEFT", r, "TOPLEFT", s * (FEED_W - 60), 0)
		f.sweep:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", s * (FEED_W - 60) + 60, 0)
		f.sweep:SetGradient("HORIZONTAL", CreateColor(cr, cg, cb, 0), CreateColor(cr, cg, cb, 0.45 * (1 - s)))
	end
end

-- "1g 6s 18c", each in its metal's color: coin icons are a smudge at this size
local function coins(n)
	local g, s, c = math.floor(n / 10000), math.floor(n / 100) % 100, n % 100
	local out = {}
	if g > 0 then out[#out + 1] = "|cffffd24a" .. g .. "g|r" end
	if s > 0 then out[#out + 1] = "|cffe6e9f0" .. s .. "s|r" end
	if c > 0 then out[#out + 1] = "|cfff0a070" .. c .. "c|r" end
	return table.concat(out, " ")
end

-- What one of these is worth: its auction price (Auctionator's last scan) if
-- that's wanted and known, else what a vendor pays. nil: worth nothing.
local function worth(link)
	local mode = cfg().feedPrice
	if mode == "none" then return end
	if mode == "auction" then
		local api = Auctionator and Auctionator.API and Auctionator.API.v1
		if api and api.GetAuctionPriceByItemLink then
			local ok, p = pcall(api.GetAuctionPriceByItemLink, "OxUI", link)
			if ok and p and p > 0 then return p end
		end
	end
	local sell = select(11, ((C_Item and C_Item.GetItemInfo) or GetItemInfo)(link))
	return sell and sell > 0 and sell or nil
end

-- big sums without the small change
local function priceText(link, count)
	local each = worth(link)
	if not each then return "" end
	local n = each * count
	if n >= 1000000 then n = n - n % 10000 elseif n >= 10000 then n = n - n % 100 end
	return coins(n)
end

local function drawFeed()
	local n = #entries
	for i = 1, math.max(n, #rows) do
		local e = entries[n - i + 1]   -- newest at the bottom
		local r = feedRow(i)
		r.entry = e
		if e then
			r:ClearAllPoints()
			r:SetPoint("BOTTOMRIGHT", feed, "BOTTOMRIGHT", 0, (i - 1) * FEED_H)
			if e.money then
				r.icon:Set(COINS, nil, A.C.amber[1], A.C.amber[2], A.C.amber[3])
				r.name:SetText(coins(e.money))
				r.price:SetText("")
				r.name:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
			else
				local cr, cg, cb = qualityColor(e.quality)
				r.icon:Set(e.icon, e.count, cr, cg, cb)
				r.name:SetText(e.count > 1 and (e.name .. " x" .. e.count) or e.name)
				r.name:SetTextColor(cr, cg, cb)
				r.price:SetText(priceText(e.link, e.count))
			end
			r:SetAlpha(rowAlpha(e))
			burn(r, e)
			r:Show()
		else
			r:Hide()
		end
	end
	feed.tick:SetShown(n > 0)
end

local function tickFeed()
	local now, gone = GetTime(), false
	for i = 1, #rows do
		local r = rows[i]
		local e = r:IsShown() and r.entry
		if e then
			if r:IsMouseOver() then e.expires = math.max(e.expires, now + 1.5) end
			r:SetAlpha(rowAlpha(e))
			burn(r, e)
		end
	end
	for i = #entries, 1, -1 do
		if entries[i].expires <= now then table.remove(entries, i); gone = true end
	end
	if gone then drawFeed() end
end

-- The same thing again while it's still showing adds up on its row.
local function addToFeed(new)
	local e
	for i, old in ipairs(entries) do
		if old.key == new.key then e = table.remove(entries, i) break end
	end
	if e then
		if e.money then e.money = e.money + new.money else e.count = e.count + new.count end
	else
		e = new
	end
	e.expires = GetTime() + cfg().feedTime
	light(e)
	entries[#entries + 1] = e
	while #entries > A.Tune("loot.feedMax") do table.remove(entries, 1) end
	drawFeed()
end

local function lootedItem(link, count)
	local name, quality, icon, known = itemInfo(link)
	if not known then
		-- first time this client sees the item: wait for its quality
		local done
		local function go()
			if done then return end
			done = true
			local nm, q, ic = itemInfo(link)
			if (q or 1) >= cfg().feedQuality then
				addToFeed({ key = link, link = link, name = nm, quality = q, icon = ic, count = count })
			end
		end
		whenLoaded(itemID(link), go)
		C_Timer.After(2, go)
		return
	end
	if quality >= cfg().feedQuality then
		addToFeed({ key = link, link = link, name = name, quality = quality, icon = icon, count = count })
	end
end

local function onLootChat(msg)
	if not cfg().feed then return end
	local e, link, n = read(MINE, msg)
	if e and link then lootedItem(link, n or 1) end
end

local function onMoneyChat(msg)
	if not (cfg().feed and cfg().feedMoney) then return end
	local total = 0
	for fmt, worth in pairs({ [GOLD_AMOUNT or "%d Gold"] = 10000, [SILVER_AMOUNT or "%d Silver"] = 100, [COPPER_AMOUNT or "%d Copper"] = 1 }) do
		local p = fmt:gsub("%%d", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(%%d+)")
		total = total + (tonumber(msg:match(p)) or 0) * worth
	end
	if total > 0 then addToFeed({ key = "money", money = total }) end
end

local function sizeFeed()
	if feed then feed:SetSize(FEED_W, A.Tune("loot.feedMax") * FEED_H) end
end

local function buildFeed()
	feed = CreateFrame("Frame", "OxUILootFeed", UIParent)
	feed:SetFrameStrata("MEDIUM")
	feed.tick = CreateFrame("Frame", nil, feed)
	feed.tick:Hide()
	feed.tick:SetScript("OnUpdate", tickFeed)
	sizeFeed()
	placeFeed = placer("lootfeed", feed, "RIGHT", "RIGHT", -300, 0)   -- clear of a long quest tracker (280 wide)
	placeFeed()
	A.RegisterMover({ key = "lootfeed", label = "Loot feed", target = feed, place = placeFeed, point = "TOPRIGHT",
		enabled = function() return cfg().feed end })
end

---------------------------------------------------------------------------
-- The loot window
---------------------------------------------------------------------------
local WIN_W, ROW, HEAD, FOOT = 236, 38, 26, 30
local win, placeWin
local slots = {}
local ghostLoot     -- hides Blizzard's window (again); set at load
local isOpen, cursorX, cursorY = false, nil, nil
local fakeLoot     -- the test's loot, instead of the game's
local lastSlot     -- the slot clicked last, for the master looter's list
local fakeTake

local function readSlots()
	if fakeLoot then return fakeLoot end
	local list = {}
	for i = 1, GetNumLootItems() do
		if LootSlotHasItem(i) then
			local icon, name, count, _, quality, locked, quest, _, _, coin = GetLootSlotInfo(i)
			list[#list + 1] = { slot = i, icon = icon, name = plain(name) and name:gsub("\n", " ") or "?",
				count = plain(count), quality = plain(quality), locked = plain(locked), quest = plain(quest),
				coin = plain(coin), link = plain(GetLootSlotLink(i)) }
		end
	end
	return list
end

local function lootRow(i)
	local r = slots[i]
	if r then return r end
	r = CreateFrame("Button", nil, win)
	r:SetPoint("TOPLEFT", 6, -HEAD - 6 - (i - 1) * ROW)
	r:SetPoint("RIGHT", -6, 0)
	r:SetHeight(ROW - 4)
	r.wash = wash(r, A.C.slot, 0.9, 0.25)
	r.icon = iconBox(r, ROW - 10)
	r.icon:SetPoint("LEFT", 4, 0)
	r.name = text(r, 12)
	r.name:SetPoint("LEFT", r.icon, "RIGHT", 9, 0)
	r.name:SetPoint("RIGHT", -6, 0)
	r.sub = text(r, 10)
	r.sub:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.16)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", function(self)
		local d = self.data
		if not d then return end
		if d.link and IsModifiedClick() and HandleModifiedItemClick(d.link) then return end
		if fakeLoot then return fakeTake(d) end
		lastSlot = d.slot
		LootSlot(d.slot)
	end)
	r:SetScript("OnEnter", function(self)
		local d = self.data
		if not d or d.coin then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if fakeLoot then
			GameTooltip:SetHyperlink(d.link:match("|H(.-)|h"))
		elseif d.link and d.link:find("|Hcurrency:", 1, true) and GameTooltip.SetLootCurrency then
			GameTooltip:SetLootCurrency(d.slot)
		else
			GameTooltip:SetLootItem(d.slot)
		end
		GameTooltip:Show()
		if CursorUpdate then CursorUpdate(self) end
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide(); ResetCursor() end)
	slots[i] = r
	return r
end

local function sourceName()
	if fakeLoot then return "Test loot" end
	if IsFishingLoot and IsFishingLoot() then return PROFESSIONS_FISHING or "Fishing" end
	local guid = plain((GetLootSourceInfo(1)))
	if guid and guid == plain(UnitGUID("target")) then
		local name = plain((UnitName("target")))
		if name then return name end
	end
	return LOOT or "Loot"
end

local function drawWindow()
	local list = readSlots()
	for i = 1, math.max(#list, #slots) do
		local d, r = list[i], lootRow(i)
		r.data = d
		if d then
			local cr, cg, cb = qualityColor(not d.coin and d.quality or nil)
			r.icon:Set(d.icon, not d.coin and d.count or nil, cr, cg, cb)
			r.name:SetText(d.name)
			r.name:SetTextColor(cr, cg, cb)
			local sub = d.locked and "Being rolled for" or d.quest and (ITEM_BIND_QUEST or "Quest Item") or ""
			r.sub:SetText(sub)
			r.name:SetPoint("LEFT", r.icon, "RIGHT", 9, sub ~= "" and 6 or 0)
			if d.locked then r.sub:SetTextColor(0.85, 0.35, 0.28) else r.sub:SetTextColor(1, 0.82, 0.3) end
			r.icon.tex:SetDesaturated(d.locked and true or false)
			r:SetAlpha(d.locked and 0.7 or 1)
			r:Show()
		else
			r:Hide()
		end
	end
	win.title:SetText(sourceName())
	win.all:SetShown(#list > 1)
	win:SetHeight(HEAD + 8 + #list * ROW + (#list > 1 and FOOT or 0))
	return #list
end

local function openWindow()
	if drawWindow() == 0 then return end
	if cfg().cursor and cursorX and not A.moving then
		-- the first row lands under the pointer
		win:ClearAllPoints()
		win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cursorX - 24, cursorY + HEAD + ROW / 2 + 4)
	else
		placeWin()
	end
	win:SetAlpha(1)
	win:Show()
end

local function rememberCursor()
	local s = UIParent:GetEffectiveScale()
	cursorX, cursorY = GetCursorPosition()
	cursorX, cursorY = cursorX / s, cursorY / s
end

local function closeWindow()
	isOpen, fakeLoot, lastSlot = false, nil, nil
	win:Hide()
end

-- Master looter: who gets it. Rare and better asks once more.
local function masterMenu()
	local slot = lastSlot
	if not (slot and MenuUtil and MenuUtil.CreateContextMenu) then return end
	local _, name, _, _, quality = GetLootSlotInfo(slot)
	MenuUtil.CreateContextMenu(win, function(_, root)
		root:CreateTitle("Give " .. (plain(name) or "item") .. " to")
		for i = 1, MAX_RAID_MEMBERS or 40 do
			local who = plain(GetMasterLootCandidate(slot, i))
			if who then
				local function give()
					-- the list can shift while the menu is open
					if plain(GetMasterLootCandidate(slot, i)) == who then GiveMasterLoot(slot, i)
					else A.Print("the loot list changed, pick again") end
				end
				if (plain(quality) or 0) >= 3 then
					root:CreateButton(who):CreateButton("Yes, give it to " .. who, give)
				else
					root:CreateButton(who, give)
				end
			end
		end
	end)
end

local function buildWindow()
	win = CreateFrame("Frame", "OxUILootWindow", UIParent)
	win:SetSize(WIN_W, 120)
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:EnableMouse(true)
	win:SetClampedToScreen(true)
	win:Hide()
	A.Panel(win, 0.97):SetAllPoints()
	A.Wrap(win, win, 18):SetFrameLevel(win:GetFrameLevel() + 6)

	local head = CreateFrame("Frame", nil, win)
	head:SetPoint("TOPLEFT")
	head:SetPoint("TOPRIGHT")
	head:SetHeight(HEAD)
	A.Parchment(head, "BOTTOM")
	win.title = text(head, 14, A.FONT_TITLE)
	win.title:SetPoint("LEFT", 10, 0)
	win.title:SetPoint("RIGHT", -28, 0)
	A.Ink(win.title)
	closeButton(head, function()
		if fakeLoot then closeWindow() else CloseLoot() end
	end, true):SetPoint("RIGHT", -6, 0)

	win.all = textButton(win, "Take all", WIN_W - 12, 20)
	win.all:SetPoint("BOTTOM", 0, 7)
	win.all:SetScript("OnClick", function()
		if fakeLoot then
			while fakeLoot and fakeLoot[1] do fakeTake(fakeLoot[1]) end
			return
		end
		for i = GetNumLootItems(), 1, -1 do
			if LootSlotHasItem(i) then lastSlot = i; LootSlot(i) end
		end
	end)

	placeWin = placer("loot", win, "CENTER", "CENTER", -300, 80)
	placeWin()
	A.RegisterMover({ key = "loot", label = "Loot window", target = win, place = placeWin,
		enabled = function() return cfg().window and not cfg().cursor end,
		onUnlock = function() placeWin(); win:Show() end,
		onLock = function() if not isOpen and not fakeLoot then win:Hide() end end })
end

local winEvents = {
	LOOT_OPENED = function(auto)
		if not cfg().window then return end
		if ghostLoot then
			ghostLoot()
			C_Timer.After(0, ghostLoot)
		end
		fakeLoot = nil
		isOpen = true
		rememberCursor()
		if plain(auto) and cfg().quietAuto then
			-- auto loot empties it by itself: only what stays behind gets a window
			C_Timer.After(0.7, function() if isOpen and not win:IsShown() then openWindow() end end)
		else
			openWindow()
		end
	end,
	LOOT_SLOT_CLEARED = function()
		if win:IsShown() and isOpen and drawWindow() == 0 then win:Hide() end
	end,
	LOOT_SLOT_CHANGED = function()
		if win:IsShown() and isOpen then drawWindow() end
	end,
	LOOT_CLOSED = function() if isOpen then closeWindow() end end,
	OPEN_MASTER_LOOT_LIST = function() if cfg().window then masterMenu() end end,
}

---------------------------------------------------------------------------
-- Roll cards
---------------------------------------------------------------------------
local CARD_W, LINE = 316, 16   -- wide enough for a first and a last name
local holder, placeRolls
local cards = {}      -- showing, oldest first
local pool = {}

local G = "Interface\\Buttons\\UI-GroupLoot-"
-- rank: what beats what. label and colors for the list.
local KIND = {
	need     = { rank = 1, label = NEED or "Need", icon = G .. "Dice-Up", color = { 0.45, 0.85, 0.40 } },
	off      = { rank = 2, label = "Off-spec", icon = G .. "Dice-Up", color = { 0.45, 0.72, 0.62 } },
	transmog = { rank = 3, label = "Transmog", icon = G .. "Coin-Up", color = { 0.85, 0.55, 0.85 } },
	greed    = { rank = 4, label = GREED or "Greed", icon = G .. "Coin-Up", color = { 1.00, 0.78, 0.30 } },
	de       = { rank = 5, label = "Disenchant", icon = G .. "DE-Up", color = { 0.70, 0.55, 0.95 } },
}
-- RollOnLoot's numbers
local CHOICES = {
	{ kind = "need", type = 1, can = "canNeed", reason = "reasonNeed" },
	{ kind = "greed", type = 2, can = "canGreed", reason = "reasonGreed" },
	{ kind = "transmog", type = 4, can = "canTransmog", optional = true },
	{ kind = "de", type = 3, can = "canDE", reason = "reasonDE", optional = true },
	{ kind = "pass", type = 0 },
}

local layoutCards, drawCard

-- The table of who rolled what: beside the card while the mouse is on it, so
-- nothing in the stack moves under the mouse; or always, inside the card.
local function tableInside() return cfg().rollList == "always" end

local SHOW_END = 5   -- seconds it opens by itself when a roll of yours is decided

-- One table at a time, they would overlap: the card under the mouse, else the
-- last one decided that you rolled on.
local function tableCard()
	local now, last = GetTime(), nil
	for _, c in ipairs(cards) do
		if not c.gone and c:IsMouseOver() then return c end
		local me = c.people.me
		if not c.gone and c.doneAt and c.winner and me and KIND[me.kind] and now - c.doneAt < SHOW_END
			and (not last or c.doneAt >= last.doneAt) then last = c end
	end
	return last
end

-- to the right of the card if there's room, else to the left
local function placeTable(c)
	local l = c.list
	l:ClearAllPoints()
	if tableInside() then l:SetAllPoints(c) return end
	local right = c:GetRight()
	if right and right + CARD_W + 20 > UIParent:GetWidth() then l:SetPoint("TOPRIGHT", c, "TOPLEFT", -12, 0)
	else l:SetPoint("TOPLEFT", c, "TOPRIGHT", 12, 0) end
	l:SetSize(CARD_W, l.height or 30)
end

local function dropCard(c)
	for i, x in ipairs(cards) do
		if x == c then table.remove(cards, i) break end
	end
	c:Hide()
	c.sim = nil
	pool[#pool + 1] = c
	layoutCards()
end

-- Out of sight once you have chosen. It stays in `cards` until the roll is surely
-- over: what is still said about it must not land on another card of the same item.
local function putAway(c)
	c.gone = true
	c:Hide()
	C_Timer.After(math.max(0, c.endTime - GetTime()) + 12, function() dropCard(c) end)
end

-- "Hide after": does this choice put the card away? kind is nil while only known
-- to be closed (time ran out, say); the chat line or the history tells soon after.
local function hidesAfter(kind)
	local after = cfg().rollHideAfter
	if after == "any" then return true end
	if after == "pass" then return kind == "pass" end
	if after == "greed" then return kind ~= nil and kind ~= "need" and kind ~= "off" end
	return false
end

local function cardLine(c, i)
	local l = c.lines[i]
	if l then return l end
	l = CreateFrame("Frame", nil, c.list)
	l:SetSize(CARD_W - 16, LINE)
	l.hl = wash(l, A.C.amber, 0.28, 0)
	l.icon = l:CreateTexture(nil, "ARTWORK")
	l.icon:SetSize(14, 14)
	l.icon:SetPoint("LEFT", 3, 0)
	l.name = text(l, 11)
	l.name:SetPoint("LEFT", 22, 0)
	l.name:SetWidth(174)
	l.kind = text(l, 11)
	l.kind:SetPoint("LEFT", 200, 0)
	l.roll = text(l, 12, nil, "RIGHT")
	l.roll:SetPoint("RIGHT", -5, 0)
	c.lines[i] = l
	return l
end

local function newCard()
	local c = table.remove(pool)
	if c then return c end
	c = CreateFrame("Frame", nil, holder)
	c:SetWidth(CARD_W)
	c:EnableMouse(true)
	c.lines, c.buttons = {}, {}
	A.Panel(c, 0.96):SetAllPoints()
	A.Wrap(c, c, 14)

	c.icon = iconBox(c, 34)
	c.icon:SetPoint("TOPLEFT", 8, -8)
	c.icon:EnableMouse(true)
	c.icon:SetScript("OnEnter", function(self)
		if not c.link then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		if c.sim or not c.open then GameTooltip:SetHyperlink(c.link:match("|H(.-)|h"))
		else GameTooltip:SetLootRollItem(c.id) end
		GameTooltip:Show()
	end)
	c.icon:SetScript("OnLeave", GameTooltip_Hide)
	c.icon:SetScript("OnMouseUp", function()
		if c.link and IsModifiedClick() then HandleModifiedItemClick(c.link) end
	end)

	c.name = text(c, 12)
	c.name:SetPoint("TOPLEFT", c.icon, "TOPRIGHT", 10, -2)
	c.name:SetPoint("RIGHT", -20, 0)
	c.status = text(c, 11)
	c.status:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -5)
	c.status:SetPoint("RIGHT", -8, 0)

	c.bar = CreateFrame("StatusBar", nil, c)
	c.bar:SetPoint("TOPLEFT", 8, -48)
	c.bar:SetPoint("TOPRIGHT", -8, -48)
	c.bar:SetHeight(4)
	c.bar:SetStatusBarTexture(A.BAR)
	c.bar:SetStatusBarColor(A.C.steel[1], A.C.steel[2], A.C.steel[3])
	c.bar:SetMinMaxValues(0, 1)
	local trough = c.bar:CreateTexture(nil, "BACKGROUND")
	trough:SetAllPoints()
	trough:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)

	for i, ch in ipairs(CHOICES) do
		local k = KIND[ch.kind]
		local b = textButton(c, k and k.label or PASS or "Pass", 60, 22)
		if k then b.label:SetTextColor(k.color[1], k.color[2], k.color[3]) end
		b:SetMotionScriptsWhileDisabled(true)
		b:SetScript("OnClick", function()
			c.clicked = ch.kind
			if c.sim then c.sim.choose(ch.kind) else RollOnLoot(c.id, ch.type) end
			drawCard(c)
		end)
		b:SetScript("OnEnter", function(self)
			if not self.why then return end
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:SetText(self.why, 1, 0.4, 0.3, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		c.buttons[i] = b
	end

	c.more = text(c, 10)
	c.more:SetWidth(CARD_W - 24)
	c.more:SetTextColor(0.70, 0.66, 0.58)

	c.list = CreateFrame("Frame", nil, c)
	c.list:EnableMouse(false)
	c.list:SetClampedToScreen(true)
	c.list.bg = A.Panel(c.list, 0.96)
	c.list.bg:SetAllPoints()
	c.list.edge = A.Wrap(c.list, c.list, 14)
	c.list.more = text(c.list, 10)
	c.list.more:SetTextColor(0.70, 0.66, 0.58)
	c.list:Hide()
	c.close = closeButton(c, function() dropCard(c) end)
	c.close:SetPoint("TOPRIGHT", -5, -5)

	c:SetScript("OnUpdate", function(self, elapsed)
		local now = GetTime()
		-- once you have chosen it steps back; under the mouse it is solid again
		local mine = self.people.me and self.people.me.kind
		local chosen = not self.open or (mine ~= nil and mine ~= "wait")
		local inside = tableInside()
		local open = not inside and self.listed > 0 and tableCard() == self
		if open and not self.list:IsShown() then placeTable(self) end
		self.list:SetShown(inside or open)
		local want = chosen and not open and not self:IsMouseOver() and A.Tune("loot.rollFade") / 100 or 1
		local step = elapsed * 4
		self.seen = self.seen < want and math.min(want, self.seen + step) or math.max(want, self.seen - step)
		if self.doneAt then
			if self:IsMouseOver() then self.expires = math.max(self.expires, now + 1.5) end
			self:SetAlpha(self.seen * math.max(0, math.min(1, (self.expires - now) / FADE)))
			if now >= self.expires then dropCard(self) end
			return
		end
		self:SetAlpha(self.seen)
		self.bar:SetValue(math.max(0, (self.endTime - now) / self.duration))
		-- the result never came (left the group, say): don't stay forever
		if now > self.endTime + 12 then
			self.open = false
			self.doneAt, self.expires = now, now + 2
			drawCard(self)
		end
	end)
	return c
end

local function better(a, b)
	if (a.winner or false) ~= (b.winner or false) then return a.winner and true or false end
	local ra, rb = KIND[a.kind].rank, KIND[b.kind].rank
	if ra ~= rb then return ra < rb end
	if (a.roll or 0) ~= (b.roll or 0) then return (a.roll or 0) > (b.roll or 0) end
	return a.name < b.name
end

-- How the roll stands, in one line: your number and the leader's once there
-- are numbers, until then (and if you're not in it) how many chose what.
local function summary(c, list, passed, waiting)
	local me, first = c.people.me, list[1]
	local roll = me and KIND[me.kind] and me.roll
	if roll and not c.doneAt and first.roll then
		if first == me then return "You lead with " .. roll end
		local by = first.kind ~= me.kind and KIND[first.kind].label:lower() .. " " or ""
		return "You " .. roll .. ", " .. first.name .. " leads with " .. by .. first.roll
	end
	local parts, n = {}, {}
	if roll and c.doneAt and not me.winner then parts[1] = "You rolled " .. roll end
	for _, p in ipairs(list) do n[p.kind] = (n[p.kind] or 0) + 1 end
	for _, k in ipairs({ "need", "off", "transmog", "greed", "de" }) do
		if n[k] then parts[#parts + 1] = n[k] .. " " .. KIND[k].label:lower() end
	end
	if passed > 0 then parts[#parts + 1] = passed .. " passed" end
	if waiting > 0 and not c.doneAt then parts[#parts + 1] = waiting .. " choosing" end
	return table.concat(parts, ", ")
end

function drawCard(c)
	local cr, cg, cb = qualityColor(c.quality)
	c.icon:Set(c.texture, c.count, cr, cg, cb)
	c.name:SetText(c.title)
	c.name:SetTextColor(cr, cg, cb)

	local list, passed, waiting, winner = {}, 0, 0, nil
	local mine = c.people.me and c.people.me.kind
	for _, p in pairs(c.people) do
		if p.winner then winner = p end
		if p.kind == "pass" then passed = passed + 1
		elseif KIND[p.kind] then list[#list + 1] = p
		else waiting = waiting + 1 end
	end
	if not c.history then
		-- chat only names those who chose; the rest of the group is still thinking
		waiting = math.max(0, (c.groupSize or 0) - #list - passed)
	end
	table.sort(list, better)
	c.winner, c.listed = winner, #list

	local y = c.doneAt and 50 or 58   -- no timer bar once it's over
	local choosing = c.open and (mine == nil or mine == "wait")
	local shown = {}
	for i, ch in ipairs(CHOICES) do
		local b = c.buttons[i]
		local can = not ch.can or c.info[ch.can]
		b.why = not can and ch.reason and _G["LOOT_ROLL_INELIGIBLE_REASON" .. tostring(c.info[ch.reason])] or nil
		b:SetEnabled(can and true or false)
		b:SetAlpha(can and 1 or 0.35)
		local e = c.clicked == ch.kind and A.C.amber or A.C.bronze
		b.edge:SetBackdropBorderColor(e[1], e[2], e[3], 1)
		b:SetShown(choosing and (can or not ch.optional) and true or false)
		if b:IsShown() then shown[#shown + 1] = b end
	end
	if choosing then
		local w = (CARD_W - 16 - (#shown - 1) * 5) / #shown
		for i, b in ipairs(shown) do
			b:SetWidth(w)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", 8 + (i - 1) * (w + 5), -y)
		end
		y = y + 28
	end

	-- the table: its lines go in the card, or in the panel beside it
	local inside = tableInside()
	local cardY = y
	if not inside then y = 8 end
	c.list.bg:SetShown(not inside)
	c.list.edge:SetShown(not inside)
	local max = A.Tune("loot.rollMax")
	for i = 1, math.max(#c.lines, math.min(#list, max)) do
		local p, l = list[i], cardLine(c, i)
		if p and i <= max then
			local k = KIND[p.kind]
			l:ClearAllPoints()
			l:SetPoint("TOPLEFT", c.list, "TOPLEFT", 8, -y)
			l.icon:SetTexture(k.icon)
			l.name:SetText(p.name)
			local r, g, b
			if p.class then r, g, b = A.ClassColor(p.class) end
			l.name:SetTextColor(r or A.C.text[1], g or A.C.text[2], b or A.C.text[3])
			l.kind:SetText(k.label)
			l.kind:SetTextColor(k.color[1], k.color[2], k.color[3])
			l.roll:SetText(p.roll or "...")
			-- in the lead (or the winner)
			local lead = i == 1 and (p.winner or p.roll ~= nil)
			l.hl:SetShown(lead and true or false)
			local rc = lead and A.C.amber or A.C.text
			l.roll:SetTextColor(rc[1], rc[2], rc[3])
			l:Show()
			y = y + LINE
		else
			l:Hide()
		end
	end

	local extra = #list > max and (#list - max) .. " more rolled" or nil
	c.list.more:SetShown(not inside and extra ~= nil)
	if inside then
		local notes = { extra }
		if passed > 0 then notes[#notes + 1] = passed .. " passed" end
		if waiting > 0 and not c.doneAt then notes[#notes + 1] = waiting .. " choosing" end
		c.more:SetText(table.concat(notes, ", "))
	else
		if extra then
			c.list.more:SetText(extra)
			c.list.more:ClearAllPoints()
			c.list.more:SetPoint("TOPLEFT", 12, -y - 2)
			y = y + 16
		end
		c.list.height = y + 6
		c.more:SetText(summary(c, list, passed, waiting))
		y = cardY
	end
	-- beside the card the line keeps its place even when empty: no jumping
	if not inside or c.more:GetText() ~= "" then
		c.more:ClearAllPoints()
		c.more:SetPoint("TOPLEFT", 12, -y - 2)
		y = y + 16
	end
	placeTable(c)

	if winner then
		c.status:SetText((winner.me and "You win" or (winner.name .. " wins")) .. (winner.roll and (" with " .. winner.roll) or ""))
		c.status:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	else
		c.status:SetText(c.allPassed and "Everyone passed" or c.doneAt and "Roll over"
			or c.info.bop and (ITEM_BIND_ON_PICKUP or "Binds when picked up") or "")
		c.status:SetTextColor(0.70, 0.66, 0.58)
	end
	c.bar:SetShown(not c.doneAt)
	c.close:SetShown(not c.open)   -- closing an open roll would hide the choice
	c:SetHeight(y + 6)
	-- not at the click: a bind confirmation may still be declined
	if not c.gone and not choosing and hidesAfter(mine ~= "wait" and mine or c.clicked) then putAway(c) end
	layoutCards()
end

function layoutCards()
	local y = 0
	for _, c in ipairs(cards) do
		if not c.gone then
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -y)
			y = y + c:GetHeight() + 10
		end
	end
end

local function finish(c)
	if c.doneAt then return end
	c.open = false
	c.doneAt = GetTime()
	c.expires = c.doneAt + cfg().rollTime
end

-- A roll begins. info: icon, title, count, quality, bop, can..., reason...
local function startRoll(id, seconds, link, info, sim)
	for _, x in ipairs(cards) do if x.id == id then return x end end
	local c = newCard()
	c.id, c.link, c.item, c.info, c.sim = id, link, itemID(link), info, sim
	c.texture, c.title, c.count, c.quality = info.icon, info.title, info.count, info.quality
	c.duration = math.max(1, seconds)
	c.endTime = GetTime() + c.duration
	c.people, c.open, c.gone = {}, true, nil
	c.groupSize = sim and sim.size or GetNumGroupMembers()
	c.clicked, c.history, c.doneAt, c.expires, c.allPassed = nil, nil, nil, nil, nil
	c.seen = 1
	c:SetAlpha(1)
	cards[#cards + 1] = c
	drawCard(c)
	c:Show()
	return c
end

-- The client has closed the choice: you rolled, or time ran out.
local function choiceClosed(id)
	for _, c in ipairs(cards) do
		if c.id == id and c.open then
			c.open = false
			drawCard(c)
		end
	end
end

---------------------------------------------------------------------------
-- Names. Characters here have a first and a last name; UnitName gives the last
-- one as a second value, other sources write "First Last" or "First-Last".
---------------------------------------------------------------------------
local function unitFullName(u)
	local first, last = UnitName(u)
	first, last = plain(first), plain(last)
	if first and last and last ~= "" then return first .. " " .. last end
	return first
end

-- The full name and class behind a name as some source wrote it. A first name
-- alone is completed from the group, unless two people there share it.
local function whoIs(raw, guid)
	local name = (raw or "?"):gsub("%-", " ", 1)
	local short = not name:find(" ", 1, true)
	local raid, found, class = IsInRaid(), nil, nil
	for i = 0, raid and GetNumGroupMembers() or 4 do
		local u = i == 0 and "player" or (raid and "raid" or "party") .. i
		local full = unitFullName(u)
		if full and not (raid and i > 0 and UnitIsUnit(u, "player")) then
			local cls = plain((select(2, UnitClass(u))))
			if full == name or (guid and guid == plain((UnitGUID(u)))) then return full, cls end
			if short and full:match("^%S+") == name then
				if found then return name end
				found, class = full, cls
			end
		end
	end
	return found or name, class
end

local function isMe(name)
	return name == nil or name == YOU or whoIs(name) == unitFullName("player")
end

---------------------------------------------------------------------------
-- Who rolled what, from the loot history
---------------------------------------------------------------------------
local STATE   -- Enum.EncounterLootDropRollState -> our kinds

local function historyKind(state)
	if not STATE then
		local S = Enum and Enum.EncounterLootDropRollState or {}
		STATE = { [S.NeedMainSpec or 0] = "need", [S.NeedOffSpec or 1] = "off", [S.Transmog or 2] = "transmog",
			[S.Greed or 3] = "greed", [S.NoRoll or 4] = "wait", [S.Pass or 5] = "pass" }
	end
	return STATE[state] or "wait"
end

-- key: which drop. A drop is tied to the first card with its item that has none yet.
local function onDrop(key, info, fromSim)
	local id = itemID(plain(info.itemHyperlink))
	if not id then return end
	local over = plain(info.allPassed) or plain(info.winner) ~= nil
	local c
	for _, x in ipairs(cards) do if x.history == key then c = x break end end
	if not c then
		for _, x in ipairs(cards) do
			if x.item == id and not x.history and not x.doneAt and (x.sim and true or false) == (fromSim or false) then c = x break end
		end
	end
	if not c then return end
	c.history = key
	local people = {}
	for i, r in ipairs(info.rollInfos or {}) do
		local me = plain(r.isSelf) and true or false
		local name, class = plain(r.playerName) or "?", nil
		if me and not fromSim then name = unitFullName("player") or name
		elseif not fromSim then name, class = whoIs(name, plain(r.playerGUID)) end
		people[me and "me" or i] = { name = name, class = plain(r.playerClass) or class, me = me,
			kind = historyKind(plain(r.state)), roll = plain(r.roll), winner = plain(r.isWinner) and true or nil }
		if plain(r.isWinner) then over = true end
	end
	c.people = people
	c.allPassed = plain(info.allPassed) and true or nil
	if over then finish(c) end
	drawCard(c)
end

local function readDrop(encounter, key)
	if not (C_LootHistory and C_LootHistory.GetSortedInfoForDrop) then return end
	local ok, info = pcall(C_LootHistory.GetSortedInfoForDrop, encounter, key)
	if ok and info then onDrop(encounter .. ":" .. key, info) end
end

-- the history may know a drop before its roll starts here
local function searchHistory(id)
	if not (C_LootHistory and C_LootHistory.GetAllEncounterInfos and C_LootHistory.GetSortedDropsForEncounter) then return end
	for _, e in ipairs(C_LootHistory.GetAllEncounterInfos() or {}) do
		for _, d in ipairs(C_LootHistory.GetSortedDropsForEncounter(e.encounterID) or {}) do
			if itemID(plain(d.itemHyperlink)) == id and not d.winner and not d.allPassed then
				readDrop(e.encounterID, d.lootListID)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Who rolled what, from chat (drops the history doesn't carry)
---------------------------------------------------------------------------
local function onRollChat(msg, sim)
	local e, link, n, name = read(ROLLS, msg)
	local id = e and itemID(link)
	if not id then return end
	local kind, what = e[2], e[3]
	local me = e.me or (what ~= "allpassed" and isMe(name))
	local class
	if name and not me then
		if sim then class = sim.classes[name] else name, class = whoIs(name) end
	end
	local key = me and "me" or name

	-- two of the same item: the first card this line still says something new for
	local c
	for _, x in ipairs(cards) do
		if x.item == id and not x.doneAt and x.sim == sim then
			local p = x.people[key]
			if what == "allpassed" or what == "won"
				or (what == "chose" and not p) or (what == "rolled" and not (p and p.roll)) then
				c = x
				break
			end
		end
	end
	if not c or c.history then return end

	if what == "allpassed" then
		c.allPassed = true
		finish(c)
	else
		local p = c.people[key]
		if not p then
			p = { name = me and (unitFullName("player") or YOU) or name, me = me }
			if me then p.class = select(2, UnitClass("player"))
			else p.class = class end
			c.people[key] = p
		end
		p.kind = kind or p.kind or "greed"
		p.roll = n or p.roll
		if what == "won" then
			p.winner = true
			finish(c)
		end
	end
	drawCard(c)
end

---------------------------------------------------------------------------
-- Real rolls
---------------------------------------------------------------------------
local handedBack   -- our card failed once: Blizzard's roll frames are back

local function realStart(id, ms)
	local icon, title, count, quality, bop, need, greed, de, rNeed, rGreed, rDE, _, transmog = GetLootRollItemInfo(id)
	local link = GetLootRollItemLink(id)
	log("START", id, ms, link, need, greed, de, transmog)
	if not title then return end
	startRoll(id, (ms or 60000) / 1000, link, { icon = icon, title = title, count = count, quality = quality, bop = bop,
		canNeed = need, canGreed = greed, canDE = de, canTransmog = transmog,
		reasonNeed = rNeed, reasonGreed = rGreed, reasonDE = rDE })
	-- not worth losing the card over
	local ok, err = pcall(searchHistory, itemID(link))
	if not ok then log("history failed:", err) end
end

local function takeRolls(on)
	if not UIParent then return end
	local m = on and "UnregisterEvent" or "RegisterEvent"
	UIParent[m](UIParent, "START_LOOT_ROLL")
end

local rollEvents
rollEvents = {
	START_LOOT_ROLL = function(id, ms)
		if not cfg().rolls or handedBack then return end
		local ok, err = pcall(realStart, id, ms)
		if not ok then
			-- never cost anybody a roll: Blizzard's frame takes over
			handedBack = true
			A.LogError("loot roll", err)
			A.Print("roll cards failed, Blizzard's are back (/ox, Bug grabber)")
			takeRolls(false)
			if GroupLootFrame_OpenNewFrame then GroupLootFrame_OpenNewFrame(id, ms) end
		end
	end,
	CANCEL_LOOT_ROLL = function(id) log("CANCEL", id); choiceClosed(id) end,
	LOOT_HISTORY_UPDATE_DROP = function(encounter, key)
		log("DROP", encounter, key)
		if cfg().rolls then readDrop(encounter, key) end
	end,
	CHAT_MSG_LOOT = function(msg)
		if plain(msg) == nil then log("CHAT", msg) return end
		onLootChat(msg)
		if #cards > 0 then
			log("CHAT", (msg:gsub("|", "||")))
			onRollChat(msg)
		end
	end,
	CHAT_MSG_MONEY = function(msg) if plain(msg) then onMoneyChat(msg) end end,
	-- after a reload in the middle of a roll
	PLAYER_ENTERING_WORLD = function()
		if not (cfg().rolls and C_Loot and C_Loot.GetActiveLootRollIDs) then return end
		for _, id in ipairs(C_Loot.GetActiveLootRollIDs() or {}) do
			local left = GetLootRollTimeLeft(id)
			if left and left > 0 then rollEvents.START_LOOT_ROLL(id, left) end
		end
	end,
}

local function buildRolls()
	holder = CreateFrame("Frame", "OxUILootRolls", UIParent)
	holder:SetSize(CARD_W, 130)
	holder:SetFrameStrata("HIGH")
	placeRolls = placer("lootrolls", holder, "TOPLEFT", "CENTER", 60, 260)
	placeRolls()
	A.RegisterMover({ key = "lootrolls", label = "Loot rolls", target = holder, place = placeRolls,
		enabled = function() return cfg().rolls end })
end

---------------------------------------------------------------------------
-- Trying it without a group
---------------------------------------------------------------------------
local T = {}
-- ids that exist in any version of this world, from grey to orange
T.LOOT = { { 2589, 3 }, { 14047, 5 }, { 13446, 2 }, { 12363, 1 }, { 1728, 1 } }
-- the feed's own list, with each kind of fire: quest item, rare, epic, legendary
T.FEED = { { 2589, 3 }, { 13446, 2 }, { 829, 1 }, { 11815, 1 }, { 1728, 1 }, { 19019, 1 } }
T.NAMES = { "Grimtok Ashfang", "Elunara Moonwhisper", "Borin Stonehelm", "Zulmara Vex", "Thessia Dawnbrook",
	"Mokgar Ironhide", "Fenwick Tully", "Isolde Harrowmere", "Rukh Palehoof", "Pella Brightwater", "Dorn Blackanvil",
	"Sylvie Marsh", "Krag Bonesnap", "Amberle Fairwind", "Tovin Oakes", "Nagrim Wolfheart", "Wren Holloway",
	"Osric Vane", "Grimtok Redtusk" }
T.CLASSES = { "WARRIOR", "PRIEST", "ROGUE", "MAGE", "HUNTER", "WARLOCK", "DRUID", "PALADIN", "SHAMAN" }

-- Load the items first, so the test shows names and icons; go anyway after 2 s.
function T.withItems(ids, fn)
	local left, done = #ids, false
	local function go()
		if done then return end
		done = true
		fn()
	end
	for _, id in ipairs(ids) do
		whenLoaded(id, function()
			left = left - 1
			if left == 0 then go() end
		end)
	end
	C_Timer.After(2, go)
end

function T.item(id)
	local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	local name, link, quality, _, _, _, _, _, _, icon = get(id)
	link = link or ("|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r")
	return { link = link, name = name or ("Item " .. id), quality = quality or 1, icon = icon or QUESTION }
end

-- a chat line as the game would write it
function T.line(key, ...)
	local fmt = _G[key]
	if type(fmt) ~= "string" then return end
	local ok, s = pcall(string.format, stripHistory(fmt), ...)
	return ok and s or nil
end

function T.loot(link, count)
	local s = count > 1 and T.line("LOOT_ITEM_SELF_MULTIPLE", link, count) or T.line("LOOT_ITEM_SELF", link)
	if s then onLootChat(s) end
end

function T.feed()
	local ids = {}
	for i, l in ipairs(T.FEED) do ids[i] = l[1] end
	T.withItems(ids, function()
		for i, l in ipairs(T.FEED) do
			C_Timer.After((i - 1) * 0.6, function() T.loot(T.item(l[1]).link, l[2]) end)
		end
		C_Timer.After(1, function()
			onMoneyChat(format(SILVER_AMOUNT or "%d Silver", 42) .. ", " .. format(COPPER_AMOUNT or "%d Copper", 17))
		end)
		-- a second helping adds up on the row that is there
		C_Timer.After(4, function() T.loot(T.item(T.FEED[1][1]).link, 2) end)
	end)
end

function fakeTake(d)
	for i, x in ipairs(fakeLoot) do
		if x == d then table.remove(fakeLoot, i) break end
	end
	if d.coin then onMoneyChat(d.name) else T.loot(d.link, d.count) end
	if drawWindow() == 0 then closeWindow() end
end

function T.window()
	if isOpen then return end
	local ids = {}
	for i, l in ipairs(T.LOOT) do ids[i] = l[1] end
	T.withItems(ids, function()
		if isOpen then return end   -- real loot came up meanwhile
		local list = { { coin = true, icon = COINS, name = format(SILVER_AMOUNT or "%d Silver", 12) } }
		for i, l in ipairs(T.LOOT) do
			local it = T.item(l[1])
			list[#list + 1] = { icon = it.icon, name = it.name, count = l[2], quality = it.quality, link = it.link,
				quest = i == 3, locked = i == #T.LOOT }
		end
		fakeLoot = list
		cursorX = nil   -- opened from a button or a command: the set spot, not the pointer
		openWindow()
	end)
end

-- One made-up roll. byHistory: told the way the loot history tells it;
-- otherwise as chat lines. Everyone picks at a random moment; you use the buttons.
function T.roll(itemId, size, seconds, byHistory)
	T.n = (T.n or 0) + 1
	local id = -T.n
	local it = T.item(itemId)
	local sim = { size = size, classes = {} }
	local people = { { playerName = unitFullName("player") or "You", playerClass = select(2, UnitClass("player")),
		isSelf = true, state = 4 } }
	for i = 1, size - 1 do
		local name, class = T.NAMES[i], T.CLASSES[(i - 1) % #T.CLASSES + 1]
		sim.classes[name] = class
		people[#people + 1] = { playerName = name, playerClass = class, isSelf = false, state = 4 }
	end
	local stateOf = { need = 0, greed = 3, pass = 5, transmog = 2, de = 3 }
	local info = { itemHyperlink = it.link, rollInfos = people }
	local over = false

	local function say(key, ...)
		local s = T.line(key, ...)
		if s then onRollChat(s, sim) end
	end
	local function push() if byHistory then onDrop("test" .. id, info, true) end end

	local function decide(p, kind)
		if over or p.state ~= 4 then return end
		p.state = stateOf[kind]
		if kind ~= "pass" then p.roll = math.random(1, 100) end
		if byHistory then push()
		else
			local K = kind == "need" and "NEED" or "GREED"
			if kind == "pass" then
				if p.isSelf then say("LOOT_ROLL_PASSED_SELF", it.link) else say("LOOT_ROLL_PASSED", p.playerName, it.link) end
			else
				if p.isSelf then say("LOOT_ROLL_" .. K .. "_SELF", it.link)
				else say("LOOT_ROLL_" .. K, p.playerName, it.link) end
				say("LOOT_ROLL_ROLLED_" .. K, p.roll, it.link, p.playerName)
			end
		end
		if p.isSelf then choiceClosed(id) end
		for _, x in ipairs(people) do if x.state == 4 then return end end
		-- everybody chose: best need, else best greed
		over = true
		C_Timer.After(1, function()
			local win
			for _, x in ipairs(people) do
				if x.roll and (not win or x.state < win.state or (x.state == win.state and x.roll > win.roll)) then win = x end
			end
			if win then win.isWinner = true; info.winner = win else info.allPassed = true end
			if byHistory then push()
			elseif not win then say("LOOT_ROLL_ALL_PASSED", it.link)
			elseif win.isSelf then say("LOOT_ROLL_YOU_WON", it.link)
			else say("LOOT_ROLL_WON", win.playerName, it.link) end
			if win and win.isSelf then T.loot(it.link, 1) end
		end)
	end

	sim.choose = function(kind) decide(people[1], kind) end
	startRoll(id, seconds, it.link, { icon = it.icon, title = it.name, count = 1, quality = it.quality, bop = true,
		canNeed = true, canGreed = true }, sim)
	push()
	for i = 2, #people do
		C_Timer.After(1 + math.random() * seconds * 0.6, function()
			local r = math.random()
			decide(people[i], r < 0.3 and "need" or r < 0.75 and "greed" or "pass")
		end)
	end
	-- you didn't pick anything in time: that's a pass, as in the game
	C_Timer.After(seconds, function() decide(people[1], "pass") end)
end

function T.rolls()
	T.withItems({ 1728, 12940 }, function()
		T.roll(1728, 5, 25, true)
		T.roll(12940, 20, 30, false)
	end)
end

function A.LootTest(what)
	if what == "window" then
		if not cfg().window then A.Print("the loot window is off") return end
		T.window()
	elseif what == "feed" then
		if not cfg().feed then A.Print("the loot feed is off") return end
		T.feed()
	elseif what == "rolls" then
		if not cfg().rolls then A.Print("the roll cards are off") return end
		T.rolls()
	end
end

---------------------------------------------------------------------------
-- Settings and start
---------------------------------------------------------------------------
-- a switch was flipped
function A.LootRefresh()
	if not win then return end
	if not cfg().feed then wipe(entries) end
	drawFeed()
	if not cfg().window and win:IsShown() and not isOpen then closeWindow() end
	if ghostLoot and not LootFrame:IsShown() then
		ghostLoot()
		LootFrame[cfg().window and "UnregisterEvent" or "RegisterEvent"](LootFrame, "OPEN_MASTER_LOOT_LIST")
	end
	takeRolls(cfg().rolls and not handedBack)
	for _, c in ipairs(cards) do drawCard(c) end
end

local P = "Loot"
A.Tunable(P, "loot.feedMax", "Rows in the loot feed", 8, 3, 15, 1, { live = function()
	sizeFeed()
	while #entries > A.Tune("loot.feedMax") do table.remove(entries, 1) end
	if feed then drawFeed() end
end })
A.Tunable(P, "loot.rollFade", "Roll card opacity after you choose", 40, 10, 100, 5, { fmt = A.PCT, live = function() end })
A.Tunable(P, "loot.rollMax", "Players listed per roll", 8, 3, 20, 1, { live = function()
	for _, c in ipairs(cards) do drawCard(c) end
end })

A.Module("loot", function()
	-- "x5" before the single form: that one would match both
	MINE = reader({ { "LOOT_ITEM_SELF_MULTIPLE" }, { "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }, { "LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE" },
		{ "LOOT_ITEM_SELF" }, { "LOOT_ITEM_PUSHED_SELF" }, { "LOOT_ITEM_BONUS_ROLL_SELF" } })
	-- your own lines before everyone's ("You won" also reads as "%s won")
	ROLLS = reader({
		{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED", "need", "won", me = true },
		{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED_OFF_SPEC", "off", "won", me = true },
		{ "LOOT_ROLL_YOU_WON_NO_SPAM_GREED", "greed", "won", me = true },
		{ "LOOT_ROLL_YOU_WON_NO_SPAM_TRANSMOG", "transmog", "won", me = true },
		{ "LOOT_ROLL_WON_NO_SPAM_NEED", "need", "won" },
		{ "LOOT_ROLL_WON_NO_SPAM_NEED_OFF_SPEC", "off", "won" },
		{ "LOOT_ROLL_WON_NO_SPAM_GREED", "greed", "won" },
		{ "LOOT_ROLL_WON_NO_SPAM_TRANSMOGRIFICATION", "transmog", "won" },
		{ "LOOT_ROLL_ALL_PASSED", nil, "allpassed" },
		{ "LOOT_ROLL_NEED_SELF_OFF_SPEC", "off", "chose", me = true },
		{ "LOOT_ROLL_NEED_SELF", "need", "chose", me = true },
		{ "LOOT_ROLL_GREED_SELF", "greed", "chose", me = true },
		{ "LOOT_ROLL_PASSED_SELF_AUTO", "pass", "chose", me = true },
		{ "LOOT_ROLL_PASSED_SELF", "pass", "chose", me = true },
		{ "LOOT_ROLL_NEED", "need", "chose" },
		{ "LOOT_ROLL_GREED", "greed", "chose" },
		{ "LOOT_ROLL_PASSED_AUTO", "pass", "chose" },
		{ "LOOT_ROLL_PASSED", "pass", "chose" },
		{ "LOOT_ROLL_ROLLED_NEED", "need", "rolled" },
		{ "LOOT_ROLL_ROLLED_GREED", "greed", "rolled" },
		{ "LOOT_ROLL_ROLLED_TRANSMOG", "transmog", "rolled" },
		{ "LOOT_ROLL_YOU_WON", nil, "won", me = true },
		{ "LOOT_ROLL_WON", nil, "won" },
	})

	buildFeed()
	buildWindow()
	buildRolls()

	ghostLoot = ghost(LootFrame, function() return cfg().window end, true)
	if LootFrame then
		-- its list hangs off the Blizzard button that was clicked; ours opens instead
		hooksecurefunc(LootFrame, "RegisterEvent", function(f, e)
			if e == "OPEN_MASTER_LOOT_LIST" and cfg().window then f:UnregisterEvent(e) end
		end)
		if cfg().window then LootFrame:UnregisterEvent("OPEN_MASTER_LOOT_LIST") end
	end
	takeRolls(cfg().rolls)
	-- should one open some other way, it stays out of sight
	for i = 1, 4 do ghost(_G["GroupLootFrame" .. i], function() return cfg().rolls and not handedBack end) end

	local ev = CreateFrame("Frame")
	for _, set in ipairs({ winEvents, rollEvents }) do
		for e in pairs(set) do pcall(ev.RegisterEvent, ev, e) end
	end
	ev:SetScript("OnEvent", function(_, e, ...) (winEvents[e] or rollEvents[e])(...) end)
end)
