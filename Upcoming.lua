-- OxUI Upcoming: one more tab in the spell book (P) with the spells still
-- ahead of you, by level: new ones and higher ranks.
--
-- Sources, best first: what your trainers listed (level and price, kept per
-- character), the bundled trainer lists (UpcomingData.lua), and the client's
-- own spell book.
--
-- The spell book casts spells, so nothing of Blizzard's is changed: the tab is
-- our own button beside theirs, the pages our own frame laid over theirs.

local _, A = ...

local VIEW_W, VIEW_H = 448, 520          -- Blizzard's page columns
local VIEW1_X, VIEW2_X, VIEW_Y = 85, -50, -45
local HEAD_H, ROW_H, COLS = 44, 54, 2

local book, tab, cover, panel            -- cover: over Blizzard's selected tab
local page, pages = 1, {}
local requested = {}

---------------------------------------------------------------------------
-- What's ahead
---------------------------------------------------------------------------
local function rankOf(text) return tonumber((text or ""):match("%d+")) end

local function saved()
	A.char.training = A.char.training or {}
	return A.char.training
end

-- name -> highest rank in the spell book; ids of its not-yet-learned entries
local function readBook()
	local known, future = {}, {}
	local bank = Enum.SpellBookSpellBank.Player
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		for i = 1, info and info.numSpellBookItems or 0 do
			local slot = info.itemIndexOffset + i
			local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
			local id = item and (item.spellID or item.actionID)
			if item and item.itemType == Enum.SpellBookItemType.FutureSpell then
				if id and not info.offSpecID then
					future[id] = C_SpellBook.GetSpellBookItemLevelLearned(slot, bank) or 0
				end
			elseif item and item.itemType == Enum.SpellBookItemType.Spell and item.name then
				local sub = item.subName
				if (not sub or sub == "") and id then sub = C_Spell.GetSpellSubtext(id) end
				if (not sub or sub == "") and id and not requested[id] then
					requested[id] = true
					C_Spell.RequestLoadSpellData(id)
				end
				known[item.name] = math.max(known[item.name] or 0, rankOf(sub) or 0)
			end
		end
	end
	return known, future
end

-- sorted list of { id, name, rank, sub, icon, level, cost, upgrade }
local function collect()
	local known, future = readBook()
	local byID = {}
	local function add(id, level, cost, talent)
		if type(id) ~= "number" or type(level) ~= "number" then return end
		local e = byID[id]
		if e then   -- listed by a trainer: the bundled list still knows the talent it needs
			e.cost, e.talent = e.cost or cost, e.talent or talent
			return
		end
		byID[id] = { id = id, level = level, cost = cost, talent = talent }
	end
	for id, t in pairs(saved()) do add(id, t.level, t.cost) end
	local _, class = UnitClass("player")
	local _, _, race = UnitRace("player")
	local side = UnitFactionGroup("player")
	for level, list in pairs(A.TRAINER_SPELLS[class] or {}) do
		for _, t in ipairs(list) do
			if (not t.race or t.race == race) and (not t.side or t.side == side) then
				add(t[1], level, t[2], t.talent)
			end
		end
	end
	for id, level in pairs(future) do add(id, level) end

	local all = {}
	for id, e in pairs(byID) do
		local info = C_Spell.GetSpellInfo(id)
		if info and info.name then
			e.name, e.icon = info.name, info.iconID
			e.sub = C_Spell.GetSpellSubtext(id) or ""
			e.rank = rankOf(e.sub)
			if e.sub == "" and not requested[id] then
				requested[id] = true
				C_Spell.RequestLoadSpellData(id)   -- SPELL_TEXT_UPDATE follows
			end
			all[#all + 1] = e
		elseif not requested[id] then
			requested[id] = true
			C_Spell.RequestLoadSpellData(id)
		end
	end
	table.sort(all, function(a, b)
		if a.level ~= b.level then return a.level < b.level end
		if a.name ~= b.name then return a.name < b.name end
		if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) < (b.rank or 0) end
		return a.id < b.id
	end)

	local function hasTalent(id)
		local info = C_Spell.GetSpellInfo(id)
		return C_SpellBook.IsSpellKnown(id) or (info and known[info.name] ~= nil)
	end
	local out, seen = {}, {}
	for _, e in ipairs(all) do
		local have = known[e.name]
		local key = e.name .. "|" .. (e.rank or e.sub)
		local skip = seen[key] or C_SpellBook.IsSpellKnown(e.id)
			or (have and (e.rank or 0) <= have)
			or (e.talent and not hasTalent(e.talent))
		if not skip then
			seen[key] = true
			e.upgrade = have ~= nil or (e.rank or 1) > 1
			out[#out + 1] = e
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Trainers: remember level and price of what they list
---------------------------------------------------------------------------
local function readTrainer()
	local kind = C_Trainer and C_Trainer.GetTrainerType and C_Trainer.GetTrainerType()
	if kind and kind ~= 0 then return end   -- professions and pets
	if IsTradeskillTrainer and IsTradeskillTrainer() then return end
	local list = saved()
	for i = 1, GetNumTrainerServices() or 0 do
		local _, state, _, level = GetTrainerServiceInfo(i)
		if (state == "available" or state == "unavailable") and level and level > 0 then
			local tip = C_TooltipInfo.GetTrainerService(i)
			if tip and tip.id and tip.type == Enum.TooltipDataType.Spell then
				local cost = GetTrainerServiceCost(i)
				list[tip.id] = { level = level, cost = cost and cost > 0 and cost or nil }
			end
		end
	end
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local heads, rows = {}, {}

local function ink(fs, alpha)
	local c = SPELLBOOK_FONT_COLOR
	if c then fs:SetTextColor(c.r, c.g, c.b, alpha or 1) else fs:SetTextColor(0.2, 0.1, 0.03, alpha or 1) end
end

local function text(parent, font, alpha)
	local fs = parent:CreateFontString(nil, "ARTWORK", font)
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false)
	ink(fs, alpha)
	return fs
