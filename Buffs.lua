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

local function showExact(btn, timeLeft)
	local dur = btn and (btn.Duration or btn.duration)
	if not dur or not timeLeft then return end
	pcall(function()
		if timeLeft > 0 then dur:SetText(exact(timeLeft)) end
	end)
end

local function kindOf(btn)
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

local buffsOn
local function liveFonts()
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
	ev:SetScript("OnEvent", function()
		C_Timer.After(0, function()
			skinContainer(BuffFrame)
			skinContainer(DebuffFrame)
		end)
	end)
end)
