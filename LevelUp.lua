-- OxUI Level Up: Blizzard's "You've Reached Level N" toast is replaced by an
-- iron-framed banner that also lists what the level gave you:
--   +23 Health   +20 Mana   +1 Strength   (in columns, and talent points)
-- and the spells you can now train, from the Upcoming part.
-- Health/mana and talent points come from PLAYER_LEVEL_UP; the attribute gains
-- are measured (base stats before vs. after), since the event's stat arguments
-- are laid out differently between client flavors.
-- The settings have a Preview button.

local _, A = ...

local banner, title, level, stats, extra, spells
local base = {}           -- base attributes at the last snapshot
local suppressUntil = 0   -- Blizzard level toasts shown before this time are skipped

local STAT_NAMES = { "Strength", "Agility", "Stamina", "Intellect", "Spirit" }

local function plain(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return tonumber(v)
end

local function readBase()
	local t = {}
	for i = 1, 5 do
		local ok, stat, _, pos, neg = pcall(UnitStat, "player", i)
		stat, pos, neg = ok and plain(stat), plain(pos) or 0, plain(neg) or 0
		t[i] = stat and (stat - pos - neg) or nil
	end
	return t
end

-- a gain: amount and what it's for, laid out in the banner's grid
local function chip(n, label)
	return { n = BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n), label = label }
end

-- Gains grid: up to three columns; in each cell the "+N" is right-aligned and
-- the name left-aligned, so the columns line up. A short last row is centered.
local COLS, CELL_W, NUM_W, ROW_H = 3, 140, 44, 18
local cells = {}
local ICON, ICON_GAP, MAX_ICONS = 28, 6, 12

---------------------------------------------------------------------------
-- The banner
---------------------------------------------------------------------------
local function place()
	local p = A.db.pos.levelup
	banner:ClearAllPoints()
	if p then banner:SetPoint(p[1], UIParent, p[3], p[4], p[5])
	else banner:SetPoint("TOP", UIParent, "TOP", 0, -150) end
end