end

-- amount with coin icons
local function coins(copper) return C_CurrencyInfo.GetCoinTextureString(copper, 13) end

local function newHead()
	local h = CreateFrame("Frame", nil, panel)
	h:SetSize(VIEW_W, HEAD_H)
	h.text = text(h, "SystemFont_Huge2")
	h.text:SetPoint("BOTTOMLEFT", 0, 14)
	h.total = text(h, "SystemFont_Med1")
	h.total:SetPoint("BOTTOMRIGHT", -44, 16)
	local line = h:CreateTexture(nil, "ARTWORK")
	line:SetAtlas("spellbook-divider")
	line:SetHeight(11)
	line:SetPoint("BOTTOMLEFT", -24, 2)
	line:SetPoint("BOTTOMRIGHT", -40, 2)
	return h
end

local function newRow()
	local r = CreateFrame("Button", nil, panel)
	r:SetSize(VIEW_W / COLS - 12, ROW_H - 6)
	local icon = r:CreateTexture(nil, "ARTWORK")
	icon:SetSize(36, 36)
	icon:SetPoint("LEFT", 2, 0)
	icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.icon = icon
	local border = r:CreateTexture(nil, "OVERLAY")
	border:SetAtlas("spellbook-item-iconframe")
	border:SetPoint("TOPLEFT", icon, -13, 3)
	border:SetPoint("BOTTOMRIGHT", icon, 3, -9)
	r.name = text(r, "SystemFont_Large")
	r.name:SetPoint("BOTTOMLEFT", icon, "RIGHT", 10, 1)
	r.name:SetPoint("RIGHT")
	r.sub = text(r, "SystemFont_Med1", 0.75)
	r.sub:SetPoint("TOPLEFT", icon, "RIGHT", 10, -2)
	r.cost = text(r, "SystemFont_Med1")
	r.cost:SetPoint("LEFT", r.sub, "RIGHT", 10, 0)
	r:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetSpellByID(self.e.id)
		if self.e.cost then
			GameTooltip:AddDoubleLine("Training cost", coins(self.e.cost), 1, 0.82, 0, 1, 1, 1)
		end
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	r:SetScript("OnClick", function(self)
		if IsModifiedClick("CHATLINK") then
			local link = C_Spell.GetSpellLink(self.e.id)
			if link then
				if ChatFrameUtil and ChatFrameUtil.InsertLink then ChatFrameUtil.InsertLink(link)
				elseif ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
			end
		end
	end)
	return r
