-- OxUI Buffs: Blizzard's buff and debuff icons (top right) restyled in place.
--   * square icons in a small gold frame; debuffs framed in red, weapon
--     enchants (poisons, oils) in violet
--   * exact duration under the icon (120m, 9:42, 45s), stack count bottom right

local _, A = ...

local DEBUFF  = { 1.00, 0.42, 0.36 }
local ENCHANT = { 0.82, 0.62, 1.00 }

-- Exact time: whole minutes all the way up (2 hours reads "120m"),
-- minutes:seconds under 10 minutes, seconds under one.
local function exact(t)
	if t >= 600 then return format("%dm", math.floor(t / 60 + 0.5)) end
	if t >= 60 then return format("%d:%02d", math.floor(t / 60), math.floor(t % 60)) end
	return format("%ds", math.max(0, math.floor(t + 0.5)))
end

-- In combat the game hides how long your buffs last, and Blizzard's own text is rough
-- ("2 h" from 90 minutes up). Then the time comes from the game's duration object, which
-- writes the text without telling the number, or else from when it was last readable.
local endsAt = {}     -- aura instance -> when it ends
local iconEnds = {}   -- icon -> the same, for when the instance is hidden too
local blind = false   -- a buff may have been renewed without us being told which

local function plain(v)
	if v ~= nil and not (issecretvalue and issecretvalue(v)) then return v end
end

local formatter
local function timeFormatter()
	if formatter == nil then
		formatter = false
		pcall(function()
			local down = Enum.NumericRuleFormatRounding.Down
			local f = C_StringUtil.CreateNumericRuleFormatter()
			f:SetBreakpoints({   -- as exact() above
				{ threshold = 0, step = 1, format = "%ds" },
				{ threshold = 60, format = "%d:%02d", components = {
					{ div = 60, step = 1, rounding = down }, { mod = 60, step = 1, rounding = down } } },
				{ threshold = 600, format = "%dm", components = { { div = 60, step = 1 } } },
			})
			formatter = f
		end)
	end
	return formatter
end

local function auraOf(btn)
	local info = btn.buttonInfo
	if type(info) ~= "table" then return end
	return plain(info.auraInstanceID), plain(info.texture), info
end

local function setHidden(btn, dur)
	local id, icon, info = auraOf(btn)
	if not info then return end
	local fmt = id and timeFormatter()
	if fmt then
		if btn.oxInfo ~= info then   -- Blizzard makes a new one at every change
			btn.oxInfo, btn.oxLeft = info, nil
			local ok, d = pcall(C_UnitAuras.GetAuraDuration, PlayerFrame.unit or "player", id)
			if ok then btn.oxLeft = d end
		end
		if btn.oxLeft and pcall(function() dur:SetText(btn.oxLeft:FormatRemainingDuration(fmt)) end) then return end
	end
	local ends = id and endsAt[id] or not id and icon and iconEnds[icon]
	local left = ends and ends - GetTime()
	-- unsure whether it was renewed: only the long ones, which nobody renews mid-fight
	if left and left > ((blind or not id) and 3600 or 0) then dur:SetText(exact(left)) end
end

local function showExact(btn, timeLeft)
	local dur = btn and (btn.Duration or btn.duration)
	if not dur or type(timeLeft) == "nil" then return end
	local left = plain(timeLeft)
	if not left then pcall(setHidden, btn, dur) return end
	if left <= 0 then return end
	pcall(dur.SetText, dur, exact(left))
	local id, icon = auraOf(btn)
	if id then endsAt[id] = GetTime() + left end
	if icon then iconEnds[icon] = GetTime() + left end
end

-- What changed on you: a renewed buff's old end is no longer true.
local function aurasChanged(info)
	if not InCombatLockdown() then
		blind = false
		for id, t in pairs(endsAt) do if t < GetTime() then endsAt[id] = nil end end
		for icon, t in pairs(iconEnds) do if t < GetTime() then iconEnds[icon] = nil end end
		return
	end
	local ok = pcall(function()
		if info.isFullUpdate then blind = true return end
		for _, id in ipairs(info.updatedAuraInstanceIDs or {}) do
			if plain(id) then endsAt[id] = nil else blind = true end
		end
	end)
	if not ok then blind = true end