local function build()
	banner = CreateFrame("Frame", "OxUILevelUp", UIParent)
	banner:SetSize(460, 132)
	banner:SetScale(A.Tune("lu.scale") / 100)
	place()
	banner:SetFrameStrata("HIGH")
	banner:Hide()

	local panel = A.Panel(banner, 0.96)
	panel:SetAllPoints()
	local frame = A.Wrap(banner, banner, 22)
	A.Crest(frame, 120)
	frame:SetFrameLevel(banner:GetFrameLevel() + 2)

	-- aged-paper header strip carrying "You've Reached"
	local strip = CreateFrame("Frame", nil, banner)
	strip:SetPoint("TOPLEFT", 4, -4)
	strip:SetPoint("TOPRIGHT", -4, -4)
	strip:SetHeight(24)
	A.Parchment(strip, "BOTTOM")
	title = strip:CreateFontString(nil, "OVERLAY")
	title:SetFont(A.FONT_TITLE, A.FS(15), "")
	title:SetPoint("CENTER", 0, 1)
	title:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	title:SetShadowColor(0, 0, 0, 0.9)
	title:SetShadowOffset(1, -1)

	level = banner:CreateFontString(nil, "OVERLAY")
	level:SetFont(A.FONT_TITLE, A.FS(38), "")
	level:SetPoint("TOP", strip, "BOTTOM", 0, -6)
	if A.DarkStrips() then level:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
	else level:SetTextColor(1, 0.84, 0.36) end
	level:SetShadowColor(0, 0, 0, 1)
	level:SetShadowOffset(2, -2)

	-- forged rules flanking the level number
	for _, side in ipairs({ "LEFT", "RIGHT" }) do
		local r = banner:CreateTexture(nil, "ARTWORK")
		r:SetHeight(2)
		r:SetWidth(90)
		r:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.8)
		if side == "LEFT" then
			r:SetPoint("RIGHT", level, "LEFT", -16, -2)
			r:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 1))
		else
			r:SetPoint("LEFT", level, "RIGHT", 16, -2)
			r:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 0))
		end
		local gem = banner:CreateTexture(nil, "OVERLAY")
		gem:SetSize(7, 7)
		gem:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
		gem:SetRotation(math.rad(45))
		gem:SetPoint("CENTER", r, side == "LEFT" and "RIGHT" or "LEFT", side == "LEFT" and 6 or -6, 0)
	end

	-- the gains
	local rule = banner:CreateTexture(nil, "ARTWORK")
	rule:SetHeight(1)
	rule:SetPoint("TOPLEFT", level, "BOTTOMLEFT", -110, -6)
	rule:SetPoint("TOPRIGHT", level, "BOTTOMRIGHT", 110, -6)
	rule:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.35)

	-- holder for the gains grid, right under the rule
	stats = CreateFrame("Frame", nil, banner)
	stats:SetPoint("TOP", rule, "BOTTOM", 0, -8)
	stats:SetSize(COLS * CELL_W, ROW_H)
	for i = 1, 9 do
		local c = CreateFrame("Frame", nil, stats)
		c:SetSize(CELL_W, ROW_H)
		local function fs(justify)
			local f = c:CreateFontString(nil, "OVERLAY")
			f:SetFont(A.FONT_BODY, A.FS(13), "")
			f:SetJustifyH(justify)
			f:SetShadowColor(0, 0, 0, 1)
			f:SetShadowOffset(1, -1)
			return f
		end
		c.num = fs("RIGHT")
		c.num:SetPoint("LEFT", 0, 0)
		c.num:SetWidth(NUM_W)
		c.num:SetTextColor(A.C.amber[1], A.C.amber[2], A.C.amber[3])
		c.label = fs("LEFT")
		c.label:SetPoint("LEFT", c.num, "RIGHT", 6, 0)
		c.label:SetPoint("RIGHT", 0, 0)
		c.label:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		c:Hide()
		cells[i] = c
	end

	extra = banner:CreateFontString(nil, "OVERLAY")
	extra:SetFont(A.FONT_BODY, A.FS(12), "")
	extra:SetPoint("TOP", stats, "BOTTOM", 0, -6)
	extra:SetTextColor(0.45, 0.85, 0.55)
	extra:SetShadowColor(0, 0, 0, 1)
	extra:SetShadowOffset(1, -1)

	-- spells to train: a caption over a row of icons
	spells = CreateFrame("Frame", nil, banner)
	spells:SetSize(COLS * CELL_W, 48)
	spells.text = spells:CreateFontString(nil, "OVERLAY")
	spells.text:SetFont(A.FONT_BODY, A.FS(12), "")
	spells.text:SetPoint("TOP")
	spells.text:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
	spells.text:SetShadowColor(0, 0, 0, 1)
	spells.text:SetShadowOffset(1, -1)
	spells.icons = {}
	for i = 1, MAX_ICONS do
		local b = CreateFrame("Frame", nil, spells)
		b:SetSize(ICON, ICON)
		local edge = b:CreateTexture(nil, "BACKGROUND")
		edge:SetPoint("TOPLEFT", -1, 1)
		edge:SetPoint("BOTTOMRIGHT", 1, -1)
		edge:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 1)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints()
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM", 0, -4)
			GameTooltip:SetSpellByID(self.id)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		b:SetScript("OnHide", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
		b:SetScript("OnMouseDown", function() A.FadeOut(banner, 0.2) end)
		spells.icons[i] = b
	end
	spells:Hide()

	-- click to dismiss
	banner:EnableMouse(true)
	banner:SetScript("OnMouseDown", function() A.FadeOut(banner, 0.2) end)
end

local function showSpells(list, cost)
	local n = list and #list or 0
	spells:SetShown(n > 0)
	if n == 0 then return end
	spells.text:SetText(format("%d %s to train%s", n, n == 1 and "spell" or "spells",
		cost > 0 and ("   " .. C_CurrencyInfo.GetCoinTextureString(cost, 12)) or ""))
	local shown = math.min(n, MAX_ICONS)
	for i, b in ipairs(spells.icons) do
		local e = list[i]
		b:SetShown(i <= shown)
		if i <= shown then
			b.id = e.id
			b.icon:SetTexture(e.icon)
			b:ClearAllPoints()
			b:SetPoint("TOP", spells, "TOP", (i - (shown + 1) / 2) * (ICON + ICON_GAP), -20)
		end
	end
end

local hideTimer
-- stays while the mouse is on it
local hideAfter
function hideAfter(seconds)
	if hideTimer then hideTimer:Cancel() end
	hideTimer = C_Timer.NewTimer(seconds, function()
		if banner:IsMouseOver() then hideAfter(1) else A.FadeOut(banner, 0.6) end
	end)
end

local function show(lvl, gains, talents, list, cost)
	title:SetText("You've Reached")
	level:SetText("Level " .. lvl)
	local n = math.min(#gains, #cells)
	local cols = math.min(COLS, math.max(1, n))
	local rows = math.ceil(n / cols)
	for i, c in ipairs(cells) do
		local g = gains[i]
		if g and i <= n then
			local r, col = math.floor((i - 1) / cols), (i - 1) % cols
			local inRow = (r == rows - 1) and (n - r * cols) or cols
			local x = (col - (inRow - 1) / 2) * CELL_W
			c:ClearAllPoints()
			c:SetPoint("TOP", stats, "TOP", x, -r * ROW_H)
			c.num:SetText("+" .. g.n)
			c.label:SetText(g.label)
			c:Show()
		else
			c:Hide()
		end
	end
	stats:SetHeight(math.max(1, rows * ROW_H))
	if talents and talents > 0 then
		extra:SetText(format("+%d talent point%s to spend", talents, talents > 1 and "s" or ""))
	else
		extra:SetText("")
	end
	-- header 28 + level ~46 + rule gap 14, then the grid and the talent line
	local h = 98
	if n > 0 then h = h + rows * ROW_H + 2 end
	local hasExtra = talents and talents > 0
	if hasExtra then h = h + 18 end
	showSpells(list, cost)
	if spells:IsShown() then
		spells:ClearAllPoints()
		spells:SetPoint("TOP", hasExtra and extra or stats, "BOTTOM", 0, -8)
		h = h + 60
	end
	banner:SetHeight(h)
	banner:SetAlpha(0)
	A.FadeIn(banner, 0.35)
	hideAfter(A.Tune("lu.time"))
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local function onLevelUp(lvl, hp, power, talents)
	lvl, hp, power, talents = plain(lvl), plain(hp), plain(power), plain(talents)
	suppressUntil = GetTime() + 4
	-- Blizzard's toast may have come up before this handler ran
	local m = EventToastManagerFrame
	if m and m:IsShown() and m.currentDisplayingToast and m.currentDisplayingToast.OnAnimatedOut then
		m.currentDisplayingToast:OnAnimatedOut()
	end
	-- base stats settle a moment after the event
	C_Timer.After(0.6, function()
		local gains = {}
		if hp and hp > 0 then gains[#gains + 1] = chip(hp, "Health") end
		if power and power > 0 then
			-- always mana, also when you level as a cat or bear
			gains[#gains + 1] = chip(power, MANA or "Mana")
		end
		local now = readBase()
		for i = 1, 5 do
			if now[i] and base[i] and now[i] > base[i] then
				gains[#gains + 1] = chip(now[i] - base[i], STAT_NAMES[i])
			end
		end
		base = now
		lvl = lvl or UnitLevel("player")
		local list, cost
		if A.UpcomingAt then list, cost = A.UpcomingAt(lvl) end
		show(lvl, gains, talents, list, cost)
	end)
end

-- Skip Blizzard's level toast (only right after a level-up, so other toasts stay).
local function hookToasts()
	local m = EventToastManagerFrame
	if not m or m.oxHooked then return end
	m.oxHooked = true
	hooksecurefunc(m, "Show", function(self)
		if GetTime() > suppressUntil then return end
		local toast = self.currentDisplayingToast
		if toast and toast.OnAnimatedOut then
			toast:OnAnimatedOut()
		else
			self:Hide()
		end
	end)
end

function A.PreviewLevelUp()
	local lvl = UnitLevel("player")
	-- the spells of the next level that has any
	local list, cost
	for l = lvl + 1, 60 do
		if A.UpcomingAt then list, cost = A.UpcomingAt(l) end
		if not list or #list > 0 then break end
	end
	show(lvl, { chip(23, "Health"), chip(20, "Mana"), chip(1, "Strength"), chip(1, "Stamina") }, lvl >= 10 and 1 or 0,
		list, cost)
end

A.Tunable("Level-up banner", "lu.scale", "Size", 100, 60, 150, 5, { fmt = A.PCT,
	live = function(v) if banner then banner:SetScale(v / 100) end end })
A.Tunable("Level-up banner", "lu.time", "Shown for", 7, 3, 20, 1, { fmt = function(v) return v .. " s" end, live = function() end })

A.Module("levelup", function()
	build()
	A.RegisterMover({ key = "levelup", label = "Level-up banner", target = banner, place = place,
		onUnlock = function()
			A.PreviewLevelUp()
			if hideTimer then hideTimer:Cancel(); hideTimer = nil end   -- up until the frames are locked
		end,
		onLock = function() banner:Hide() end })
	hookToasts()
	-- the older level-up banner, on clients that still have it
	if LevelUpDisplay then
		LevelUpDisplay:UnregisterAllEvents()
		A.Retire(LevelUpDisplay)
	end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("PLAYER_LEVEL_UP")
	ev:SetScript("OnEvent", function(_, e, ...)
		if e == "PLAYER_LEVEL_UP" then
			onLevelUp(...)
		else
			hookToasts()
			base = readBase()
		end
	end)
end)