end

local function perPage() return book.isMinimized and 1 or 2 end

-- pages[p] = list of { head = text } / { e = entry }, each with view, x and y
local function layout(list)
	wipe(pages)
	local level, views = UnitLevel("player"), perPage()
	local view, y, col = 1, 0, 0
	local function put(item, x)
		local p = math.ceil(view / views)
		pages[p] = pages[p] or {}
		item.view, item.x, item.y = (view - 1) % views + 1, x, y
		table.insert(pages[p], item)
	end
	local function newLine()
		if col > 0 then y, col = y + ROW_H, 0 end
	end
	local group, head
	for _, e in ipairs(list) do
		local g = e.level <= level and 0 or e.level
		if g ~= group then
			newLine()
			if y > 0 then y = y + 8 end
			if y + HEAD_H + ROW_H > VIEW_H then view, y = view + 1, 0 end
			group = g
			head = { head = g == 0 and "Ready to learn" or ("Level " .. g), total = 0 }
			put(head, 0)
			y = y + HEAD_H
		elseif col == 0 and y + ROW_H > VIEW_H then
			view, y = view + 1, 0
		end
		head.total = head.total + (e.cost or 0)
		put({ e = e }, col * VIEW_W / COLS)
		col = col + 1
		if col == COLS then newLine() end
	end
end