end

local function kindOf(btn)
	if btn.oxKind then return btn.oxKind end   -- a preview sample
	local f = btn
	while f do
		if f == DebuffFrame then return "debuff" end
		f = f:GetParent()
	end
	if btn.TempEnchantBorder and btn.TempEnchantBorder:IsShown() then return "enchant" end
	if btn.isTempEnchant or (btn.GetName and (btn:GetName() or ""):find("TempEnchant")) then return "enchant" end
	return "buff"
end

local function skin(btn)
	if not btn then return end
	local icon = btn.Icon or btn.icon or (btn.GetName and btn:GetName() and _G[btn:GetName() .. "Icon"])
	-- some aura buttons keep a frame in .Icon with the texture inside it
	if icon and not icon.SetTexCoord then icon = icon.Icon or icon.Texture or icon.icon end
	if not icon or not icon.SetTexCoord then return end

	if not btn.oxFrame then
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local fr = A.Frame(btn, 8, true)
		fr:SetPoint("TOPLEFT", icon, "TOPLEFT", -2, 2)
		fr:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -2)
		fr:SetFrameLevel(btn:GetFrameLevel() + 3)
		btn.oxFrame = fr

		for _, k in ipairs({ "DebuffBorder", "TempEnchantBorder", "Border" }) do
			local r = btn[k] or (btn:GetName() and _G[btn:GetName() .. k])
			if r and r.SetAlpha then r:SetAlpha(0) end
		end

		if btn.UpdateDuration then hooksecurefunc(btn, "UpdateDuration", showExact) end
		local dur = btn.Duration or btn.duration or (btn:GetName() and _G[btn:GetName() .. "Duration"])
		if dur then
			btn.oxDur = dur
			dur:ClearAllPoints()
			dur:SetPoint("TOP", icon, "BOTTOM", 0, -4)
			dur:SetTextColor(1, 0.92, 0.78)
			hooksecurefunc(dur, "SetTextColor", function(t, r, g, b)
				if r ~= 1 or g ~= 0.92 or b ~= 0.78 then t:SetTextColor(1, 0.92, 0.78) end
			end)
		end
		local count = btn.Count or btn.count or (btn:GetName() and _G[btn:GetName() .. "Count"])
		if count then
			btn.oxCount = count
			count:ClearAllPoints()
			count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, 1)
		end
	end

	-- fonts every time, so a new size reaches buttons skinned earlier
	local tf, cf = A.Tune("buffs.timeFont"), A.Tune("buffs.countFont")
	if btn.oxFonts ~= tf * 100 + cf then
		btn.oxFonts = tf * 100 + cf
		if btn.oxDur then btn.oxDur:SetFont(A.FONT_BODY, A.FS(tf), "OUTLINE") end
		if btn.oxCount then btn.oxCount:SetFont(A.FONT_BODY, A.FS(cf), "OUTLINE") end
	end

	local kind = kindOf(btn)
	local c = kind == "debuff" and DEBUFF or kind == "enchant" and ENCHANT or A.C.gold
	btn.oxFrame:SetBackdropBorderColor(c[1], c[2], c[3], 1)
end

local function skinContainer(frame)
	if not frame then return end
	if type(frame.auraFrames) == "table" then
		for _, b in pairs(frame.auraFrames) do skin(b) end
	end
	local holder = frame.AuraContainer or frame
	for _, child in ipairs({ holder:GetChildren() }) do
		if child.Icon or child.icon then skin(child) end
	end
end