local function draw()
	page = math.max(1, math.min(page, #pages))
	for _, h in ipairs(heads) do h:Hide() end
	for _, r in ipairs(rows) do r:Hide() end
	local nh, nr = 0, 0
	for _, item in ipairs(pages[page] or {}) do
		local f
		if item.head then
			nh = nh + 1
			f = heads[nh] or newHead()
			heads[nh] = f
			f.text:SetText(item.head)
			f.total:SetText(A.db.upcoming.total and item.total > 0 and coins(item.total) or "")
		else
			nr = nr + 1
			f = rows[nr] or newRow()
			rows[nr] = f
			local e = item.e
			f.e = e
			f.icon:SetTexture(e.icon)
			f.name:SetText(e.name)
			local what = e.upgrade and (e.sub ~= "" and e.sub or "Higher rank") or "New"
			f.sub:SetText(what)
			f.cost:SetText(e.cost and A.db.upcoming.price and coins(e.cost) or "")
		end
		f:ClearAllPoints()
		if item.view == 1 then
			f:SetPoint("TOPLEFT", panel, "TOPLEFT", VIEW1_X + item.x, VIEW_Y - item.y)
		else
			f:SetPoint("TOPLEFT", panel, "TOPRIGHT", VIEW2_X - VIEW_W + item.x, VIEW_Y - item.y)
		end
		f:Show()
	end
	panel.empty:SetShown(#pages == 0)
	panel.count:SetShown(#pages > 1)
	panel.prev:SetShown(#pages > 1)
	panel.next:SetShown(#pages > 1)
	panel.count:SetText(("Page %d / %d"):format(page, #pages))
	panel.prev:SetEnabled(page > 1)
	panel.next:SetEnabled(page < #pages)
end

-- what the settings leave in
local function filter(list)
	local o, out = A.db.upcoming, {}
	local top = o.ahead > 0 and UnitLevel("player") + o.ahead or math.huge
	for _, e in ipairs(list) do
		if e.level <= top and (o.show == "all" or (o.show == "ranks") == e.upgrade) then out[#out + 1] = e end
	end
	return out
end

local function refresh()
	if not (panel and panel:IsShown()) then return end
	local ok, list = pcall(collect)
	if not ok then A.LogError("Upcoming", list) list = {} end
	local shown = filter(list)
	panel.empty:SetText(#list > 0 and "Nothing to show with your Upcoming settings."
		or "You know everything your trainer teaches.")
	layout(shown)
	draw()
end
A.RefreshUpcoming = refresh

local waiting
local function refreshSoon()
	if waiting or not (panel and panel:IsShown()) then return end
	waiting = true
	C_Timer.After(0.2, function() waiting = nil refresh() end)
end

local function turn(by)
	local to = math.max(1, math.min(page + by, #pages))
	if to == page then return end
	page = to
	PlaySound(SOUNDKIT.IG_ABILITY_PAGE_TURN)
	draw()
end

---------------------------------------------------------------------------
-- Tab
---------------------------------------------------------------------------
-- a square tab in the spell book's own art
local function squareTab()
	local b = CreateFrame("Button", nil, book)
	b:SetSize(44, 32)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(36, 35)
	b.icon:SetPoint("BOTTOM")
	b.icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
	b.frame = b:CreateTexture(nil, "ARTWORK", nil, 1)
	b.frame:SetPoint("BOTTOM", 0, 1)
	b.glow = b:CreateTexture(nil, "ARTWORK", nil, 2)
	b.glow:SetPoint("BOTTOM")
	b.glow:SetAtlas("spellbook-Tab-Frame-glow-gradient-C60", true)
	function b:Select(on)
		self.frame:SetAtlas(on and "spellbook-Tab-Frame-Glow-C60" or "spellbook-Tab-Frame-C60", true)
		self.glow:SetShown(on)
	end
	b:Select(false)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

local function tip(self, label)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT", -12, -6)
	GameTooltip:SetText(label)
	GameTooltip:Show()
end

local function close()
	if not (panel and panel:IsShown()) then return end
	panel:Hide()
	cover:Hide()
	tab:Select(false)
end

-- Blizzard's selected tab can't be clicked, so ours lies over it: it looks
-- unselected and leads back
local function placeCover()
	local id = book:GetTab()
	local theirs = id and book.CategoryTabSystem:GetTabButton(id)
	cover.id = id
	if not theirs then cover:Hide() return end
	cover.label = theirs.tooltipText
	cover.icon:SetTexture(theirs.Icon:GetTexture())
	cover:ClearAllPoints()
	cover:SetAllPoints(theirs)
	cover:Show()
end

local function open()
	if panel:IsShown() then return end
	page = 1
	panel:Show()
	tab:Select(true)
	placeCover()
	PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
	refresh()
end

local function arrow(dir, by)
	local b = CreateFrame("Button", nil, panel)
	b:SetSize(28, 28)
	local base = "Interface\\Buttons\\UI-SpellbookIcon-" .. dir .. "Page-"
	b:SetNormalTexture(base .. "Up")
	b:SetPushedTexture(base .. "Down")
	b:SetDisabledTexture(base .. "Disabled")
	b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	b:SetScript("OnClick", function() turn(by) end)
	return b
end

local function build()
	book = PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame
	if not (book and book.CategoryTabSystem and book.PagedSpellsFrame) or tab then return end
	local top = book:GetFrameLevel() + 60   -- over the spells, under the search results

	tab = squareTab()
	tab:SetPoint("BOTTOMLEFT", book.CategoryTabSystem, "BOTTOMRIGHT", 1, 0)
	tab:SetFrameLevel(top + 5)
	tab.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
	tab:SetScript("OnEnter", function(self) tip(self, "Upcoming") end)
	tab:SetScript("OnClick", open)

	cover = squareTab()
	cover:SetFrameLevel(top + 5)
	cover:SetScript("OnEnter", function(self) if self.label then tip(self, self.label) end end)
	cover:SetScript("OnClick", function()
		close()
		PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
	end)
	cover:Hide()

	panel = CreateFrame("Frame", nil, book)
	panel:SetAllPoints(book.PagedSpellsFrame)
	panel:SetFrameLevel(top)
	panel:SetClipsChildren(true)
	panel:EnableMouse(true)
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(_, d) turn(-d) end)
	panel:Hide()

	-- the same page art, in the same place, to hide the spells underneath
	local function art(atlas, from, to)
		local t = panel:CreateTexture(nil, "BACKGROUND")
		t:SetAtlas(atlas)
		t:SetPoint("TOPLEFT", book, from)
		t:SetPoint("BOTTOMRIGHT", book, to)
		return t
	end
	local half = art("spellbook-Page-Right-C60", "TOPLEFT", "BOTTOMRIGHT")
	local left = art("spellbook-Page-Left-C60", "TOPLEFT", "BOTTOM")
	local right = art("spellbook-Page-Right-C60", "TOP", "BOTTOMRIGHT")
	local function fit()
		local small = perPage() == 1
		half:SetShown(small)
		left:SetShown(not small)
		right:SetShown(not small)
	end

	panel.empty = text(panel, "SystemFont_Large", 0.8)
	panel.empty:SetPoint("TOPLEFT", VIEW1_X, VIEW_Y - 10)
	panel.empty:SetWidth(VIEW_W - 60)
	panel.empty:SetWordWrap(true)

	panel.next = arrow("Next", 1)
	panel.next:SetPoint("BOTTOMRIGHT", -75, 34)
	panel.prev = arrow("Prev", -1)
	panel.prev:SetPoint("RIGHT", panel.next, "LEFT", -6, 0)
	panel.count = text(panel, "SystemFont_Med3")
	panel.count:SetPoint("RIGHT", panel.prev, "LEFT", -8, 0)

	panel:SetScript("OnShow", fit)
	panel:SetScript("OnSizeChanged", function() fit() refreshSoon() end)
	book:HookScript("OnHide", close)

	-- another tab, or a search: back to Blizzard's pages. The book also picks
	-- its current tab again whenever spells change; that one keeps ours open.
	hooksecurefunc(book.CategoryTabSystem, "SetTabVisuallySelected", function(_, id)
		if not panel:IsShown() then return end
		if id and id == cover.id then placeCover() else close() end
	end)

	-- the search box stretches up to Blizzard's last tab: leave room for ours
	local function room()
		local l, r = tab:GetRight(), book.SearchBox and book.SearchBox:GetRight()
		if l and r and r - l - 10 < book.SearchBox:GetWidth() then
			book.SearchBox:SetWidth(math.max(1, r - l - 10))
		end
	end
	hooksecurefunc(book, "ResizeSearchBox", room)
	book.CategoryTabSystem:HookScript("OnSizeChanged", room)
	book:HookScript("OnShow", room)
	room()
end

-- what you can train at exactly this level, and its price
local function spellsAt(level)
	local list, cost = {}, 0
	for _, e in ipairs(collect()) do
		if e.level == level then
			list[#list + 1] = e
			cost = cost + (e.cost or 0)
		end
	end
	return list, cost
end

-- one chat line on a level that brings spells
local function announce(level)
	local list, cost = spellsAt(level)
	local n = #list
	if n == 0 then return end
	A.Print(("%d %s to train at level %d%s"):format(n, n == 1 and "spell" or "spells", level,
		cost > 0 and (", " .. coins(cost)) or ""))
end

A.Module("upcoming", function()
	-- for the level-up banner; nil with this part or the option off
	function A.UpcomingAt(level)
		if not A.db.upcoming.banner then return end
		local ok, list, cost = pcall(spellsAt, level)
		if not ok then A.LogError("Upcoming level-up", list) return end
		return list, cost
	end
	-- ask for the rank texts early, so they are there when you level
	C_Timer.After(5, function() pcall(collect) end)

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "TRAINER_SHOW", "TRAINER_UPDATE", "SPELLS_CHANGED", "PLAYER_LEVEL_UP", "SPELL_TEXT_UPDATE",
	                     "SPELL_DATA_LOAD_RESULT" }) do
		ev:RegisterEvent(e)
	end
	ev:SetScript("OnEvent", function(_, event, level)
		if event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
			local ok, err = pcall(readTrainer)
			if not ok then A.LogError("Upcoming trainer", err) end
		elseif event == "PLAYER_LEVEL_UP" and A.db.upcoming.chat then
			C_Timer.After(1, function()
				local ok, err = pcall(announce, level)
				if not ok then A.LogError("Upcoming level-up", err) end
			end)
		end
		refreshSoon()
	end)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_PlayerSpells", function()
		local ok, err = pcall(build)
		if not ok then A.LogError("Upcoming tab", err) end
	end)
end)