---------------------------------------------------------------------------
-- Preview: made-up buffs, a weapon enchant and debuffs beside the settings
-- window, counting down, dressed by the same skin() as the real ones.
---------------------------------------------------------------------------
local SIZE, STEP, ROW = 30, 40, 74
-- icon, seconds left, stacks
local SAMPLES = {
	{ "Buffs", "buff", { "Spell_Holy_WordFortitude", 6900 }, { "Spell_Nature_Regeneration", 1500 },
	  { "Spell_Holy_SealOfWisdom", 582 }, { "Spell_Nature_LightningShield", 45, 3 } },
	{ "Weapon enchants", "enchant", { "Ability_Poisons", 1680, 60 } },
	{ "Debuffs", "debuff", { "Spell_Shadow_CurseOfTounges", 95 }, { "Ability_Warrior_Sunder", 24, 5 },
	  { "Spell_Nature_CorrosiveBreath", 9 } },
}
local preview = A.SidePreview(function(board)
	board.buttons = {}
	local all = CreateFrame("Frame", nil, board)
	all:SetSize(4 * STEP, #SAMPLES * ROW)
	board.all = all
	for row, d in ipairs(SAMPLES) do
		local top = -(row - 1) * ROW
		local label = all:CreateFontString(nil, "OVERLAY")
		label:SetFont(A.FONT_BODY, A.FS(11), "OUTLINE")
		label:SetPoint("TOPLEFT", 0, top)
		label:SetText(d[1])
		label:SetTextColor(A.C.text[1], A.C.text[2], A.C.text[3])
		for i = 3, #d do
			local s = d[i]
			local b = CreateFrame("Frame", nil, all)
			b:SetSize(SIZE, SIZE)
			b:SetPoint("TOPLEFT", (i - 3) * STEP + 2, top - 18)
			b.Icon = b:CreateTexture(nil, "ARTWORK")
			b.Icon:SetAllPoints()
			b.Icon:SetTexture("Interface\\Icons\\" .. s[1])
			b.Duration = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			b.Count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
			b.Count:SetText(s[3] or "")
			b.oxKind, b.left = d[2], s[2]
			board.buttons[#board.buttons + 1] = b
		end
	end
	local acc = 0
	all:SetScript("OnUpdate", function(_, el)
		acc = acc + el
		if acc < 0.2 then return end
		acc = 0
		for _, b in ipairs(board.buttons) do showExact(b, math.max(0.1, b.ends - GetTime())) end
	end)
end, function(board)
	local real = BuffFrame and BuffFrame.AuraContainer or BuffFrame or UIParent
	board.all:SetScale(real:GetEffectiveScale() / board:GetEffectiveScale())
	board.all:ClearAllPoints()
	board.all:SetPoint("LEFT", board, "LEFT")
	for _, b in ipairs(board.buttons) do
		b.ends = GetTime() + b.left
		skin(b)
		showExact(b, b.left)
	end
end)
A.PreviewBuffs = preview.toggle

local buffsOn
local function liveFonts()
	preview.refresh()
	if not buffsOn then return end
	skinContainer(BuffFrame)
	skinContainer(DebuffFrame)
end
A.Tunable("Buffs", "buffs.timeFont", "Time left text size", 10, 7, 16, 1, { live = liveFonts })
A.Tunable("Buffs", "buffs.countFont", "Stack count text size", 11, 7, 18, 1, { live = liveFonts })

A.Module("buffs", function()
	buffsOn = true
	for _, frame in ipairs({ BuffFrame, DebuffFrame }) do
		if frame then
			for _, m in ipairs({ "UpdateAuraButtons", "Update", "UpdateGridLayout" }) do
				if frame[m] then hooksecurefunc(frame, m, skinContainer) end
			end
			skinContainer(frame)
		end
	end
	-- older clients
	if AuraButton_UpdateDuration then
		hooksecurefunc("AuraButton_UpdateDuration", function(btn, timeLeft) showExact(btn, timeLeft) end)
	end
	if AuraButton_Update then
		hooksecurefunc("AuraButton_Update", function(name, index) skin(_G[name .. index]) end)
	end
	-- movable in move mode; both grow leftward from their top-right corner
	A.PinMover("buffs", "Buffs", BuffFrame, { point = "TOPRIGHT" })
	A.PinMover("debuffs", "Debuffs", DebuffFrame, { point = "TOPRIGHT" })
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")
	ev:SetScript("OnEvent", function(_, event, _, info)
		if event == "UNIT_AURA" then aurasChanged(info) end
		C_Timer.After(0, function()
			skinContainer(BuffFrame)
			skinContainer(DebuffFrame)
		end)
	end)
end)
